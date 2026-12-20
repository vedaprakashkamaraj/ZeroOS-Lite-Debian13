#!/usr/bin/env python3
"""Render all desktop components from a small, validated TOML palette."""
import argparse
import json
import os
from pathlib import Path
import re
import tempfile
import tomllib

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--config", type=Path, required=True)
parser.add_argument("theme")
args = parser.parse_args()
if not re.fullmatch(r"[a-zA-Z0-9_-]+", args.theme):
    parser.error("Invalid theme name")
path = args.config / "themes" / (args.theme + ".toml")
with path.open("rb") as f:
    palette = tomllib.load(f)
keys = ("background", "surface", "foreground", "muted", "accent", "border", "danger")
for key in keys:
    if not isinstance(palette.get(key), str) or not re.fullmatch(r"#[0-9a-fA-F]{6}", palette[key]):
        parser.error("Expected #RRGGBB for " + key)
bg, sf, fg, muted, ac, border, danger = (palette[k] for k in keys)

out = args.config / "theme"
out.mkdir(parents=True, exist_ok=True)

def write(name, content):
    with tempfile.NamedTemporaryFile("w", dir=out, delete=False) as f:
        f.write(content)
        tmp = f.name
    os.replace(tmp, out / name)

write("hypr.lua", f'return {{ accent = "{ac}", border = "{border}" }}\n')
write("sway.conf", f"""client.focused {ac} {sf} {fg} {ac} {ac}
client.focused_inactive {border} {bg} {muted} {border} {border}
client.unfocused {border} {bg} {muted} {border} {border}
client.urgent {danger} {danger} {bg} {danger} {danger}
""")
write("waybar.css", f"""* {{
  font-family: "DejaVu Sans", "FontAwesome", sans-serif;
  font-size: 12px;
  min-height: 0;
  border: none;
  border-radius: 0;
}}
window#waybar {{
  background: {bg};
  color: {fg};
  border-bottom: 1px solid {border};
}}
#workspaces {{ margin: 3px 4px; }}
#workspaces button {{
  color: {muted}; padding: 0 7px;
  margin: 2px 1px;
  background: transparent;
  border-radius: 4px;
}}
#workspaces button:hover {{ background: {sf}; color: {fg}; box-shadow: none; }}
#workspaces button.active, #workspaces button.focused {{
  background: {ac}; color: {bg}; font-weight: bold;
}}
#workspaces button.urgent {{ color: {danger}; }}
#workspaces button:not(.empty):not(.persistent) {{ color: {fg}; }}
#workspaces button.active, #workspaces button.focused {{ color: {bg}; }}
#workspaces button.empty {{ color: {muted}; }}
#custom-menu {{ color: {ac}; font-weight: bold; padding: 0 8px; }}
#clock {{ color: {fg}; font-weight: bold; padding: 0 8px; }}
#window {{ color: {muted}; padding: 0 6px; }}
#network, #pulseaudio, #cpu, #memory, #battery, #tray,
#custom-bluetooth, #custom-notifications, #custom-power {{
  padding: 0 5px;
}}
#battery.warning, #battery.critical, #network.disconnected {{ color: {danger}; }}
#custom-power {{ color: {ac}; padding-right: 10px; }}
tooltip {{ background: {sf}; color: {fg}; }}
""")
rr = lambda color: color[1:] + "ff"
write("fuzzel.ini", f"""[main]
font=DejaVu Sans Mono:size=10
terminal=foot
prompt=Search >
width=36
lines=10
horizontal-pad=16
vertical-pad=10
inner-pad=5
[colors]
background={rr(bg)}
text={rr(fg)}
match={rr(ac)}
selection={rr(sf)}
selection-text={rr(fg)}
selection-match={rr(ac)}
border={rr(ac)}
[border]
width=2
radius=6
""")
write("foot.ini", f"""[main]
font=DejaVu Sans Mono:size=10
pad=10x10
[colors]
background={bg[1:]}
foreground={fg[1:]}
regular0={bg[1:]}
regular1={danger[1:]}
regular2=a3be8c
regular3=ebcb8b
regular4={ac[1:]}
regular5=b48ead
regular6=8fbcbb
regular7={fg[1:]}
""")
write("mako.conf", f"""font=DejaVu Sans 10
background-color={sf}
text-color={fg}
border-color={ac}
border-size=1
border-radius=5
width=300
padding=12
default-timeout=4500
max-visible=3
[mode=do-not-disturb]
invisible=1
[urgency=critical]
border-color={danger}
default-timeout=0
""")
write("swaylock.conf", f"""color={bg[1:]}
inside-color={sf[1:]}
ring-color={ac[1:]}
key-hl-color={ac[1:]}
text-color={fg[1:]}
ignore-empty-password
show-failed-attempts
""")
write("background", bg + "\n")
write("name", args.theme + "\n")
print(f"Theme: {args.theme}")
