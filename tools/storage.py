"""Reserve workstation storage and retire only closed, registered QA scratch."""

import argparse
from contextlib import contextmanager
import ctypes
import hashlib
import json
import os
from pathlib import Path, PureWindowsPath
import re
import stat
import subprocess
import sys
import time
import uuid

from storage_inventory import is_reparse, path_key, utc_now, volume_free, worktrees


ROOT = Path(__file__).resolve().parents[1]
CONFIG = Path(__file__).with_name("storage_budgets.json")
RETENTION = ("disposable", "verified-redundant", "required-evidence", "archivable")
OPEN = {"active", "paused", "interrupted"}
JOB_ID = re.compile(r"[a-f0-9]{32}\Z")
SHA = re.compile(r"(?:[a-f0-9]{40}|[a-f0-9]{64})\Z")
PROTECTED = {".git", ".codex", ".gemini", "windows", "program files", "program files (x86)",
             "antigravity", "godot", "export_templates", "app_userdata",
             "agameiactuallyplay", "agameiactuallyplay-dev"}


def local_path(value, *, managed=False):
    """Accept a local path with plain existing ancestors and a possibly new leaf."""
    raw = Path(value)
    if ".." in raw.parts or (os.name == "nt" and raw.drive and not raw.is_absolute()):
        raise ValueError(f"Unsafe path: {raw}")
    path = raw.absolute()
    if os.name == "nt" and not re.fullmatch(r"[A-Za-z]:", path.drive):
        raise ValueError(f"Expected a local drive: {path}")
    is_reserved = getattr(os.path, "isreserved", lambda part: PureWindowsPath(part).is_reserved())
    if os.name == "nt" and any(is_reserved(part) for part in path.parts[1:]):
        raise ValueError(f"Unsafe Windows path: {path}")
    for part in [*reversed(path.parents), path]:
        try:
            info = part.lstat()
        except FileNotFoundError:
            continue
        if is_reparse(info):
            raise ValueError(f"Reparse point: {part}")
        if part != path and not stat.S_ISDIR(info.st_mode):
            raise ValueError(f"Path ancestor is not a directory: {part}")
    canonical = path.resolve(strict=False)
    if managed and any(part.lower() in PROTECTED for part in (*path.parts, *canonical.parts)):
        raise ValueError(f"Protected path: {path}")
    return canonical


def json_from(path):
    return json.loads(local_path(path).read_text(encoding="utf-8"))


def save_json(path, value):
    local_path(path)
    temporary = path.parent / (uuid.uuid4().hex + ".tmp")
    with temporary.open("x", encoding="utf-8") as destination:
        json.dump(value, destination, indent=2, sort_keys=True)
        destination.write("\n")
        destination.flush()
        os.fsync(destination.fileno())
    temporary.replace(path)


def git(project, *args):
    return subprocess.run(
        ["git", "-C", str(project), *args], capture_output=True, text=True,
        encoding="utf-8", errors="replace", env=dict(os.environ, GIT_OPTIONAL_LOCKS="0"),
    )


def marked_root(path, name):
    root = local_path(path, managed=True)
    if root.name != name:
        raise ValueError(f"Use a dedicated {name} directory: {root}")
    root.mkdir(parents=True, exist_ok=True)
    marker = local_path(root / ".agip-storage")
    expected = f"AGIP storage v1: {name}\n"
    if not marker.exists():
        if any(root.iterdir()):
            raise ValueError(f"Directory has no AGIP ownership marker: {root}")
        try:
            with marker.open("x", encoding="utf-8") as output:
                output.write(expected)
        except FileExistsError:
            pass
    if marker.read_text(encoding="utf-8") != expected:
        raise ValueError(f"Invalid AGIP ownership marker: {root}")
    return root


@contextmanager
def exclusive_lock(path):
    with local_path(path).open("a+b") as stream:
        if os.name == "nt":
            import msvcrt
            if not stream.tell():
                stream.write(b"\0")
                stream.flush()
            deadline = time.monotonic() + 30
            while True:
                try:
                    stream.seek(0)
                    msvcrt.locking(stream.fileno(), msvcrt.LK_NBLCK, 1)
                    break
                except OSError:
                    if time.monotonic() >= deadline:
                        raise TimeoutError("Storage registry is busy. Retry after the current operation.")
                    time.sleep(0.1)
        else:
            import fcntl
            fcntl.flock(stream, fcntl.LOCK_EX)
        yield
    # Closing the handle releases the lock even after process termination.


def fingerprint(manifest):
    return hashlib.sha256(json.dumps(manifest, sort_keys=True).encode("utf-8")).hexdigest()


def sha256(path):
    with local_path(path).open("rb") as source:
        return hashlib.file_digest(source, "sha256").hexdigest()


def entry_snapshot(path):
    info = path.lstat()
    if is_reparse(info) or path.name.lower() == ".git":
        raise ValueError(f"Protected or reparse entry: {path}")
    if stat.S_ISDIR(info.st_mode):
        return ["directory", info.st_dev, info.st_ino]
    if not stat.S_ISREG(info.st_mode) or info.st_nlink != 1:
        raise ValueError(f"Non-regular or shared file: {path}")
    return ["file", info.st_dev, info.st_ino, info.st_size, info.st_mtime_ns, info.st_ctime_ns]


def snapshot(root):
    root = local_path(root, managed=True)
    if not root.is_dir():
        raise ValueError(f"Registered scratch directory is missing: {root}")
    entries = {".": entry_snapshot(root)}
    pending = [root]
    while pending:
        directory = local_path(pending.pop())
        if not directory.is_relative_to(root):
            raise ValueError(f"Scratch directory escaped its root: {directory}")
        for path in directory.iterdir():
            entry = entry_snapshot(path)
            entries[path.relative_to(root).as_posix()] = entry
            if entry[0] == "directory":
                pending.append(path)
    return entries


def logical_bytes(entries):
    return sum(entry[3] for entry in entries.values() if entry[0] == "file")


def file_hashes(root, entries):
    return {name: sha256(root / name) for name, entry in entries.items() if entry[0] == "file"}


def app_folder(local):
    if os.name != "nt":
        return Path(os.environ.get("LOCALAPPDATA" if local else "APPDATA", Path.home()))
    buffer = ctypes.create_unicode_buffer(260)
    if ctypes.windll.shell32.SHGetFolderPathW(None, 0x1C if local else 0x1A, None, 0, buffer):
        raise OSError("Unable to resolve the Windows application-data folder.")
    return Path(buffer.value)


def app_paths():
    return [app_folder(True), app_folder(False)] + [
        Path(os.environ[name]) for name in ("APPDATA", "LOCALAPPDATA", "TEMP", "TMP")
        if os.environ.get(name)
    ]


def budget_config():
    config = json_from(CONFIG)
    overrides = json.loads(os.environ.get("AGIP_STORAGE_RESERVES", "{}"))
    if not isinstance(overrides, dict) or any(type(value) is not int or value < 0 for value in overrides.values()):
        raise ValueError("AGIP_STORAGE_RESERVES must map local volume letters to nonnegative bytes.")
    config["reserves_bytes"].update({key.upper() if key != "default" else key: value
                                    for key, value in overrides.items()})
    return config


class Storage:
    def __init__(self, home=None, free=volume_free):
        self.home = home or os.environ.get("AGIP_STORAGE_HOME") or (
            app_folder(True) / "AGIP-Storage"
        )
        self.free = free
        self.config = budget_config()

    @contextmanager
    def locked(self):
        root = local_path(self.home, managed=True)
        if root.name != "AGIP-Storage":
            raise ValueError("Registry must use a dedicated AGIP-Storage directory.")
        root.mkdir(parents=True, exist_ok=True)
        ownership = "AGIP storage registry v1\n"

        def is_owned():
            marker = local_path(root / ".agip-storage")
            try:
                return marker.read_text(encoding="utf-8") == ownership
            except FileNotFoundError:
                return False

        if not is_owned():
            # Serialize first use outside the directory until ownership is established.
            init_lock = root.with_name("AGIP-Storage.init.lock")
            if any(root.iterdir()) and not init_lock.exists():
                raise ValueError(f"Unowned storage registry: {root}")
            with exclusive_lock(init_lock):
                if not is_owned():
                    if any(root.iterdir()):
                        raise ValueError(f"Unowned storage registry: {root}")
                    with local_path(root / ".agip-storage").open("x", encoding="utf-8") as marker:
                        marker.write(ownership)
        with exclusive_lock(root / "registry.lock"):
            if not is_owned():
                raise ValueError(f"Invalid storage registry: {root}")
            self.registry = local_path(root / "jobs", managed=True)
            self.registry.mkdir(exist_ok=True)
            yield

    def rows(self):
        return [json_from(path) for path in sorted(self.registry.glob("*.json"))]

    def get(self, identity):
        if not JOB_ID.fullmatch(identity):
            raise ValueError(f"Invalid storage job ID: {identity}")
        row = json_from(self.registry / (identity + ".json"))
        if row["id"] != identity:
            raise ValueError("Storage job identity mismatch.")
        return row

    def put(self, row):
        save_json(self.registry / (row["id"] + ".json"), row)

    def scratch_root(self, project):
        override = os.environ.get("AGIP_SCRATCH_ROOT")
        if override:
            scratch = local_path(override, managed=True)
        else:
            tree = git(ROOT, "rev-parse", "--is-inside-work-tree")
            owner = Path(worktrees(ROOT)[0]["path"]) if tree.returncode == 0 else ROOT
            scratch = local_path(owner / ".qa-evidence" / "AGIP-Scratch", managed=True)
        if scratch.name != "AGIP-Scratch":
            raise ValueError("Select a dedicated AGIP-Scratch directory.")
        ancestor = next((path for path in [scratch.parent, *scratch.parents] if path.is_dir()), project)
        result = git(ancestor, "rev-parse", "--show-toplevel")
        if result.returncode == 0:
            evidence = local_path(Path(result.stdout.strip()) / ".qa-evidence")
            if not scratch.is_relative_to(evidence):
                raise ValueError(f"Scratch in a checkout must be under .qa-evidence: {scratch}")
        return scratch

    def requirements(self, workload, project, output=None, extra=()):
        plan = self.config["workloads"][workload]
        project = local_path(project)
        output = local_path(output if output else project)
        scratch = self.scratch_root(project)
        required = {}
        def add(path, amount):
            volume = Path(path).anchor.upper()
            required[volume] = required.get(volume, 0) + amount
        add(project, plan.get("project", 0))
        add(output, plan.get("output", 0))
        add(scratch, plan.get("scratch", 0))
        add(local_path(self.home), 0)
        app_volumes = {local_path(path).anchor.upper() for path in app_paths()}
        for volume in app_volumes:
            add(volume, plan.get("app", 0))
        for path, amount in extra:
            if type(amount) is not int or amount < 0:
                raise ValueError("Additional reservation bytes must be nonnegative integers.")
            add(local_path(path), amount)
        return project, scratch, required

    def space(self, required):
        available = {volume.upper(): info for volume, info in self.free(required).items()}
        rows = self.rows()
        report = {}
        defaults = self.config["reserves_bytes"]
        for volume, peak in required.items():
            reserve = defaults.get(Path(volume).drive.upper(), defaults["default"])
            other = sum(row["reserved_bytes"].get(volume, 0) for row in rows if row["state"] in OPEN)
            free = available[volume]["free_bytes"]
            margin = free - reserve - other - peak
            report[volume] = dict(available[volume], protected_bytes=reserve, reserved_by_jobs_bytes=other,
                                  peak_bytes=peak, margin_bytes=margin, near_reserve=margin < max(peak, reserve // 4))
        return report

    def check(self, required, *, try_cleanup=False):
        report = self.space(required)
        if try_cleanup and any(row["margin_bytes"] < 0 for row in report.values()):
            plan = self.plan(retention="disposable")
            if plan["entries"]:
                self.execute(plan)
                report = self.space(required)
        if any(row["margin_bytes"] < 0 for row in report.values()):
            raise RuntimeError(f"Insufficient storage. Serialize or use authorized scratch. {json.dumps(report)}")
        return report

    def begin(self, task, role, project, workload, output=None, extra=(), retention="disposable",
              candidate=None, owner_pid=None):
        if not task.strip() or retention not in RETENTION:
            raise ValueError("A task and recognized retention class are required.")
        project, scratch, required = self.requirements(workload, project, output, extra)
        result = git(project, "rev-parse", "--show-toplevel", "HEAD") if project.is_dir() else None
        actual = None
        if result and result.returncode == 0:
            top, head = result.stdout.splitlines()
            if local_path(top) == project:
                actual = head
        commit = candidate or os.environ.get("AGIP_CANDIDATE_COMMIT") or actual
        if commit and not SHA.fullmatch(commit):
            raise ValueError("Supply the full candidate commit SHA.")
        if commit and actual and commit != actual and workload in {"import", "gut", "native-export", "web-export"}:
            raise ValueError("Supplied candidate differs from the checkout HEAD.")
        with self.locked():
            # Import, GUT and export can all read/write a common Godot cache.
            godot_cache = workload in {"import", "gut", "native-export", "web-export"}
            if godot_cache and any(
                row["state"] in OPEN and row["godot_cache"] and row["worktree"] == str(project)
                for row in self.rows()
            ):
                raise RuntimeError(f"A registered job holds this Godot project cache: {project}")
            report = self.check(required, try_cleanup=True)
            scratch = marked_root(scratch, "AGIP-Scratch")
            identity, token = uuid.uuid4().hex, uuid.uuid4().hex
            path = local_path(scratch / identity, managed=True)
            row = {
                "id": identity, "path": str(path), "scratch_root": str(scratch), "task": task,
                "role": role, "worktree": str(project), "candidate": commit or "unidentified",
                "worktree_head": actual,
                "created_utc": utc_now(), "retention": retention, "state": "active",
                "token_digest": hashlib.sha256(token.encode()).hexdigest(),
                "owner_pid": owner_pid or os.getpid(), "workload": workload, "godot_cache": godot_cache,
                "reserved_bytes": required, "space_before": report,
                "output": str(local_path(output)) if output else None,
            }
            self.put(row)
            path.mkdir()
            return {"id": identity, "path": str(path), "token": token, "space_before": report}

    def location(self, row):
        scratch = local_path(row["scratch_root"], managed=True)
        marker = local_path(scratch / ".agip-storage")
        if scratch.name != "AGIP-Scratch" or marker.read_text(encoding="utf-8") != "AGIP storage v1: AGIP-Scratch\n":
            raise ValueError(f"Unrecognized scratch root: {scratch}")
        path = local_path(row["path"], managed=True)
        if not JOB_ID.fullmatch(row["id"]) or path != scratch / row["id"]:
            raise ValueError(f"Scratch path escapes its registration: {path}")
        return path

    def close(self, identity, token, outcome, retained=None, *, auto=False):
        with self.locked():
            row = self.get(identity)
            if hashlib.sha256(token.encode()).hexdigest() != row["token_digest"]:
                raise ValueError("Storage job lease does not match.")
            if row["state"] not in OPEN:
                raise ValueError("Storage job is already closed.")
            return self.finish_row(row, outcome, retained, auto=auto)

    def finish_row(self, row, outcome, retained=None, *, auto=False):
        path = self.location(row)
        if outcome not in {"complete", "failed", "paused", "interrupted"}:
            raise ValueError(f"Invalid job outcome: {outcome}")
        if outcome == "complete" and row["retention"] in RETENTION[:2]:
            row["sealed"] = snapshot(path)
            row["content_hashes"] = file_hashes(path, row["sealed"])
            if row["retention"] == "verified-redundant":
                if not retained:
                    raise ValueError("A verified retained directory is required.")
                row["retained"] = str(local_path(retained))
                self.verify_retained(row)
        row["state"] = outcome
        row["updated_utc"] = utc_now()
        self.put(row)
        if auto and outcome == "complete" and row["retention"] == "disposable":
            self.execute(self.plan({row["id"]}))
            row = self.get(row["id"])
        return {key: value for key, value in row.items()
                if key not in {"token_digest", "sealed", "content_hashes"}}

    def verify_retained(self, row):
        # Retained copies can be in protected toolchain directories and are read-only.
        retained = local_path(row["retained"])
        if any(part.lower() == "agip-scratch" for part in retained.parts):
            raise ValueError("Retained evidence must be outside disposable scratch.")
        for relative, expected in row["content_hashes"].items():
            if sha256(retained / relative) != expected:
                raise ValueError(f"Retained bytes have changed: {relative}")

    def eligible(self, row):
        if row["state"] not in {"complete", "deleting"} or row["retention"] not in RETENTION[:2]:
            return None
        path = self.location(row)
        sealed = row["sealed"]
        current = {} if row["state"] == "deleting" and not path.exists() else snapshot(path)
        if row["state"] == "complete" and current != sealed:
            raise ValueError("Scratch contents changed after the writer closed them.")
        if any(sealed.get(name) != entry for name, entry in current.items()):
            raise ValueError("Scratch contains an unregistered or changed entry.")
        hashes = row.get("content_hashes")
        if hashes is None or any(hashes.get(name) != value for name, value in file_hashes(path, current).items()):
            raise ValueError("Scratch file bytes changed after sealing.")
        if row["retention"] == "verified-redundant":
            self.verify_retained(row)
        return current

    def seal(self, row):
        return fingerprint((row["sealed"], row["content_hashes"]))

    def plan(self, identities=None, *, retention=None):
        entries, held = [], []
        for row in self.rows():
            if identities is not None and row["id"] not in identities:
                continue
            if retention is not None and row["retention"] != retention:
                continue
            try:
                current = self.eligible(row)
            except (OSError, ValueError) as error:
                held.append({"id": row["id"], "path": row["path"], "reason": str(error)})
                continue
            if current is not None:
                entries.append({"id": row["id"], "path": row["path"], "task": row["task"],
                                "retention": row["retention"], "logical_bytes": logical_bytes(current),
                                "seal": self.seal(row)})
            elif row["state"] != "deleted":
                held.append({"id": row["id"], "path": row["path"],
                             "reason": f"{row['state']} / {row['retention']}"})
        return {"created_utc": utc_now(), "entries": entries, "held": held}

    def execute(self, plan):
        """Called under the registry lock. Persist the plan before each execution."""
        receipt = self.registry.parent / ("cleanup-" + uuid.uuid4().hex + ".json")
        save_json(receipt, {"plan": plan, "results": []})
        results = []
        for entry in plan["entries"]:
            row = self.get(entry["id"])
            try:
                current = self.eligible(row)
                if current is None or entry["path"] != row["path"] or entry["seal"] != self.seal(row):
                    raise ValueError("Cleanup plan is stale or does not match the registered artifact.")
                root = self.location(row)
                row["state"] = "deleting"
                self.put(row)
                for name in sorted(current, key=lambda value: (value != ".", value.count("/")), reverse=True):
                    path = local_path(root / name)
                    if not path.is_relative_to(root):
                        raise ValueError(f"Entry escaped the registered scratch directory: {path}")
                    observed = entry_snapshot(path)
                    if observed != current[name]:
                        raise ValueError(f"Entry changed during cleanup: {path}")
                    if observed[0] == "directory":
                        path.rmdir()
                    else:
                        path.unlink()
                row["state"] = "deleted"
                row["deleted_utc"] = utc_now()
                row["seal_digest"] = self.seal(row)
                del row["sealed"], row["content_hashes"]
                row["logical_bytes_removed_in_this_execution"] = logical_bytes(current)
                self.put(row)
                results.append({"id": row["id"], "state": "deleted", "logical_bytes": logical_bytes(current)})
            except (OSError, ValueError) as error:
                results.append({"id": row["id"], "state": "held", "reason": str(error)})
            save_json(receipt, {"plan": plan, "results": results})
        return {"receipt": str(receipt), "results": results}


@contextmanager
def managed_job(task, project, workload, output=None, *, extra=(), retention="disposable"):
    storage = Storage()
    job = storage.begin(os.environ.get("AGIP_STORAGE_TASK", task), os.environ.get("AGIP_STORAGE_ROLE", "writer"),
                        project, workload, output, extra, retention)
    path = Path(job["path"])
    temporary = path / "temp"
    temporary.mkdir()
    prior = {name: os.environ.get(name) for name in ("TEMP", "TMP")}
    os.environ.update({name: str(temporary) for name in prior})
    try:
        yield path
    except KeyboardInterrupt:
        storage.close(job["id"], job["token"], "interrupted")
        print(f"Interrupted storage job {job['id']} remains held at {job['path']}", file=sys.stderr)
        raise
    except BaseException:
        try:
            storage.close(job["id"], job["token"], "failed")
        except (OSError, ValueError, RuntimeError) as error:
            print(f"Storage finalization deferred: {error}", file=sys.stderr)
        print(f"Failed job diagnostics held at {job['path']}", file=sys.stderr)
        raise
    else:
        row = storage.close(job["id"], job["token"], "complete", auto=True)
        if row["retention"] == "disposable" and row["state"] != "deleted":
            print(f"Closed scratch remains held at {job['path']}", file=sys.stderr)
    finally:
        for name, value in prior.items():
            if value is None:
                os.environ.pop(name, None)
            else:
                os.environ[name] = value


def tracked_closure(project, record, line):
    project = local_path(project)
    record = local_path(record)
    if not record.is_relative_to(project / "docs" / "records"):
        raise ValueError("Closure evidence must be in docs/records.")
    version = git(project, "show", "HEAD:" + record.relative_to(project).as_posix())
    if version.returncode or line not in version.stdout.splitlines():
        raise ValueError(f"Tracked closure must include the full line: {line}")


def live_processes(path, owner_pid=0):
    if os.name != "nt":
        raise RuntimeError("Workstation process checks require Windows.")
    # Pass the path as data. Emit only PIDs, never command lines.
    command = (
        "$needle=$env:AGIP_STORAGE_PROCESS_TARGET.Replace('/','\\'); "
        "$owner=[int]$env:AGIP_STORAGE_PROCESS_OWNER; "
        "$caller=[int]$env:AGIP_STORAGE_PROCESS_CALLER; "
        "Get-CimInstance Win32_Process -ErrorAction Stop | Where-Object { "
        "$_.ProcessId -ne $PID -and $_.ProcessId -ne $caller -and (($owner -gt 0 -and $_.ProcessId -eq $owner) -or "
        "($_.ExecutablePath -and $_.ExecutablePath.Replace('/','\\').IndexOf($needle,"
        "[StringComparison]::OrdinalIgnoreCase) -ge 0) -or "
        "($_.CommandLine -and $_.CommandLine.Replace('/','\\').IndexOf($needle,"
        "[StringComparison]::OrdinalIgnoreCase) -ge 0)) } "
        "| Select-Object -ExpandProperty ProcessId"
    )
    result = subprocess.check_output(
        ["powershell.exe", "-NoProfile", "-Command", command], text=True,
        env=dict(os.environ, AGIP_STORAGE_PROCESS_TARGET=str(path), AGIP_STORAGE_PROCESS_OWNER=str(owner_pid),
                 AGIP_STORAGE_PROCESS_CALLER=str(os.getpid())),
    )
    return [int(value) for value in result.split()]


def check_worktree(storage, project, target, closure):
    target = local_path(target, managed=True)
    entries = worktrees(project)
    item = next((row for row in entries[1:] if path_key(row["path"]) == path_key(target)), None)
    if not item or "locked" in item or "prunable" in item:
        raise ValueError("Target must be a present, unlocked linked worktree.")
    status = git(target, "status", "--porcelain=v1", "--untracked-files=all", "--ignored=matching", "-z")
    unique = git(project, "rev-list", "--count", item["head"], "--not", "--branches", "--tags", "--remotes")
    if status.returncode or unique.returncode:
        raise RuntimeError("Could not establish worktree status and reachability.")
    reasons = []
    if status.stdout:
        reasons.append("Tracked, untracked or ignored files require inspection.")
    if int(unique.stdout):
        reasons.append("Candidate has commits outside branches, tags and remote refs.")
    if any(row["state"] in OPEN and path_key(row["worktree"]) == path_key(target) for row in storage.rows()):
        reasons.append("An open storage lease references this worktree.")
    if not closure:
        reasons.append("Writer/reviewer closure and evidence preservation have not been attested.")
    else:
        tracked_closure(project, closure, f"Storage worktree closed {item['head']} {target}")
        if live_processes(target):
            reasons.append("Current process references the worktree.")
    return {"worktree": item, "eligible_for_normal_git_removal": not reasons, "holds": reasons}


def extra_bytes(values):
    result = []
    for value in values:
        path, separator, amount = value.rpartition("=")
        if not separator:
            raise ValueError("Use --bytes PATH=COUNT.")
        result.append((path, int(amount)))
    return result


def cli():
    parser = argparse.ArgumentParser(description=__doc__)
    operations = parser.add_subparsers(dest="operation", required=True)
    for name in ("preflight", "begin", "run"):
        command = operations.add_parser(name)
        command.add_argument("workload", choices=tuple(budget_config()["workloads"]))
        command.add_argument("--project", type=Path, default=ROOT)
        command.add_argument("--output", type=Path)
        command.add_argument("--bytes", action="append", default=[])
        if name != "preflight":
            command.add_argument("--task", required=True)
            command.add_argument("--role", choices=("writer", "reviewer", "substitute-reviewer"), default="writer")
            command.add_argument("--candidate")
            command.add_argument("--retention", choices=RETENTION, default="disposable")
        if name == "begin":
            command.add_argument("--owner-pid", type=int, required=True)
    finish = operations.add_parser("finish")
    finish.add_argument("id")
    finish.add_argument("outcome", choices=("complete", "failed", "paused", "interrupted"))
    finish.add_argument("--lease", required=True)
    finish.add_argument("--retained", type=Path)
    finish.add_argument("--auto", action="store_true")
    recover = operations.add_parser("recover")
    recover.add_argument("id")
    recover.add_argument("--record", type=Path, required=True)
    recover.add_argument("--retained", type=Path)
    recover.add_argument("--outcome", choices=("failed", "complete"), required=True)
    plan = operations.add_parser("cleanup-plan")
    plan.add_argument("--output", type=Path)
    cleanup = operations.add_parser("cleanup")
    cleanup.add_argument("plan", type=Path)
    operations.add_parser("status")
    worktree_check = operations.add_parser("worktree-check")
    worktree_check.add_argument("path", type=Path)
    worktree_check.add_argument("--project", type=Path, default=ROOT)
    worktree_check.add_argument("--record", type=Path)

    arguments = sys.argv[1:]
    child = []
    if arguments and arguments[0] == "run" and "--" in arguments:
        boundary = arguments.index("--")
        child, arguments = arguments[boundary + 1:], arguments[:boundary]
    args = parser.parse_args(arguments)
    storage = Storage()
    output = None
    if args.operation == "preflight":
        _, _, required = storage.requirements(args.workload, args.project, args.output, extra_bytes(args.bytes))
        if args.workload in {"archive", "capture", "batch"} and not args.bytes:
            raise ValueError("Supply the measured peak with --bytes PATH=COUNT.")
        with storage.locked():
            output = storage.check(required)
    elif args.operation in {"begin", "run"}:
        if args.operation == "run" and not child:
            raise ValueError("Supply the child command after --.")
        if args.workload in {"archive", "capture", "batch"} and not args.bytes:
            raise ValueError("Supply the measured peak with --bytes PATH=COUNT.")
        output = storage.begin(args.task, args.role, args.project, args.workload, args.output,
                               extra_bytes(args.bytes), args.retention, args.candidate,
                               getattr(args, "owner_pid", None))
        if args.operation == "run":
            scratch = Path(output["path"])
            temporary = scratch / "temp"
            temporary.mkdir()
            environment = dict(os.environ, TEMP=str(temporary), TMP=str(temporary),
                               AGIP_JOB_SCRATCH=str(scratch), AGIP_STORAGE_TASK=args.task,
                               AGIP_STORAGE_ROLE=args.role)
            try:
                code = subprocess.run(child, env=environment).returncode
            except KeyboardInterrupt:
                storage.close(output["id"], output["token"], "interrupted")
                raise
            except OSError:
                storage.close(output["id"], output["token"], "failed")
                raise
            try:
                result = storage.close(output["id"], output["token"], "failed" if code else "complete", auto=True)
                print(f"Storage job {result['id']} {result['state']} {result['path']}", file=sys.stderr)
            except (OSError, ValueError, RuntimeError) as error:
                print(f"Storage finalization held at {scratch}: {error}", file=sys.stderr)
            return code
    elif args.operation == "finish":
        output = storage.close(args.id, args.lease, args.outcome, args.retained, auto=args.auto)
    else:
        with storage.locked():
            if args.operation == "status":
                output = [
                    {key: value for key, value in row.items()
                     if key not in {"token_digest", "sealed", "content_hashes"}}
                    for row in storage.rows() if row["state"] != "deleted"
                ]
            elif args.operation == "cleanup-plan":
                output = storage.plan()
                if args.output:
                    destination = local_path(args.output)
                    with destination.open("x", encoding="utf-8") as stream:
                        json.dump(output, stream, indent=2)
            elif args.operation == "cleanup":
                output = storage.execute(json_from(args.plan))
            elif args.operation == "worktree-check":
                output = check_worktree(storage, args.project, args.path, args.record)
            elif args.operation == "recover":
                row = storage.get(args.id)
                if row["state"] not in OPEN | {"failed"}:
                    raise ValueError("Only held jobs need handoff recovery.")
                tracked_closure(ROOT, args.record, f"Storage job closed {args.id} {args.outcome}")
                if live_processes(row["path"], row["owner_pid"]):
                    raise RuntimeError("The owner PID or a process referencing scratch is still present.")
                output = storage.finish_row(row, args.outcome, args.retained)
    print(json.dumps(output))
    if args.operation == "cleanup" and any(result["state"] != "deleted" for result in output["results"]):
        return 1
    return 0


if __name__ == "__main__":
    try:
        sys.exit(cli())
    except (OSError, ValueError, RuntimeError, subprocess.SubprocessError) as error:
        print(f"Storage: {error}", file=sys.stderr)
        sys.exit(2)
