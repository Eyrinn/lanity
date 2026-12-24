#!/usr/bin/env python3
# This Source Code Form is subject to the terms of the Mozilla Public
# License, v. 2.0. If a copy of the MPL was not distributed with this
# file, You can obtain one at https://mozilla.org/MPL/2.0/.

"""Generates Tokens.swift from the design tokens.

The tokens are W3C Design Tokens (DTCG) JSON files in Packages/DesignSystem/tokens/:

- primitives.json: spacing, radii and the colour primitives;
- theme.light.json and theme.dark.json: the theme colours, each one a primitive alias
  ("{color.stone.100}") or a hex colour, with the same tokens in both files;
- typography.json: the text styles.

The script writes Packages/DesignSystem/Sources/DesignSystem/Tokens.swift. With --check it
writes nothing and exits 1 when the committed file differs from what it would write.

Python 3.9 or later, standard library only.
"""

import argparse
import difflib
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TOKENS_DIR = os.path.join(ROOT, "Packages", "DesignSystem", "tokens")
OUTPUT = os.path.join(ROOT, "Packages", "DesignSystem", "Sources", "DesignSystem", "Tokens.swift")

NOTICE = """\
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.
"""

# The size of each Dynamic Type text style at the default (Large) text size, in points.
TEXT_STYLE_SIZES = {
    "largeTitle": 34,
    "title": 28,
    "title2": 22,
    "title3": 20,
    "body": 17,
    "headline": 17,
    "callout": 16,
    "subheadline": 15,
    "footnote": 13,
    "caption": 12,
    "caption2": 11,
}

# The Dynamic Type text style that a style named after it maps to.
TEXT_STYLE_NAMES = {
    "LargeTitle": "largeTitle",
    "Title1": "title",
    "Title2": "title2",
    "Title3": "title3",
    "Headline": "headline",
    "Body": "body",
    "Callout": "callout",
    "Subheadline": "subheadline",
    "Footnote": "footnote",
    "Caption1": "caption",
    "Caption2": "caption2",
}

# The Dynamic Type text style a style of a given size maps to when its name is not a text
# style's name. At 17 points that is body: headline is body in semibold.
TEXT_STYLE_BY_SIZE = {
    34: "largeTitle",
    28: "title",
    22: "title2",
    20: "title3",
    17: "body",
    16: "callout",
    15: "subheadline",
    13: "footnote",
    12: "caption",
    11: "caption2",
}

FONT_WEIGHTS = {
    100: "ultraLight",
    200: "thin",
    300: "light",
    400: "regular",
    500: "medium",
    600: "semibold",
    700: "bold",
    800: "heavy",
    900: "black",
}

ALIAS = re.compile(r"^\{([^{}]+)\}$")
HEX = re.compile(r"^#([0-9A-Fa-f]{6}|[0-9A-Fa-f]{8})$")


class TokenError(Exception):
    """The token files cannot be turned into Swift."""


def load(tokens_dir, name):
    path = os.path.join(tokens_dir, name)
    try:
        with open(path, encoding="utf-8") as handle:
            return json.load(handle)
    except FileNotFoundError:
        raise TokenError("missing token file: %s" % path)
    except json.JSONDecodeError as error:
        raise TokenError("%s is not valid JSON: %s" % (path, error))


def walk(group, path=()):
    """Yields (path, token) for every token in a DTCG group, in the order of the file."""
    for key, value in group.items():
        if key.startswith("$"):
            continue
        if not isinstance(value, dict):
            raise TokenError("%s is neither a token nor a group" % "/".join(path + (key,)))
        if "$value" in value:
            yield path + (key,), value
        else:
            yield from walk(value, path + (key,))


def lookup(group, dotted):
    node = group
    for part in dotted.split("."):
        if not isinstance(node, dict) or part not in node:
            raise TokenError("the alias {%s} names no token" % dotted)
        node = node[part]
    if not isinstance(node, dict) or "$value" not in node:
        raise TokenError("the alias {%s} names a group, not a token" % dotted)
    return node


def colour(value, primitives, where, seen=()):
    """Returns a colour value as 0xRRGGBBAA, following aliases into the primitives."""
    if not isinstance(value, str):
        raise TokenError("%s: a colour must be a hex string or an alias" % where)
    match = ALIAS.match(value)
    if match:
        dotted = match.group(1)
        if dotted in seen:
            raise TokenError("%s: the alias {%s} refers to itself" % (where, dotted))
        target = lookup(primitives, dotted)
        if target.get("$type", "color") != "color":
            raise TokenError("%s: the alias {%s} is not a colour" % (where, dotted))
        return colour(target["$value"], primitives, where, seen + (dotted,))
    if not HEX.match(value):
        raise TokenError("%s: %r is not #RRGGBB or #RRGGBBAA" % (where, value))
    digits = value[1:].upper()
    if len(digits) == 6:
        digits += "FF"
    return int(digits, 16)


def dimension(value, where):
    if not isinstance(value, dict) or value.get("unit") != "px":
        raise TokenError("%s: a dimension must be {\"value\": n, \"unit\": \"px\"}" % where)
    number = value.get("value")
    if not isinstance(number, (int, float)) or isinstance(number, bool):
        raise TokenError("%s: a dimension's value must be a number" % where)
    return number


def number(value):
    """A number in Swift source: an integer without a decimal point, otherwise as Python prints it."""
    if float(value) == int(value):
        return str(int(value))
    return repr(float(value))


def words(segment):
    return [word for word in re.split(r"[^0-9A-Za-z]+", segment) if word]


def identifier(path):
    """The Swift name of a token: its path in lower camel case (text/on-accent -> textOnAccent)."""
    parts = [word for segment in path for word in words(segment)]
    if not parts:
        raise TokenError("the token %s has no name" % "/".join(path))
    first = parts[0]
    lead = re.match(r"^[A-Z]+", first)
    if lead and lead.end() < len(first) and len(lead.group(0)) > 1:
        # "URLScheme" -> "urlScheme"
        first = lead.group(0)[:-1].lower() + first[lead.end() - 1:]
    else:
        first = first[0].lower() + first[1:]
    name = first + "".join(word[0].upper() + word[1:] for word in parts[1:])
    if name[0].isdigit():
        raise TokenError("the token %s gives a Swift name that starts with a digit" % "/".join(path))
    return name


def swift_string(text):
    return '"' + text.replace("\\", "\\\\").replace('"', '\\"') + '"'


def hex_literal(rgba):
    return "0x%08X" % rgba


def hex_text(rgba):
    return "#%06X" % (rgba >> 8) if rgba & 0xFF == 0xFF else "#%08X" % rgba


def theme_colours(tokens_dir, primitives):
    light = load(tokens_dir, "theme.light.json")
    dark = load(tokens_dir, "theme.dark.json")
    light_tokens = list(walk(light))
    dark_tokens = dict(walk(dark))
    light_paths = [path for path, _ in light_tokens]
    missing = [p for p in light_paths if p not in dark_tokens]
    extra = [p for p in dark_tokens if p not in set(light_paths)]
    if missing or extra:
        problems = ["%s has no dark value" % "/".join(p) for p in missing]
        problems += ["%s has no light value" % "/".join(p) for p in extra]
        raise TokenError("the light and dark themes differ: " + "; ".join(problems))
    result = []
    for path, token in light_tokens:
        name = "/".join(path)
        for side, entry in (("light", token), ("dark", dark_tokens[path])):
            if entry.get("$type") != "color":
                raise TokenError("%s (%s): a theme token must have $type color" % (name, side))
        result.append((
            path,
            colour(token["$value"], primitives, name + " (light)"),
            colour(dark_tokens[path]["$value"], primitives, name + " (dark)"),
        ))
    return result


def dimensions(primitives):
    result = []
    for path, token in walk(primitives):
        if token.get("$type") == "dimension":
            result.append((path, dimension(token["$value"], "/".join(path))))
        elif token.get("$type") != "color":
            raise TokenError("%s: a primitive must be a color or a dimension" % "/".join(path))
    return result


def text_style(path, size):
    name = path[-1]
    base = name[: -len("Emphasized")] if name.endswith("Emphasized") else name
    where = "/".join(path)
    if base in TEXT_STYLE_NAMES:
        style = TEXT_STYLE_NAMES[base]
        if TEXT_STYLE_SIZES[style] != size:
            raise TokenError(
                "%s: is %s points, and the %s text style is %s points by default"
                % (where, number(size), style, TEXT_STYLE_SIZES[style])
            )
        return style
    if size not in TEXT_STYLE_BY_SIZE:
        raise TokenError("%s: no Dynamic Type text style is %s points by default" % (where, number(size)))
    return TEXT_STYLE_BY_SIZE[size]


def typography(tokens_dir):
    result = []
    for path, token in walk(load(tokens_dir, "typography.json")):
        where = "/".join(path)
        if token.get("$type") != "typography":
            raise TokenError("%s: a text style must have $type typography" % where)
        value = token["$value"]
        family = value.get("fontFamily", "")
        if family == "New York":
            design = "serif"
        elif family.startswith("SF Pro"):
            design = "default"
        else:
            raise TokenError("%s: the font %r is not a system font" % (where, family))
        weight = value.get("fontWeight")
        if weight not in FONT_WEIGHTS:
            raise TokenError("%s: the font weight %r is not one of %s" % (where, weight, sorted(FONT_WEIGHTS)))
        size = dimension(value.get("fontSize"), where + " fontSize")
        tracking = dimension(value.get("letterSpacing", {"value": 0, "unit": "px"}), where + " letterSpacing")
        line_height = value.get("lineHeight")
        if isinstance(line_height, bool) or not isinstance(line_height, (int, float)) or line_height <= 0:
            raise TokenError("%s: lineHeight must be a positive number, a ratio of the font size" % where)
        result.append((path, text_style(path, size), design, FONT_WEIGHTS[weight], tracking, line_height, size))
    return result


def check_unique(kind, paths):
    seen = {}
    for path in paths:
        name = identifier(path)
        if name in seen:
            raise TokenError(
                "%s %s and %s both give the Swift name %s"
                % (kind, "/".join(seen[name]), "/".join(path), name)
            )
        seen[name] = path


def generate(tokens_dir=TOKENS_DIR):
    """Returns the text of Tokens.swift for the token files in tokens_dir."""
    primitives = load(tokens_dir, "primitives.json")
    colours = theme_colours(tokens_dir, primitives)
    sizes = dimensions(primitives)
    styles = typography(tokens_dir)
    check_unique("the theme colours", [path for path, _, _ in colours])
    check_unique("the dimensions", [path for path, _ in sizes])
    check_unique("the text styles", [path for path, *_ in styles])

    out = [NOTICE]
    out.append("// Generated by scripts/tokens.py from Packages/DesignSystem/tokens/*.json.")
    out.append("// Do not edit this file: change the token files and run scripts/tokens.py.")
    out.append("")
    out.append("import SwiftUI")
    out.append("")
    out.append("/// The design tokens. Each name is the token's path in lower camel case:")
    out.append("/// `text/on-accent` is `Tokens.Theme.textOnAccent`.")
    out.append("public enum Tokens {")

    out.append("    /// The colours of the theme. Each one is drawn with its light value in the light")
    out.append("    /// appearance and with its dark value in the dark appearance.")
    out.append("    public enum Theme {")
    for path, light, dark in colours:
        name = identifier(path)
        out.append("        /// `%s`: light `%s`, dark `%s`." % ("/".join(path), hex_text(light), hex_text(dark)))
        out.append("        public static let %s: Color = Values.%s.color" % (name, name))
    out.append("")
    out.append("        /// The light and the dark value of each theme colour.")
    out.append("        public enum Values {")
    for path, light, dark in colours:
        out.append(
            "            public static let %s = ThemeColor(light: %s, dark: %s)"
            % (identifier(path), hex_literal(light), hex_literal(dark))
        )
    out.append("        }")
    out.append("")
    out.append("        /// Every theme colour with its token path, in the order of the token file.")
    out.append("        public static let all: [NamedToken<ThemeColor>] = [")
    for path, _, _ in colours:
        out.append("            NamedToken(name: %s, value: Values.%s)," % (swift_string("/".join(path)), identifier(path)))
    out.append("        ]")
    out.append("    }")
    out.append("")

    out.append("    /// Spacing and corner radii, in points.")
    out.append("    public enum Dimension {")
    for path, value in sizes:
        out.append("        /// `%s`" % "/".join(path))
        out.append("        public static let %s: CGFloat = %s" % (identifier(path), number(value)))
    out.append("")
    out.append("        /// Every dimension with its token path, in the order of the token file.")
    out.append("        public static let all: [NamedToken<CGFloat>] = [")
    for path, _ in sizes:
        out.append("            NamedToken(name: %s, value: %s)," % (swift_string("/".join(path)), identifier(path)))
    out.append("        ]")
    out.append("    }")
    out.append("")

    out.append("    /// The text styles. Each one takes its size from a Dynamic Type text style.")
    out.append("    public enum Typography {")
    for path, style, design, weight, tracking, line_height, size in styles:
        out.append(
            "        /// `%s`: %s pt at the default text size, with lines %s pt apart."
            % ("/".join(path), number(size), number(round(size * line_height, 2)))
        )
        out.append(
            "        public static let %s = TypographyToken(textStyle: .%s, design: .%s, weight: .%s, tracking: %s, lineHeight: %s)"
            % (identifier(path), style, design, weight, number(tracking), number(line_height))
        )
    out.append("")
    out.append("        /// Every text style with its token path, in the order of the token file.")
    out.append("        public static let all: [NamedToken<TypographyToken>] = [")
    for path, *_ in styles:
        out.append("            NamedToken(name: %s, value: %s)," % (swift_string("/".join(path)), identifier(path)))
    out.append("        ]")
    out.append("    }")
    out.append("}")
    return "\n".join(out) + "\n"


def main(argv=None):
    parser = argparse.ArgumentParser(description="Generate Tokens.swift from the design tokens.")
    parser.add_argument("--check", action="store_true",
                        help="write nothing; exit 1 when the committed file is out of date")
    parser.add_argument("--tokens-dir", default=TOKENS_DIR, help=argparse.SUPPRESS)
    parser.add_argument("--output", default=OUTPUT, help=argparse.SUPPRESS)
    args = parser.parse_args(argv)

    try:
        text = generate(args.tokens_dir)
    except TokenError as error:
        print("error: %s" % error, file=sys.stderr)
        return 2

    shown = os.path.relpath(args.output, ROOT)
    if args.check:
        try:
            # newline="" keeps the line endings as the file holds them, so a file that
            # differs only in its line endings is out of date too.
            with open(args.output, encoding="utf-8", newline="") as handle:
                current = handle.read()
        except FileNotFoundError:
            print("error: %s does not exist. Run scripts/tokens.py." % shown, file=sys.stderr)
            return 1
        if current != text and current.replace("\r\n", "\n") == text:
            print("error: %s differs from the generated file only in its line endings, which must be"
                  " LF. Run scripts/tokens.py and commit the result." % shown, file=sys.stderr)
            return 1
        if current != text:
            diff = difflib.unified_diff(
                current.splitlines(keepends=True), text.splitlines(keepends=True),
                fromfile=shown + " (committed)", tofile=shown + " (generated)", n=1,
            )
            sys.stderr.writelines(list(diff)[:40])
            print("error: %s is out of date. Run scripts/tokens.py and commit the result." % shown,
                  file=sys.stderr)
            return 1
        print("%s is up to date." % shown)
        return 0

    with open(args.output, "w", encoding="utf-8", newline="\n") as handle:
        handle.write(text)
    print("wrote %s" % shown)
    return 0


if __name__ == "__main__":
    sys.exit(main())
