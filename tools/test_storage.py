"""Synthetic controls for storage management with simulated pressure."""

from contextlib import ExitStack, contextmanager
from hashlib import sha256
from importlib import import_module
import json
import os
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch
from zipfile import ZipFile

from storage import Storage, check_worktree, exclusive_lock, git, live_processes, local_path
from storage_archive import create_archive, manifest_from, verify_zip
from storage_inventory import inspect_roots


def simulated_free(bytes_free):
    return lambda volumes: {volume: {"capacity_bytes": 10**12, "free_bytes": bytes_free} for volume in volumes}


def manager(bytes_free=10**10):
    storage = Storage(free=simulated_free(bytes_free))
    storage.config["reserves_bytes"] = {"default": 0}
    return storage


class StorageTests(unittest.TestCase):
    def setUp(self):
        self.directory = TemporaryDirectory(prefix="agip-storage-test-")
        self.addCleanup(self.directory.cleanup)
        self.root = local_path(self.directory.name)
        self.project = self.root / "project"
        self.project.mkdir()
        self.home = self.root / "AGIP-Storage"
        self.scratch = self.root / "AGIP-Scratch"
        env = patch.dict(os.environ, {"AGIP_STORAGE_HOME": str(self.home), "AGIP_SCRATCH_ROOT": str(self.scratch),
                                     "AGIP_CANDIDATE_COMMIT": ""})
        env.start()
        self.addCleanup(env.stop)
        self.storage = manager()

    def begin(self, retention="disposable"):
        return self.storage.begin("test-job", "reviewer", self.project, "startup", retention=retention)

    def close(self, job, outcome="complete", retained=None):
        return self.storage.close(job["id"], job["token"], outcome, retained)

    def plan(self):
        with self.storage.locked():
            return self.storage.plan()

    def execute(self, plan):
        with self.storage.locked():
            return self.storage.execute(plan)["results"]

    def scratch_file(self, job, name, data=b"disposable"):
        file = Path(job["path"]) / name
        file.write_bytes(data)
        return file

    def retained_directory(self, *parts):
        # A managed test batch needs its synthetic retained copy outside the outer scratch too.
        scratch_ancestors = [path for path in self.root.parents if path.name.lower() == "agip-scratch"]
        parent = scratch_ancestors[-1].parent if scratch_ancestors else self.root
        directory = TemporaryDirectory(prefix="agip-retained-test-", dir=parent)
        self.addCleanup(directory.cleanup)
        retained = Path(directory.name).joinpath(*parts)
        retained.mkdir(parents=True, exist_ok=True)
        return retained

    def test_active_paused_failed_and_required_evidence_are_held(self):
        active, paused, failed, evidence, archived, removable = (
            [self.begin() for _ in range(3)] +
            [self.begin("required-evidence"), self.begin("archivable"), self.begin()]
        )
        self.close(paused, "paused")
        self.close(failed, "failed")
        self.close(evidence)
        self.close(archived)
        sentinels = [self.scratch_file(job, "keep.log") for job in (active, paused, failed, evidence, archived)]
        external = self.project / "required.log"
        external.write_bytes(b"required")
        discarded = self.scratch_file(removable, "scratch.log")
        self.close(removable)
        plan = self.plan()
        self.assertEqual([row["id"] for row in plan["entries"]], [removable["id"]])
        self.assertEqual(self.execute(plan)[0]["state"], "deleted")
        self.assertFalse(discarded.exists())
        for path in [*sentinels, external]:
            self.assertTrue(path.is_file())

    def test_unknown_artifacts_and_changes_after_dry_run_are_preserved(self):
        job = self.begin()
        file = self.scratch_file(job, "registered.log")
        self.close(job)
        dry_run = self.plan()
        unknown = self.scratch_file(job, "unexpected.log")
        unregistered = self.scratch / "unregistered"
        unregistered.mkdir()
        outside = unregistered / "unique.txt"
        outside.write_bytes(b"unique")
        self.assertEqual(self.execute(dry_run)[0]["state"], "held")
        self.assertTrue(all(path.is_file() for path in (file, unknown, outside)))

    def test_retained_copy_hash_is_checked_before_sealing_and_after_planning(self):
        retained = self.retained_directory("Godot", "export_templates", "4.7.stable")
        original = retained / "same.bin"
        original.write_bytes(b"wrong")
        job = self.begin("verified-redundant")
        duplicate = self.scratch_file(job, "same.bin", b"exact")
        with self.assertRaisesRegex(ValueError, "Retained bytes"):
            self.close(job, retained=retained)
        original.write_bytes(b"exact")
        self.close(job, retained=retained)
        tampered = self.plan()
        tampered["entries"][0]["path"] = str(retained)
        self.assertEqual(self.execute(tampered)[0]["state"], "held")
        plan = self.plan()
        original.write_bytes(b"wrong")
        self.assertEqual(self.execute(plan)[0]["state"], "held")
        self.assertEqual(duplicate.read_bytes(), b"exact")
        original.write_bytes(b"exact")
        self.assertEqual(self.execute(self.plan())[0]["state"], "deleted")
        self.assertEqual(original.read_bytes(), b"exact")

    def test_retained_copy_cannot_be_inside_managed_scratch(self):
        original = self.begin()
        duplicate = self.begin("verified-redundant")
        self.scratch_file(original, "same.bin", b"exact")
        self.scratch_file(duplicate, "same.bin", b"exact")
        with self.assertRaisesRegex(ValueError, "outside disposable scratch"):
            self.close(duplicate, retained=Path(original["path"]))
        self.assertEqual(self.plan()["entries"], [])

    def test_protected_traversing_or_unowned_scratch_is_rejected(self):
        for path in (self.root / ".codex" / "AGIP-Scratch",
                     self.root / "Godot" / "export_templates" / "AGIP-Scratch",
                     self.root / "x" / ".." / "AGIP-Scratch"):
            with patch.dict(os.environ, {"AGIP_SCRATCH_ROOT": str(path)}), self.assertRaises(ValueError):
                self.begin()
        self.scratch.mkdir()
        sentinel = self.scratch / "unowned.txt"
        sentinel.write_bytes(b"unowned")
        with self.assertRaisesRegex(ValueError, "ownership marker"):
            self.begin()
        self.assertEqual(sentinel.read_bytes(), b"unowned")

    def test_unowned_registry_rejection_does_not_mutate_directory(self):
        for filename, contents in (("existing.txt", b"keep"), (".agip-storage", b"foreign marker"),
                                   ("registry.lock", b"")):
            with self.subTest(filename=filename):
                home = self.root / filename / "AGIP-Storage"
                home.mkdir(parents=True)
                sentinel = home / filename
                sentinel.write_bytes(contents)
                before = home.stat().st_mtime_ns
                with self.assertRaisesRegex(ValueError, "storage registry"):
                    with Storage(home=home).locked():
                        self.fail("Unowned registry was accepted")
                self.assertEqual(list(home.parent.iterdir()), [home])
                self.assertEqual(list(home.iterdir()), [sentinel])
                self.assertEqual(home.stat().st_mtime_ns, before)
                self.assertEqual(sentinel.read_bytes(), contents)

        self.home.mkdir()
        with self.storage.locked():
            self.assertEqual(self.storage.rows(), [])

    def test_registry_initialization_rechecks_ownership_under_lock(self):
        sentinel = self.home / "arrived-during-initialization"

        @contextmanager
        def insert_before_revalidation(path):
            with exclusive_lock(path):
                sentinel.write_bytes(b"unowned")
                yield

        with patch("storage.exclusive_lock", insert_before_revalidation):
            with self.assertRaisesRegex(ValueError, "Unowned storage registry"):
                with self.storage.locked():
                    self.fail("Registry claimed a directory changed before lock acquisition")
        self.assertEqual(list(self.home.iterdir()), [sentinel])
        self.assertEqual(sentinel.read_bytes(), b"unowned")

    @unittest.skipUnless(os.name == "nt", "Windows NTFS junction control")
    def test_junction_at_root_and_inserted_after_plan(self):
        job = self.begin()
        self.close(job)
        dry_run = self.plan()
        sentinel = self.project / "sentinel"
        sentinel.write_bytes(b"outside")
        for link in (Path(job["path"]) / "inserted", self.root / "junction"):
            subprocess.run(["cmd.exe", "/d", "/c", "mklink", "/J", str(link), str(self.project)],
                           capture_output=True, check=True)
            self.addCleanup(link.rmdir)
        self.assertEqual(self.execute(dry_run)[0]["state"], "held")
        with patch.dict(os.environ, {"AGIP_SCRATCH_ROOT": str(self.root / "junction" / "AGIP-Scratch")}):
            with self.assertRaisesRegex(ValueError, "Reparse"):
                self.begin()
        duplicate = self.begin("verified-redundant")
        self.scratch_file(duplicate, "sentinel", b"outside")
        with self.assertRaisesRegex(ValueError, "Reparse"):
            self.close(duplicate, retained=self.root / "junction")
        self.assertEqual(sentinel.read_bytes(), b"outside")

    def test_cold_preflight_rejection_does_not_create_scratch(self):
        low = manager(1000)
        low.config["reserves_bytes"] = {"default": 200}
        with self.assertRaisesRegex(RuntimeError, "Insufficient storage"):
            low.begin("too large", "writer", self.project, "startup", extra=[(self.project, 801)])
        self.assertFalse(self.scratch.exists())
        self.assertEqual(self.plan()["entries"], [])

    def test_unauthorized_lease_and_tampered_manifest(self):
        job = self.begin()
        with self.assertRaisesRegex(ValueError, "lease"):
            self.storage.close(job["id"], "wrong", "complete")
        file = self.scratch_file(job, "owned.tmp")
        self.close(job)
        plan = self.plan()
        plan["entries"][0]["path"] = str(self.project)
        self.assertEqual(self.execute(plan)[0]["state"], "held")
        self.assertTrue(file.is_file())

    def test_replaced_bytes_with_original_length_and_write_time_are_held(self):
        job = self.begin()
        file = self.scratch_file(job, "scanned.log", b"pass")
        self.close(job)
        plan = self.plan()
        times = file.stat()
        file.write_bytes(b"fail")
        os.utime(file, ns=(times.st_atime_ns, times.st_mtime_ns))
        self.assertEqual(self.execute(plan)[0]["state"], "held")
        self.assertEqual(file.read_bytes(), b"fail")

    def test_pressure_retry_retires_only_sealed_scratch_then_reserves(self):
        disposable = self.begin()
        deleted = self.scratch_file(disposable, "already-retained.log")
        self.close(disposable)
        paused = self.begin()
        kept = self.scratch_file(paused, "paused.log")
        self.close(paused, "paused")
        self.storage.free = lambda volumes: simulated_free(50 if deleted.exists() else 100)(volumes)
        self.storage.begin("control after reclaim", "writer", self.project, "startup", extra=[(self.project, 75)])
        self.assertFalse(deleted.exists())
        self.assertTrue(kept.is_file())

    def test_pressure_retry_preserves_verified_redundant_until_explicit_cleanup(self):
        retained = self.retained_directory()
        original = retained / "same.bin"
        original.write_bytes(b"verified copy")
        job = self.begin("verified-redundant")
        duplicate = self.scratch_file(job, "same.bin", b"verified copy")
        result = self.storage.close(job["id"], job["token"], "complete", retained, auto=True)
        self.assertEqual(result["state"], "complete")

        self.storage.free = lambda volumes: simulated_free(50 if duplicate.exists() else 100)(volumes)
        with self.assertRaisesRegex(RuntimeError, "Insufficient storage"):
            self.storage.begin("pressure", "writer", self.project, "startup", extra=[(self.project, 75)])
        self.assertEqual(duplicate.read_bytes(), original.read_bytes())
        self.assertEqual(self.execute(self.plan())[0]["state"], "deleted")
        self.assertFalse(duplicate.exists())
        self.assertEqual(original.read_bytes(), b"verified copy")

    def test_interrupted_cleanup_can_revalidate_remaining_entries(self):
        job = self.begin()
        self.scratch_file(job, "first.tmp")
        self.scratch_file(job, "second.tmp")
        self.close(job)
        original = Path.unlink
        attempts = []
        def partial(path, *args, **kwargs):
            attempts.append(path)
            if len(attempts) == 2:
                raise PermissionError("simulated interruption")
            return original(path, *args, **kwargs)
        with patch.object(Path, "unlink", partial):
            self.assertEqual(self.execute(self.plan())[0]["state"], "held")
        self.assertEqual(self.execute(self.plan())[0]["state"], "deleted")
        self.assertFalse(Path(job["path"]).exists())

    def test_concurrent_process_reservations_and_cleanup_preserve_crashed_writer(self):
        command = [sys.executable, "-B", __file__, "--allocation-worker", str(self.project)]
        workers = [subprocess.Popen(command, stdout=subprocess.PIPE, text=True) for _ in range(2)]
        results = [worker.communicate(timeout=20)[0].strip() for worker in workers]
        self.assertEqual(sorted(worker.returncode for worker in workers), [2, 73])
        self.assertIn("rejected", results)
        self.assertEqual(len(self.plan()["held"]), 1)
        self.assertEqual(self.execute(self.plan()), [])
        kept, = self.scratch.glob("*/interrupted.log")
        self.assertEqual(kept.read_bytes(), b"incomplete result")

    def test_worktree_dirty_untracked_and_ignored_files_block_retirement(self):
        def run(path, *args):
            result = git(path, "-c", "user.name=Storage Test", "-c", "user.email=storage@example.invalid", *args)
            self.assertEqual(result.returncode, 0, result.stderr)
            return result.stdout.strip()
        run(self.project, "init")
        (self.project / "tracked.txt").write_text("source", encoding="utf-8")
        (self.project / ".gitignore").write_text("qa/\n", encoding="utf-8")
        run(self.project, "add", ".")
        run(self.project, "commit", "-m", "base")
        head = run(self.project, "rev-parse", "HEAD")
        target = self.root / "linked"
        record = self.project / "docs" / "records" / "closure.md"
        record.parent.mkdir(parents=True)
        record.write_text(f"Storage worktree closed {head} {target}\n", encoding="utf-8")
        run(self.project, "add", "docs")
        run(self.project, "commit", "-m", "record")
        run(self.project, "worktree", "add", "--detach", str(target), head)
        for relative in ("tracked.txt", "new_source.gd", "qa/required.log"):
            path = target / relative
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text("important", encoding="utf-8")
            with self.storage.locked():
                result = check_worktree(self.storage, self.project, target, record)
            self.assertFalse(result["eligible_for_normal_git_removal"])
            self.assertTrue(path.is_file())
            if relative == "tracked.txt":
                path.write_text("source", encoding="utf-8")
            else:
                path.unlink()
                if relative.startswith("qa/"):
                    path.parent.rmdir()
        with self.storage.locked():
            result = check_worktree(self.storage, self.project, target, record)
        self.assertTrue(result["eligible_for_normal_git_removal"], result["holds"])

        with subprocess.Popen([sys.executable, "-B", "-c", "import sys; sys.stdin.read()", target.as_posix()],
                              stdin=subprocess.PIPE):
            with self.storage.locked():
                result = check_worktree(self.storage, self.project, target, record)
            self.assertFalse(result["eligible_for_normal_git_removal"])
            self.assertIn("Current process references the worktree.", result["holds"])

        with self.storage.locked(), patch("storage.subprocess.check_output",
                                          side_effect=subprocess.CalledProcessError(1, "CIM")):
            with self.assertRaises(subprocess.CalledProcessError):
                check_worktree(self.storage, self.project, target, record)

    @unittest.skipUnless(os.name == "nt", "Windows process-path matching")
    def test_live_processes_recognizes_path_variants_and_owner(self):
        target = self.project / "Referenced Path"
        command = [sys.executable, "-B", "-c", "import sys; sys.stdin.read()"]
        references = (str(target), target.as_posix().upper(), str(target.parent) + "/referenced path",
                      f"{target.as_posix()}-possibly-related")
        with ExitStack() as stack:
            peers = [stack.enter_context(subprocess.Popen([*command, reference], stdin=subprocess.PIPE))
                     for reference in references]
            other = stack.enter_context(subprocess.Popen([*command, "unrelated"], stdin=subprocess.PIPE))
            self.assertCountEqual(live_processes(target), [peer.pid for peer in peers])
            self.assertIn(other.pid, live_processes(target, other.pid))
        self.assertEqual(live_processes(target), [])

    def test_peer_verifier_exit_status_controls_diagnostic_retention(self):
        exe = self.project / "synthetic.exe"
        exe.touch()
        for verifier in ("verify_wp25_native_passage", "verify_wp32_peers"):
            for outcome, exit_code in (("pass", 0), ("fail", 1), ("error", 1)):
                with self.subTest(verifier=verifier, outcome=outcome):
                    evidence = self.project / f"{verifier}-{outcome}"
                    child = subprocess.run([sys.executable, "-B", __file__, "--peer-verifier-worker", verifier,
                                            outcome, str(exe), str(evidence)], capture_output=True, text=True,
                                           timeout=20)
                    self.assertEqual(child.returncode, exit_code, child.stderr)
                    with self.storage.locked():
                        row, = [row for row in self.storage.rows() if row["output"] == str(evidence)]
                    path = Path(row["path"])
                    if outcome == "error":
                        self.assertIn("Synthetic peer exception", child.stderr)
                    else:
                        receipt = json.loads((evidence / "receipt.json").read_text(encoding="utf-8"))
                        self.assertEqual(receipt["passed"], outcome == "pass")
                    if outcome == "pass":
                        self.assertEqual(row["state"], "deleted")
                        self.assertFalse(path.exists())
                    else:
                        self.assertEqual(row["state"], "failed")
                        self.assertEqual([file.read_bytes() for file in path.rglob("peer-profile.log")],
                                         [b"diagnostic", b"diagnostic"])
                        self.assertEqual((path / "temp" / "child.log").read_bytes(), b"child diagnostic")
                        self.assertNotIn(row["id"], {entry["id"] for entry in self.plan()["entries"]})

    def test_archive_roundtrip_and_invalid_contents(self):
        original = self.project / "receipts"
        original.mkdir()
        receipt = original / "peer.json"
        receipt.write_bytes(b"good")
        zip_path, manifest_path = self.project / "evidence.zip", self.project / "evidence.json"
        create_archive(original, zip_path, manifest_path)
        manifest = manifest_from(manifest_path)
        restored = self.project / "restored"
        restored.mkdir()
        verify_zip(zip_path, manifest, restored)
        self.assertEqual((restored / "peer.json").read_bytes(), receipt.read_bytes())
        for index, (name, data) in enumerate((("peer.json", b"fake"), ("../escape", b"good"), ("extra", b"good"))):
            broken = self.project / f"broken-{index}.zip"
            with ZipFile(broken, "x") as package:
                package.writestr(name, data)
            with self.assertRaises(ValueError):
                verify_zip(broken, manifest)
        self.assertEqual(sha256(receipt.read_bytes()).hexdigest(), manifest["peer.json"]["sha256"])

    def test_inventory_deduplicates_nested_roots_and_hardlinks(self):
        nested = self.project / "nested"
        nested.mkdir()
        file = nested / "shared.bin"
        file.write_bytes(b"only once")
        os.link(file, self.project / "alias.bin")
        rows = inspect_roots([(self.project, "project", "fixture"), (nested, "nested", "fixture")], True)
        self.assertEqual(sum(row["file_count"] for row in rows), 1)
        self.assertEqual(sum(row["logical_bytes"] for row in rows), 9)
        self.assertEqual(sum(row["hardlink_aliases"] for row in rows), 1)


def peer_verifier_worker(verifier, outcome, exe, evidence):
    sys.path.insert(0, str(Path(__file__).resolve().parent / "qualification"))
    module = import_module(verifier)
    sys.argv = [module.__file__, exe, evidence]
    callback = "run_peers" if verifier == "verify_wp25_native_passage" else "verify"
    if callback == "verify":
        sys.argv += ["--host", "sword"]

    def keygen(_exe, role_dir, _evidence, _role):
        role_dir.mkdir()
        (role_dir / "guest.pub").touch()
        (role_dir / "peer-profile.log").write_bytes(b"diagnostic")

    def peer_result(executable, output, scratch, *args, **kwargs):
        if callback == "verify":
            for role in ("host", "guest"):
                keygen(executable, scratch / role, output, role)
        (Path(os.environ["TEMP"]) / "child.log").write_bytes(b"child diagnostic")
        if outcome == "error":
            raise RuntimeError("Synthetic peer exception")
        return {"passed": outcome == "pass"}

    with patch.object(module, "keygen", keygen), patch.object(module, "enroll"), patch.object(module, callback, peer_result):
        return module.main()


if __name__ == "__main__":
    if len(sys.argv) == 6 and sys.argv[1] == "--peer-verifier-worker":
        sys.exit(peer_verifier_worker(*sys.argv[2:]))
    if len(sys.argv) == 3 and sys.argv[1] == "--allocation-worker":
        project = Path(sys.argv[2])
        try:
            job = manager(100).begin("concurrent worker", "writer", project, "startup", extra=[(project, 80)])
        except RuntimeError:
            print("rejected", flush=True)
            sys.exit(2)
        (Path(job["path"]) / "interrupted.log").write_bytes(b"incomplete result")
        os._exit(73)
    unittest.main()
