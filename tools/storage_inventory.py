"""Read-only Windows storage measurements for repository and explicit local roots."""

import argparse
from collections import Counter
import ctypes
from ctypes import wintypes
from datetime import datetime, timezone
import json
import os
from pathlib import Path
import shutil
import stat
import subprocess


REPARSE = getattr(stat, "FILE_ATTRIBUTE_REPARSE_POINT", 0x400)
SUFFIX_GROUPS = {
    "exports_and_libraries": {".exe", ".pck", ".dll", ".wasm"},
    "archives": {".zip", ".7z", ".tar", ".gz", ".tpz", ".rar"},
    "images_and_recordings": {".png", ".webp", ".jpg", ".mp4", ".webm", ".mkv", ".wav", ".ogg"},
    "diagnostics": {".log", ".jsonl", ".trace", ".prof", ".dmp"},
    "databases": {".db", ".sqlite", ".sqlite3", ".wal", ".journal"},
}


def utc_now():
    return datetime.now(timezone.utc).isoformat()


def path_key(path):
    return os.path.normcase(os.path.abspath(path))


def volume_free(paths):
    volumes = {}
    for path in paths:
        volume = Path(path).anchor
        if not volume or volume in volumes:
            continue
        total, used, free = shutil.disk_usage(volume)
        volumes[volume] = {"capacity_bytes": total, "used_bytes": used, "free_bytes": free}
    return volumes


def is_reparse(info):
    return bool(getattr(info, "st_file_attributes", 0) & REPARSE) or stat.S_ISLNK(info.st_mode)


def assert_plain_ancestors(path):
    for part in [*reversed(path.parents), path]:
        if is_reparse(part.lstat()):
            raise ValueError(f"Reparse point in inventory path: {part}")


class Allocations:
    """Get file allocation and link count without reading file data."""

    class StandardInfo(ctypes.Structure):
        _fields_ = (("allocation", ctypes.c_longlong), ("length", ctypes.c_longlong),
                    ("links", wintypes.DWORD), ("delete_pending", ctypes.c_ubyte),
                    ("directory", ctypes.c_ubyte))

    def __init__(self):
        kernel = ctypes.WinDLL("kernel32", use_last_error=True)
        self.open = kernel.CreateFileW
        self.open.argtypes = (wintypes.LPCWSTR, wintypes.DWORD, wintypes.DWORD, wintypes.LPVOID,
                              wintypes.DWORD, wintypes.DWORD, wintypes.HANDLE)
        self.open.restype = wintypes.HANDLE
        self.query = kernel.GetFileInformationByHandleEx
        self.query.argtypes = (wintypes.HANDLE, ctypes.c_int, wintypes.LPVOID, wintypes.DWORD)
        self.close = kernel.CloseHandle
        self.close.argtypes = (wintypes.HANDLE,)

    def __call__(self, path):
        # READ_ATTRIBUTES, share read/write/delete, OPEN_EXISTING, OPEN_REPARSE_POINT.
        handle = self.open(str(path), 0x80, 7, None, 3, 0x00200000, None)
        if handle == ctypes.c_void_p(-1).value:
            raise ctypes.WinError(ctypes.get_last_error())
        try:
            result = self.StandardInfo()
            if not self.query(handle, 1, ctypes.byref(result), ctypes.sizeof(result)):
                raise ctypes.WinError(ctypes.get_last_error())
            return max(0, result.allocation), result.links
        finally:
            self.close(handle)


def worktrees(checkout):
    result = subprocess.check_output(
        ["git", "-C", str(checkout), "worktree", "list", "--porcelain", "-z"],
        encoding="utf-8", errors="replace",
    )
    entries = []
    for item in result.split("\0"):
        name, _, value = item.partition(" ")
        if name == "worktree":
            entries.append({"path": value})
        elif name:
            entries[-1][name.lower()] = value or True
    return entries


def repository_roots(checkout):
    git_dir = subprocess.check_output(
        ["git", "-C", str(checkout), "rev-parse", "--path-format=absolute", "--git-common-dir"],
        encoding="utf-8",
    ).strip()
    roots = []
    for tree in worktrees(checkout):
        root = Path(tree["path"])
        reference = tree.get("branch", tree.get("head", "unknown"))
        roots.append((root, "checkout source and local files", reference))
        for name, category in ((".godot", "Godot import/cache"), ("build", "build outputs"),
                               (".qa-evidence", "QA evidence and retained execution outputs")):
            path = root / name
            if path.is_dir():
                roots.append((path, category, reference))
    roots.append((Path(git_dir), "Git shared metadata and object storage", "all worktrees"))
    lfs = subprocess.check_output(["git", "-C", str(checkout), "lfs", "env"], encoding="utf-8")
    for key, _, value in (line.partition("=") for line in lfs.splitlines()):
        if key in {"LocalMediaDir", "TempDir"} and value and Path(value).is_dir():
            roots.append((Path(value), "Git LFS " + key, "all worktrees"))
    return roots


def inspect_roots(roots, allocated=False):
    """Measure disjoint paths by carving out explicitly measured nested roots."""
    unique = {}
    for path, category, reference in roots:
        root = Path(path).absolute()
        try:
            assert_plain_ancestors(root)
            root = root.resolve(strict=True)
        except (OSError, ValueError):
            pass  # Report inaccessible or reparse-point roots as held.
        unique[path_key(root)] = (root, category, reference)
    file_ids = set()
    allocation = Allocations() if allocated and os.name == "nt" else None
    alloc_supported = allocation is not None or (allocated and os.name != "nt")
    rows = []
    for _, (root, category, reference) in sorted(unique.items()):
        row = {
            "path": str(root), "volume": root.anchor, "owner_or_category": category,
            "reference": reference, "status": "unverified", "regenerability": "unverified",
            "disposition": "hold", "logical_bytes": 0, "file_count": 0, "hardlink_aliases": 0,
            "allocated_bytes_observed": 0 if alloc_supported else None,
            "allocation_unknown_files": 0, "reparse_points_skipped": 0, "errors": 0,
        }
        kinds = Counter()
        kind_files = Counter()
        rows.append(row)
        def count_file(path, info):
            if not stat.S_ISREG(info.st_mode):
                row["errors"] += 1
                return
            size = None
            links = info.st_nlink
            if alloc_supported:
                try:
                    size, links = allocation(path) if allocation else (info.st_blocks * 512, links)
                except OSError:
                    row["allocation_unknown_files"] += 1
            if links != 1:
                try:
                    identity = path.stat(follow_symlinks=False)
                    if identity.st_nlink > 1 and identity.st_ino:
                        key = (identity.st_dev, identity.st_ino)
                        if key in file_ids:
                            row["hardlink_aliases"] += 1
                            return
                        file_ids.add(key)
                except OSError:
                    row["errors"] += 1
            kind = next((name for name, extensions in SUFFIX_GROUPS.items()
                         if path.suffix.lower() in extensions), "other")
            row["file_count"] += 1
            row["logical_bytes"] += info.st_size
            row["allocated_bytes_observed"] = (
                row["allocated_bytes_observed"] + size if size is not None
                else row["allocated_bytes_observed"]
            )
            kinds[kind] += info.st_size
            kind_files[kind] += 1

        try:
            assert_plain_ancestors(root)
            if root.is_file():
                count_file(root, root.lstat())
                row["kinds"] = {name: {"bytes": size, "files": kind_files[name]}
                                for name, size in kinds.items()}
                continue
        except (OSError, ValueError) as error:
            row["errors"] += 1
            row["root_error"] = type(error).__name__
            continue

        pending = [root]
        while pending:
            directory = pending.pop()
            try:
                with os.scandir(directory) as entries:
                    for entry in entries:
                        if path_key(entry.path) in unique:
                            continue
                        try:
                            info = entry.stat(follow_symlinks=False)
                            if is_reparse(info):
                                row["reparse_points_skipped"] += 1
                            elif stat.S_ISDIR(info.st_mode):
                                pending.append(Path(entry.path))
                            else:
                                count_file(Path(entry.path), info)
                        except OSError:
                            row["errors"] += 1
            except OSError:
                row["errors"] += 1
        row["kinds"] = {name: {"bytes": size, "files": kind_files[name]}
                        for name, size in kinds.items()}
    return sorted(rows, key=lambda row: row["logical_bytes"], reverse=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--checkout", type=Path, default=Path(__file__).resolve().parents[1])
    parser.add_argument("--root", metavar="CATEGORY=PATH", action="append", default=[])
    parser.add_argument("--only-roots", action="store_true")
    parser.add_argument("--allocated", action="store_true")
    parser.add_argument("--output", type=Path, help="New JSON report path")
    args = parser.parse_args()
    roots = [] if args.only_roots else repository_roots(args.checkout)
    for specification in args.root:
        category, separator, value = specification.partition("=")
        if not category or not separator or not value:
            parser.error("--root requires CATEGORY=PATH")
        roots.append((Path(value), category, "explicit local inventory root"))
    report = {"started_utc": utc_now(), "volumes": volume_free(
        [Path(path).absolute() for path, _, _ in roots] +
        [os.environ[name] for name in ("TEMP", "TMP", "APPDATA", "LOCALAPPDATA") if name in os.environ]
    )}
    report["rows"] = inspect_roots(roots, args.allocated)
    report["finished_utc"] = utc_now()
    serialized = json.dumps(report, indent=2)
    if args.output:
        with args.output.open("x", encoding="utf-8") as output:
            output.write(serialized + "\n")
    else:
        print(serialized)


if __name__ == "__main__":
    main()
