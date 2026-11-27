#!/usr/bin/env python3
"""Build an allowlisted, reproducible two-folder Gankmark installation ZIP."""

from __future__ import annotations

import argparse
import hashlib
import json
from pathlib import Path, PurePosixPath
import re
import stat
import sys
import zipfile


ROOT = Path(__file__).resolve().parents[1]
CORE_VERSION = r"(?:0|[1-9][0-9]*)\.(?:0|[1-9][0-9]*)\.(?:0|[1-9][0-9]*)"
TAG_PATTERN = re.compile(rf"v(?P<version>{CORE_VERSION})(?P<beta>-beta\.[1-9][0-9]*)?")
MAIN_RUNTIME = (
    "Compat.lua", "Migration.lua", "Health.lua", "Range.lua", "Detection.lua",
    "Model.lua", "Features.lua", "Context.lua", "Memory.lua", "Relations.lua",
    "SocialCapture.lua", "Blacklist.lua", "CombatClick.lua", "UI.lua",
    "Panels.lua", "Book.lua", "Core.lua",
)
PUBLIC_DOCUMENTS = ("LICENSE", "THIRD_PARTY_NOTICES.txt", "README.md", "README_RU.md", "CHANGELOG.md")
HELPER_RUNTIME = ("MigrationBridge.lua",)
FIXED_TIMESTAMP = (1980, 1, 1, 0, 0, 0)


def digest(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def read_source(relative: str) -> bytes:
    path = PurePosixPath(relative)
    if path.is_absolute() or any(part in ("", ".", "..") for part in relative.split("/")) or "\\" in relative:
        raise ValueError(f"Unsafe source path: {relative!r}")
    current = ROOT
    for part in path.parts:
        current = current / part
        if current.is_symlink():
            raise ValueError(f"Symlinks are not allowed in release inputs: {relative}")
    if not current.is_file():
        raise ValueError(f"Missing release input: {relative}")
    return current.read_bytes()


def read_toc(relative: str, expected_runtime: tuple[str, ...]) -> tuple[str, bytes]:
    data = read_source(relative)
    text = data.decode("utf-8-sig")
    versions = re.findall(r"^##\s*Version:\s*(\S+)\s*$", text, re.MULTILINE)
    if len(versions) != 1 or not re.fullmatch(CORE_VERSION, versions[0]):
        raise ValueError(f"Expected one semantic core Version header in {relative}")
    entries = tuple(line.strip() for line in text.splitlines() if line.strip() and not line.lstrip().startswith("#"))
    for entry in entries:
        if not re.fullmatch(r"[A-Za-z][A-Za-z0-9_]*\.lua", entry):
            raise ValueError(f"Unsafe or unsupported TOC entry in {relative}: {entry!r}")
    if len(entries) != len(set(entries)):
        raise ValueError(f"Duplicate TOC entry in {relative}")
    if entries != expected_runtime:
        raise ValueError(f"TOC runtime differs from the release allowlist: {relative}; update the allowlist deliberately")
    return versions[0], data


def collect_inputs(tag: str | None) -> tuple[str, str, dict[str, bytes]]:
    version, main_toc = read_toc("Gankmark/Gankmark.toc", MAIN_RUNTIME)
    helper_version, helper_toc = read_toc("compatibility/ForeverSentry/ForeverSentry.toc", HELPER_RUNTIME)
    compat = read_source("Gankmark/Compat.lua")
    code_versions = re.findall(r'^S\.VERSION\s*=\s*"([^"\r\n]+)"\s*$', compat.decode("utf-8-sig"), re.MULTILINE)
    if helper_version != version or code_versions != [version]:
        raise ValueError("Version mismatch: both TOCs and Compat.lua must have the same version")
    release_type = "development"
    if tag is not None:
        match = TAG_PATTERN.fullmatch(tag)
        if match is None:
            raise ValueError("Invalid tag; use vX.Y.Z or vX.Y.Z-beta.N")
        if match["version"] != version:
            raise ValueError(f"Tag version {match['version']} differs from addon version {version}")
        release_type = "beta" if match["beta"] else "release"

    payload = {
        "Gankmark/Gankmark.toc": main_toc,
        "ForeverSentry/ForeverSentry.toc": helper_toc,
    }
    for name in (*MAIN_RUNTIME, *PUBLIC_DOCUMENTS):
        payload[f"Gankmark/{name}"] = read_source(f"Gankmark/{name}")
    for name in HELPER_RUNTIME:
        payload[f"ForeverSentry/{name}"] = read_source(f"compatibility/ForeverSentry/{name}")
    return version, release_type, dict(sorted(payload.items()))


def build(tag: str | None, output_dir: Path) -> Path:
    version, release_type, payload = collect_inputs(tag)
    output_dir.mkdir(parents=True, exist_ok=True)
    archive = output_dir / f"Gankmark-{version}.zip"
    manifest_path = output_dir / "manifest.json"
    sums_path = output_dir / "SHA256SUMS"
    for path in (archive, manifest_path, sums_path):
        if path.is_symlink():
            raise ValueError(f"Refusing to overwrite a symlink: {path.name}")
    with zipfile.ZipFile(archive, "w", compression=zipfile.ZIP_DEFLATED, compresslevel=9) as bundle:
        for name, data in payload.items():
            info = zipfile.ZipInfo(name, date_time=FIXED_TIMESTAMP)
            info.create_system = 3
            info.external_attr = (stat.S_IFREG | 0o644) << 16
            info.compress_type = zipfile.ZIP_DEFLATED
            bundle.writestr(info, data, compress_type=zipfile.ZIP_DEFLATED, compresslevel=9)

    with zipfile.ZipFile(archive) as bundle:
        if bundle.namelist() != list(payload) or bundle.testzip() is not None:
            raise ValueError("Archive names or CRC validation failed")
        for name, data in payload.items():
            if bundle.read(name) != data:
                raise ValueError(f"Archive payload verification failed: {name}")

    archive_bytes = archive.read_bytes()
    manifest = {
        "addon": "Gankmark",
        "version": version,
        "tag": tag,
        "release_type": release_type,
        "game": "WoW Forever",
        "game_version": "1.60.1",
        "interface": 16001,
        "archive": archive.name,
        "archive_sha256": digest(archive_bytes),
        "archive_size": len(archive_bytes),
        "file_count": len(payload),
        "files": [{"path": name, "size": len(data), "sha256": digest(data)} for name, data in payload.items()],
    }
    manifest_path.write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    sums_path.write_text(
        f"{digest(archive_bytes)}  {archive.name}\n{digest(manifest_path.read_bytes())}  {manifest_path.name}\n",
        encoding="utf-8",
    )
    print(f"Built {archive.name}: {len(payload)} files, {len(archive_bytes)} bytes")
    print(f"SHA-256: {digest(archive_bytes)}")
    return archive


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--tag", help="Validate an explicit release tag: vX.Y.Z or vX.Y.Z-beta.N")
    parser.add_argument("--output-dir", type=Path, default=ROOT / "dist", help="Artifact directory; default: dist/")
    args = parser.parse_args()
    try:
        build(args.tag, args.output_dir)
    except (OSError, UnicodeError, ValueError, zipfile.BadZipFile) as error:
        print(f"Release build failed: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
