#!/usr/bin/env python3
"""Fails when a UI string lacks a translation, or when the source and the String Catalog disagree (docs/PLAN.md 4.9)."""
import json
import pathlib
import re
import sys

LANGUAGES = {"ko", "en", "zh-Hans", "zh-Hant", "ja"}
ROOT = pathlib.Path(__file__).resolve().parent.parent
problems = []


def placeholders(text):
    return sorted(re.findall(r"%(?:\d+\$)?(?:@|l*[du])", text))


catalogs = {path.name: json.loads(path.read_text())["strings"] for path in (ROOT / "Resources").glob("*.xcstrings")}
for name, strings in catalogs.items():
    for key, entry in strings.items():
        units = {code: unit.get("stringUnit", {}) for code, unit in entry.get("localizations", {}).items()}
        done = {code for code, unit in units.items() if unit.get("state") == "translated" and unit.get("value", "").strip()}
        if LANGUAGES - done:
            problems.append(f"{name}: {key} is not translated into {', '.join(sorted(LANGUAGES - done))}")
        if len({tuple(placeholders(units[code]["value"])) for code in done}) > 1:
            problems.append(f"{name}: {key} has different placeholders in different languages")

# Keys look like "settings.general", and an interpolation in the source is "%@" in the catalog.
known = set(catalogs["Localizable.xcstrings"])
groups = "|".join(sorted({key.split(".")[0] for key in known}))
source = "\n".join(path.read_text() for path in (ROOT / "HanTa").rglob("*.swift"))
used = {re.sub(r"\\\([^)]*\)", "%@", key) for key in re.findall(rf'"((?:{groups})\.[A-Za-z.]+(?: \\\([^)]*\))*)"', source)}
problems += [f"{key} is used in the source but missing from Localizable.xcstrings" for key in sorted(used - known)]
problems += [f"{key} is in Localizable.xcstrings but not used" for key in sorted(known - used)]

for problem in problems:
    print(f"error: {problem}", file=sys.stderr)
if not problems:
    print(f"{sum(map(len, catalogs.values()))} strings in {len(LANGUAGES)} languages.")
sys.exit(bool(problems))
