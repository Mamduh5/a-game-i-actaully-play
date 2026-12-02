"""Create, verify or retrieve a lossless local evidence ZIP with SHA-256 identities."""

import argparse
from hashlib import sha256
import json
import ntpath
from pathlib import Path, PureWindowsPath
import re
import stat
import sys
from zipfile import BadZipFile, ZIP_DEFLATED, ZIP_STORED, ZipFile

from storage import local_path, managed_job, sha256 as file_digest, snapshot


is_reserved = getattr(ntpath, "isreserved", lambda part: PureWindowsPath(part).is_reserved())


def relative_name(name):
    parts = name.split("/")
    if any(
        not part or part in {".", ".."} or part.endswith((".", " ")) or
        re.search(r'[\\:*?"<>|\x00-\x1f]', part) or is_reserved(part)
        for part in parts
    ):
        raise ValueError(f"Unsafe archive member: {name!r}")
    return name


def unique_object(pairs):
    result = {}
    for key, value in pairs:
        if key in result:
            raise ValueError(f"Duplicate evidence manifest key: {key!r}")
        result[key] = value
    return result


def manifest_from(path):
    manifest = json.loads(local_path(path).read_text(encoding="utf-8-sig"), object_pairs_hook=unique_object)
    return validate_manifest(manifest)


def validate_manifest(manifest):
    if not isinstance(manifest, dict) or not manifest:
        raise ValueError("Evidence manifest must enumerate the original files.")
    seen_members = set()
    seen_spellings = {}
    for name, entry in manifest.items():
        relative_name(name)
        if not isinstance(entry, dict) or type(entry.get("bytes")) is not int or entry["bytes"] < 0:
            raise ValueError(f"Invalid evidence byte count: {name}")
        if not isinstance(entry.get("sha256"), str) or not re.fullmatch(r"[a-f0-9]{64}", entry["sha256"]):
            raise ValueError(f"Invalid evidence SHA-256: {name}")
        if name.casefold() in seen_members:
            raise ValueError(f"Case-insensitive evidence path collision: {name}")
        seen_members.add(name.casefold())
        for path in (Path(name), *Path(name).parents[:-1]):
            spelling = path.as_posix()
            if seen_spellings.setdefault(spelling.casefold(), spelling) != spelling:
                raise ValueError(f"Case mismatch in evidence directory: {spelling}")
    for name in manifest:
        if any(path.as_posix().casefold() in seen_members for path in Path(name).parents[:-1]):
            raise ValueError(f"Evidence file is also a parent directory: {name}")
    return manifest


def measure_originals(source):
    return validate_manifest({
        name: {"bytes": entry[3], "sha256": file_digest(source / name)}
        for name, entry in snapshot(source).items() if entry[0] == "file"
    })


def verify_zip(archive, manifest, restore=None):
    with ZipFile(archive) as package:
        names = set()
        for entry in package.infolist():
            name = relative_name(entry.filename)
            kind = stat.S_IFMT(entry.external_attr >> 16)
            if (entry.orig_filename != name or name in names or name not in manifest or
                    kind not in (0, stat.S_IFREG) or
                    entry.compress_type not in (ZIP_DEFLATED, ZIP_STORED) or entry.flag_bits & 1):
                raise ValueError(f"Unexpected, duplicate or unsupported archive member: {name}")
            expected = manifest[name]
            if entry.file_size != expected["bytes"]:
                raise ValueError(f"Unexpected archive member size: {name}")
            names.add(name)
            digest = sha256()
            with package.open(entry) as member:
                if restore is None:
                    for block in iter(lambda: member.read(1024 * 1024), b""):
                        digest.update(block)
                else:
                    path = local_path(restore / name)
                    if not path.is_relative_to(restore):
                        raise ValueError(f"Archive member escapes restore root: {name}")
                    path.parent.mkdir(parents=True, exist_ok=True)
                    with path.open("xb") as output:
                        for block in iter(lambda: member.read(1024 * 1024), b""):
                            digest.update(block)
                            output.write(block)
                    if file_digest(path) != expected["sha256"]:
                        raise ValueError(f"Restored file SHA-256 mismatch: {name}")
            if digest.hexdigest() != expected["sha256"]:
                raise ValueError(f"Archive member SHA-256 mismatch: {name}")
        if names != manifest.keys():
            raise ValueError("Archive omits recorded evidence.")


def create_archive(source, archive, manifest_path):
    source = local_path(source)
    archive = local_path(archive, managed=True)
    manifest_path = local_path(manifest_path, managed=True)
    if archive == manifest_path or any(
        path.exists() or path.is_relative_to(source) for path in (archive, manifest_path)
    ):
        raise ValueError("Use new archive and manifest paths outside the source directory.")
    manifest = measure_originals(source)
    size = sum(entry["bytes"] for entry in manifest.values())
    overhead = size // 50 + sum(512 + 4 * len(name.encode("utf-8")) for name in manifest)
    with managed_job("archive evidence", source, "archive", output=archive,
                     extra=[(archive, size + overhead), (manifest_path, overhead)]):
        with ZipFile(archive, "x", compression=ZIP_DEFLATED, allowZip64=True) as package:
            for name in manifest:
                package.write(local_path(source / name), name)
        verify_zip(archive, manifest)
        with manifest_path.open("x", encoding="utf-8") as output:
            json.dump(manifest, output, indent=2, sort_keys=True)
    return manifest


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command", required=True)
    create = commands.add_parser("create")
    create.add_argument("source", type=Path)
    verify = commands.add_parser("verify")
    for operation in (create, verify):
        operation.add_argument("archive", type=Path)
        operation.add_argument("manifest", type=Path)
    verify.add_argument("--restore", type=Path, help="New local directory for byte-verified retrieval")
    args = parser.parse_args()
    archive = local_path(args.archive)
    if args.command == "create":
        manifest = create_archive(args.source, archive, args.manifest)
    else:
        manifest = manifest_from(args.manifest)
        verify_zip(archive, manifest)
        if args.restore:
            restore = local_path(args.restore, managed=True)
            size = sum(entry["bytes"] + 4096 for entry in manifest.values())
            with managed_job("retrieve archived evidence", archive.parent, "archive", output=restore,
                             extra=[(restore, size)]):
                restore.mkdir()
                verify_zip(archive, manifest, restore)
    print(json.dumps({"files_verified": len(manifest), "archive_sha256": file_digest(archive)}))


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, RuntimeError, BadZipFile) as error:
        print(f"Evidence archive: {error}", file=sys.stderr)
        sys.exit(2)
