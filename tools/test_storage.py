"""Synthetic controls for storage management. Uses simulated free space."""

from hashlib import sha256
import json
import os
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch
from zipfile import ZipFile

from storage import Storage, check_worktree, git, local_path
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
        retained = self.project / "evidence"
        retained.mkdir()
        original = retained / "same.bin"
        original.write_bytes(b"wrong")
        job = self.begin("verified-redundant")
        duplicate = self.scratch_file(job, "same.bin", b"exact")
        with self.assertRaisesRegex(ValueError, "Retained bytes"):
            self.close(job, retained=retained)
        original.write_bytes(b"exact")
        self.close(job, retained=retained)
        plan = self.plan()
        original.write_bytes(b"wrong")
        self.assertEqual(self.execute(plan)[0]["state"], "held")
        self.assertEqual(duplicate.read_bytes(), b"exact")
        original.write_bytes(b"exact")
        self.assertEqual(self.execute(self.plan())[0]["state"], "deleted")
        self.assertEqual(original.read_bytes(), b"exact")

    def test_protected_traversing_or_unowned_scratch_is_rejected(self):
        for path in (self.root / ".codex" / "AGIP-Scratch",
                     self.root / "x" / ".." / "AGIP-Scratch"):
            with patch.dict(os.environ, {"AGIP_SCRATCH_ROOT": str(path)}), self.assertRaises(ValueError):
                self.begin()
        self.scratch.mkdir()
        sentinel = self.scratch / "unowned.txt"
        sentinel.write_bytes(b"unowned")
        with self.assertRaisesRegex(ValueError, "ownership marker"):
            self.begin()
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


if __name__ == "__main__":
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
