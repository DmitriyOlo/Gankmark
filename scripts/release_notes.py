#!/usr/bin/env python3
"""Generate release text and in-game highlights from Gankmark/CHANGELOG.md.

New version headings end with enUS or ruRU. Historical headings using Beta /
бета remain supported. Edit the changelog, then run --write-lua; builds reject
stale generated Lua rather than silently packaging an uncommitted derivative.
"""

from __future__ import annotations

import argparse
from dataclasses import dataclass
from pathlib import Path
import re
import sys


ROOT = Path(__file__).resolve().parents[1]
VERSION = r"(?:0|[1-9][0-9]*)\.(?:0|[1-9][0-9]*)\.(?:0|[1-9][0-9]*)"
LOCALES = ("enUS", "ruRU")


@dataclass(frozen=True)
class Section:
    header: str
    body: str
    beta: bool

    @property
    def markdown(self) -> str:
        return self.header + "\n\n" + self.body.strip() + "\n"


def sections(text: str, version: str) -> dict[str, Section]:
    if not re.fullmatch(VERSION, version):
        raise ValueError("Expected a core version such as 0.16.0")
    found: dict[str, Section] = {}
    chunks = re.split(r"(?m)(?=^## )", text)
    for chunk in chunks:
        lines = chunk.splitlines()
        if not lines or not re.match(r"^## " + re.escape(version) + r"(?:\s|$)", lines[0]):
            continue
        header, body = lines[0], "\n".join(lines[1:]).strip()
        explicit = re.findall(r"\b(enUS|ruRU)\b", header)
        if len(explicit) > 1:
            raise ValueError(f"Ambiguous locale in heading: {header}")
        locale = explicit[0] if explicit else ("ruRU" if re.search(r"[А-Яа-яЁё]", header) else "enUS")
        if locale in found:
            raise ValueError(f"Duplicate {locale} release notes for {version}")
        if not body:
            raise ValueError(f"Empty {locale} release notes for {version}")
        found[locale] = Section(header, body, bool(re.search(r"(?i)\bbeta\b|бета", header)))
    missing = set(LOCALES) - set(found)
    if missing:
        raise ValueError(f"Missing {', '.join(sorted(missing))} release notes for {version}")
    if found["enUS"].beta != found["ruRU"].beta:
        raise ValueError("English and Russian release channels disagree")
    return found


def plain_markdown(text: str) -> str:
    # Highlights support normal text, emphasis, inline code and link labels.
    text = re.sub(r"\[([^\]]+)\]\([^)]*\)", r"\1", text)
    return text.replace("**", "").replace("`", "").strip()


def highlights(section: Section) -> list[str]:
    result: list[str] = []
    for line in section.body.splitlines():
        if line.startswith("- "):
            result.append(plain_markdown(line[2:]))
        elif line.startswith("  ") and result:
            result[-1] += " " + plain_markdown(line)
    if not 1 <= len(result) <= 7:
        raise ValueError("Each release needs 1–7 top-level highlights for the in-game window")
    if any(not item or "|" in item or "\x00" in item for item in result):
        raise ValueError("Highlights must be nonempty plain text without WoW markup")
    return result


def lua_string(text: str) -> str:
    # JSON's \u escapes are not valid in Lua 5.1. Keep UTF-8 bytes literal.
    return '"' + text.replace("\\", "\\\\").replace('"', '\\"').replace("\r", "\\r").replace("\n", "\\n").replace("\t", "\\t") + '"'


def lua_notes(version: str, notes: dict[str, Section]) -> str:
    lines = ["-- Generated from CHANGELOG.md by scripts/release_notes.py; do not edit.",
             "local _, S = ...", "S.ReleaseNotes = {", "    version = " + lua_string(version) + ",",
             "    beta = " + ("true" if notes["enUS"].beta else "false") + ","]
    for locale in LOCALES:
        lines.append("    " + locale + " = {")
        lines.extend("        " + lua_string(item) + "," for item in highlights(notes[locale]))
        lines.append("    },")
    lines.extend(["}", ""])
    return "\n".join(lines)


def check_generated(path: Path, version: str, notes: dict[str, Section]) -> None:
    expected = lua_notes(version, notes)
    if not path.is_file() or path.read_text(encoding="utf-8") != expected:
        raise ValueError("ReleaseNotes.lua is stale; run python3 scripts/release_notes.py --write-lua")


def validate_tag(tag: str | None, version: str, notes: dict[str, Section]) -> None:
    if tag is None:
        return
    match = re.fullmatch(r"v(" + VERSION + r")(-beta\.[1-9][0-9]*)?", tag)
    if match is None or match[1] != version:
        raise ValueError("Release tag must match the selected core version")
    if not match[2] and notes["enUS"].beta:
        raise ValueError("Stable tag conflicts with Beta release notes")
    if match[2] and not notes["enUS"].beta:
        raise ValueError("Beta tag conflicts with stable release notes")


def output_notes(version: str, notes: dict[str, Section]) -> dict[str, bytes]:
    intro = {
        "enUS": "Install the single Gankmark folder from the ZIP into Interface/AddOns. Keep SavedVariables when updating.",
        "ruRU": "Установи единственную папку Gankmark из ZIP в Interface/AddOns. При обновлении сохрани SavedVariables.",
    }
    per_locale = {locale: intro[locale] + "\n\n" + notes[locale].markdown for locale in LOCALES}
    combined = per_locale["enUS"].rstrip() + "\n\n---\n\n" + per_locale["ruRU"]
    return {"RELEASE_NOTES.md": combined.encode("utf-8"),
            **{f"RELEASE_NOTES.{locale}.md": per_locale[locale].encode("utf-8") for locale in LOCALES}}


def write_outputs(output_dir: Path, payload: dict[str, bytes]) -> None:
    output_dir.mkdir(parents=True, exist_ok=True)
    for name, content in payload.items():
        path = output_dir / name
        if path.is_symlink():
            raise ValueError(f"Refusing to overwrite a symlink: {path}")
        path.write_bytes(content)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--version", help="Core version; defaults to the addon TOC version")
    parser.add_argument("--tag", help="Validate the intended vX.Y.Z[-beta.N] tag")
    action = parser.add_mutually_exclusive_group()
    action.add_argument("--write-lua", action="store_true", help="Regenerate Gankmark/ReleaseNotes.lua")
    action.add_argument("--check", action="store_true", help="Reject stale generated in-game notes")
    parser.add_argument("--output-dir", type=Path, help="Write EN, RU and combined publication notes here")
    args = parser.parse_args()
    try:
        version = args.version
        if version is None:
            toc = (ROOT / "Gankmark/Gankmark.toc").read_text(encoding="utf-8-sig")
            matches = re.findall(r"^## Version:\s*(\S+)\s*$", toc, re.MULTILINE)
            if len(matches) != 1:
                raise ValueError("Expected one TOC version")
            version = matches[0]
        notes = sections((ROOT / "Gankmark/CHANGELOG.md").read_text(encoding="utf-8"), version)
        validate_tag(args.tag, version, notes)
        path = ROOT / "Gankmark/ReleaseNotes.lua"
        if args.write_lua:
            if path.is_symlink():
                raise ValueError("Refusing to overwrite a ReleaseNotes.lua symlink")
            path.write_text(lua_notes(version, notes), encoding="utf-8")
        else:
            check_generated(path, version, notes)
        if args.output_dir:
            write_outputs(args.output_dir, output_notes(version, notes))
        print(f"Release notes ready: {version}, enUS + ruRU")
        return 0
    except (OSError, UnicodeError, ValueError) as error:
        print(f"Release notes failed: {error}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
