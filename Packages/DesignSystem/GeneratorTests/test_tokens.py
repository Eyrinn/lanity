# This Source Code Form is subject to the terms of the Mozilla Public
# License, v. 2.0. If a copy of the MPL was not distributed with this
# file, You can obtain one at https://mozilla.org/MPL/2.0/.

"""Tests of scripts/tokens.py. Run from the repository root:

    python3 -m unittest discover -s Packages/DesignSystem/GeneratorTests
"""

import contextlib
import io
import json
import os
import shutil
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
# Importing the script must leave no __pycache__ directory in the repository.
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.join(ROOT, "scripts"))

import tokens  # noqa: E402


def run(*argv):
    """Runs the script's main with argv and returns its exit code; its output is discarded."""
    with contextlib.redirect_stdout(io.StringIO()), contextlib.redirect_stderr(io.StringIO()):
        return tokens.main(list(argv))


class GeneratorTests(unittest.TestCase):
    def setUp(self):
        self.work = tempfile.mkdtemp()
        self.tokens_dir = os.path.join(self.work, "tokens")
        shutil.copytree(tokens.TOKENS_DIR, self.tokens_dir)
        self.output = os.path.join(self.work, "Tokens.swift")

    def tearDown(self):
        shutil.rmtree(self.work)

    def rewrite(self, name, change):
        path = os.path.join(self.tokens_dir, name)
        with open(path, encoding="utf-8") as handle:
            data = json.load(handle)
        change(data)
        with open(path, "w", encoding="utf-8") as handle:
            json.dump(data, handle)

    def test_the_same_tokens_give_the_same_file(self):
        self.assertEqual(tokens.generate(self.tokens_dir), tokens.generate(self.tokens_dir))

    def test_the_committed_file_is_current(self):
        self.assertEqual(run("--check"), 0)

    def test_check_passes_after_a_generate(self):
        args = ("--tokens-dir", self.tokens_dir, "--output", self.output)
        self.assertEqual(run(*args), 0)
        self.assertEqual(run("--check", *args), 0)

    def test_check_fails_after_a_hand_edit(self):
        args = ("--tokens-dir", self.tokens_dir, "--output", self.output)
        run(*args)
        with open(self.output, "a", encoding="utf-8") as handle:
            handle.write("// edited by hand\n")
        self.assertEqual(run("--check", *args), 1)

    def test_check_fails_when_only_the_line_endings_differ(self):
        args = ("--tokens-dir", self.tokens_dir, "--output", self.output)
        run(*args)
        with open(self.output, "rb") as handle:
            data = handle.read()
        with open(self.output, "wb") as handle:
            handle.write(data.replace(b"\n", b"\r\n"))
        self.assertEqual(run("--check", *args), 1)

    def test_check_fails_when_the_file_is_missing(self):
        self.assertEqual(run("--check", "--tokens-dir", self.tokens_dir, "--output", self.output), 1)

    def test_check_fails_after_a_token_changes(self):
        args = ("--tokens-dir", self.tokens_dir, "--output", self.output)
        run(*args)
        self.rewrite("theme.dark.json", lambda d: d["text"]["primary"].update({"$value": "#000000"}))
        self.assertEqual(run("--check", *args), 1)

    def test_an_alias_takes_the_value_of_its_primitive(self):
        text = tokens.generate(self.tokens_dir)
        self.assertIn("public static let textPrimary = ThemeColor(light: 0x1B201DFF, dark: 0xFBFBFFFF)", text)

    def test_names_are_the_token_path_in_lower_camel_case(self):
        self.assertEqual(tokens.identifier(("text", "on-accent")), "textOnAccent")
        self.assertEqual(tokens.identifier(("space", "16")), "space16")
        self.assertEqual(tokens.identifier(("Display", "Hero")), "displayHero")
        self.assertEqual(tokens.identifier(("iOS", "SubheadlineEmphasized")), "iOSSubheadlineEmphasized")

    def test_text_styles_map_to_dynamic_type(self):
        text = tokens.generate(self.tokens_dir)
        self.assertIn("displayHero = TypographyToken(textStyle: .largeTitle, design: .serif, weight: .semibold", text)
        self.assertIn("iOSButton = TypographyToken(textStyle: .body, design: .default, weight: .semibold", text)
        self.assertIn("iOSCaption1 = TypographyToken(textStyle: .caption, design: .default, weight: .regular", text)

    def test_text_styles_carry_the_line_height_of_the_design(self):
        text = tokens.generate(self.tokens_dir)
        self.assertIn("displayTitle = TypographyToken(textStyle: .title, design: .serif, weight: .semibold, tracking: 0, lineHeight: 1.2143)", text)
        self.assertIn("`Display/Title`: 28 pt at the default text size, with lines 34 pt apart.", text)

    def test_a_text_style_with_no_line_height_is_refused(self):
        self.rewrite("typography.json", lambda d: d["Display"]["Title"]["$value"].pop("lineHeight"))
        with self.assertRaisesRegex(tokens.TokenError, "Display/Title: lineHeight must be a positive number"):
            tokens.generate(self.tokens_dir)

    def test_a_token_missing_from_the_dark_theme_is_refused(self):
        self.rewrite("theme.dark.json", lambda d: d["text"].pop("primary"))
        with self.assertRaisesRegex(tokens.TokenError, "text/primary has no dark value"):
            tokens.generate(self.tokens_dir)

    def test_an_alias_to_no_token_is_refused(self):
        self.rewrite("theme.light.json", lambda d: d["text"]["primary"].update({"$value": "{color.none.1}"}))
        with self.assertRaisesRegex(tokens.TokenError, r"\{color.none.1\} names no token"):
            tokens.generate(self.tokens_dir)

    def test_a_text_style_with_no_dynamic_type_size_is_refused(self):
        self.rewrite("typography.json", lambda d: d["Display"]["Hero"]["$value"]["fontSize"].update({"value": 35}))
        with self.assertRaisesRegex(tokens.TokenError, "no Dynamic Type text style is 35 points"):
            tokens.generate(self.tokens_dir)

    def test_a_named_text_style_of_the_wrong_size_is_refused(self):
        self.rewrite("typography.json", lambda d: d["iOS"]["Body"]["$value"]["fontSize"].update({"value": 16}))
        with self.assertRaisesRegex(tokens.TokenError, "the body text style is 17 points"):
            tokens.generate(self.tokens_dir)


if __name__ == "__main__":
    unittest.main()
