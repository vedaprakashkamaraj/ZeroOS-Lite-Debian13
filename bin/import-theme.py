#!/usr/bin/env python3
"""Convert Omarchy colors.toml semantic color roles into ZeroOS palette."""
import argparse
import pathlib
import re
import tomllib
import json

p = argparse.ArgumentParser(description=__doc__)
p.add_argument("--config", type=pathlib.Path, required=True)
p.add_argument("source", type=pathlib.Path)
p.add_argument("name")
args = p.parse_args()
if not re.fullmatch(r"[A-Za-z0-9_-]+", args.name):
    p.error("Use a simple theme name (letters, numbers, - or _).")
with args.source.open("rb") as f:
    src = tomllib.load(f)
def color(*names, default=None):
    for n in names:
        value = src.get(n)
        if isinstance(value, str) and re.fullmatch(r"#[0-9A-Fa-f]{6}", value):
            return value
    if default:
        return default
    p.error("Required color missing or invalid: " + "/".join(names))
result = {
    "name": args.name,
    "background": color("background"),
    "foreground": color("foreground"),
    "accent": color("accent", "blue", "color4"),
    "surface": color("lighter_background", "selection", "color0", default="#303946"),
    "border": color("muted", "selection", "color8", default="#465465"),
    "muted": color("dark_foreground", "muted", "color8", default="#9DAEBF"),
    "danger": color("red", "color1", default="#BF616A")
}
target = args.config / "themes" / (args.name + ".toml")
try:
    with target.open("x", encoding="utf-8") as f:
        for k, v in result.items():
            f.write(k + " = " + json.dumps(v) + "\n")
except FileExistsError:
    p.error("Theme already exists; choose another name.")
print("Imported:", target)
