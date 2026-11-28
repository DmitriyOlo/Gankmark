#!/usr/bin/env python3
"""Regression tests for one-source release notes; Python standard library only."""

from pathlib import Path
import tempfile
import unittest

import release_notes as notes


SOURCE = """# Changelog

## 0.16.0 — Gankmark — Beta — enUS

- **Language:** choose English or Russian.
- Open `What's new` when convenient.
- Keep your records.

Beta needs in-game verification.

## 0.16.0 — Gankmark — бета — ruRU

- **Язык:** русский или английский.
- Открой «Что нового» в удобный момент.
- Сохрани свои записи.

Нужна проверка в игре.

## 0.16.01 — not the selected version

- Exclude this misleading prefix.

## 0.15.0 — Old release — Beta

- Do not include old release text.
"""


class ReleaseNotesTests(unittest.TestCase):
    def setUp(self):
        self.sections = notes.sections(SOURCE, "0.16.0")

    def test_exact_version_and_locales(self):
        self.assertEqual(set(self.sections), {"enUS", "ruRU"})
        self.assertNotIn("Old release", self.sections["enUS"].markdown)
        self.assertNotIn("misleading prefix", self.sections["ruRU"].markdown)

    def test_unknown_or_invalid_version_rejected(self):
        for version in ("0.16", "00.16.0", "0.16.0-beta.1", "9.9.9"):
            with self.subTest(version=version), self.assertRaises(ValueError):
                notes.sections(SOURCE, version)

    def test_missing_locale_rejected(self):
        with self.assertRaisesRegex(ValueError, "Missing ruRU"):
            notes.sections(SOURCE.split("## 0.16.0 — Gankmark — бета")[0], "0.16.0")

    def test_duplicate_locale_rejected(self):
        with self.assertRaisesRegex(ValueError, "Duplicate enUS"):
            notes.sections(SOURCE + "\n## 0.16.0 — extra — enUS\n- Invalid duplicate\n", "0.16.0")

    def test_ambiguous_locale_rejected(self):
        with self.assertRaisesRegex(ValueError, "Ambiguous"):
            notes.sections(SOURCE.replace("Beta — enUS", "Beta — enUS — ruRU"), "0.16.0")

    def test_legacy_bilingual_headings(self):
        legacy = SOURCE.replace(" — enUS", "").replace(" — ruRU", "")
        self.assertEqual(notes.sections(legacy, "0.16.0"),
                         {key: notes.Section(value.header.rsplit(" — ", 1)[0], value.body, value.beta)
                          for key, value in self.sections.items()})

    def test_channels_match(self):
        with self.assertRaisesRegex(ValueError, "disagree"):
            notes.sections(SOURCE.replace("— бета —", "— выпуск —"), "0.16.0")

    def test_tag_validation(self):
        notes.validate_tag("v0.16.0-beta.2", "0.16.0", self.sections)
        notes.validate_tag(None, "0.16.0", self.sections)
        for tag in ("v0.16.0", "v0.16.1-beta.1", "v0.16.0-beta.0", "../0.16.0"):
            with self.subTest(tag=tag), self.assertRaises(ValueError):
                notes.validate_tag(tag, "0.16.0", self.sections)
        stable = notes.sections(SOURCE.replace(" — Beta", "").replace(" — бета", ""), "0.16.0")
        notes.validate_tag("v0.16.0", "0.16.0", stable)
        with self.assertRaisesRegex(ValueError, "Beta tag"):
            notes.validate_tag("v0.16.0-beta.1", "0.16.0", stable)

    def test_highlights_only_and_markdown_removed(self):
        items = notes.highlights(self.sections["enUS"])
        self.assertEqual(len(items), 3)
        self.assertEqual(items[0], "Language: choose English or Russian.")
        self.assertEqual(items[1], "Open What's new when convenient.")
        self.assertNotIn("verification", " ".join(items))

    def test_continuations_and_links(self):
        section = notes.Section("", "- Read [the guide](https://example.invalid).\n  Keep this continuation.\n\nExtra paragraph.", True)
        self.assertEqual(notes.highlights(section), ["Read the guide. Keep this continuation."])

    def test_empty_oversized_or_markup_highlights_rejected(self):
        for body in ("No bullet highlights", "\n".join("- item" for _ in range(8)), "- |cffdeadbeWoW markup"):
            with self.subTest(body=body), self.assertRaises(ValueError):
                notes.highlights(notes.Section("", body, True))

    def test_lua_keeps_utf8_and_escapes_quotes(self):
        generated = notes.lua_notes("0.16.0", self.sections)
        self.assertIn('version = "0.16.0"', generated)
        self.assertIn("русский", generated)
        self.assertNotIn("\\u", generated)
        self.assertEqual(notes.lua_string('a "quote" \\ path\nnext'), '"a \\"quote\\" \\\\ path\\nnext"')

    def test_locale_outputs_are_not_mixed(self):
        output = notes.output_notes("0.16.0", self.sections)
        self.assertEqual(set(output), {"RELEASE_NOTES.md", "RELEASE_NOTES.enUS.md", "RELEASE_NOTES.ruRU.md"})
        en = output["RELEASE_NOTES.enUS.md"].decode()
        ru = output["RELEASE_NOTES.ruRU.md"].decode()
        combined = output["RELEASE_NOTES.md"].decode()
        self.assertIn("choose English", en)
        self.assertNotIn("Открой", en)
        self.assertIn("Открой", ru)
        self.assertNotIn("choose English", ru)
        self.assertLess(combined.index("choose English"), combined.index("Открой"))

    def test_generated_source_drift_is_rejected(self):
        with tempfile.TemporaryDirectory() as temporary:
            path = Path(temporary) / "ReleaseNotes.lua"
            with self.assertRaises(ValueError):
                notes.check_generated(path, "0.16.0", self.sections)
            path.write_text(notes.lua_notes("0.16.0", self.sections))
            notes.check_generated(path, "0.16.0", self.sections)
            path.write_text(path.read_text() + "-- drift\n")
            with self.assertRaisesRegex(ValueError, "stale"):
                notes.check_generated(path, "0.16.0", self.sections)

    def test_outputs_repeat_exactly_and_refuse_symlinks(self):
        with tempfile.TemporaryDirectory() as temporary:
            target = Path(temporary)
            payload = notes.output_notes("0.16.0", self.sections)
            notes.write_outputs(target, payload)
            self.assertEqual({path.name: path.read_bytes() for path in target.iterdir()}, payload)
            notes.write_outputs(target, payload)
            path = target / "RELEASE_NOTES.md"
            path.unlink()
            path.symlink_to(target / "RELEASE_NOTES.enUS.md")
            with self.assertRaisesRegex(ValueError, "symlink"):
                notes.write_outputs(target, payload)


if __name__ == "__main__":
    unittest.main(verbosity=2)
