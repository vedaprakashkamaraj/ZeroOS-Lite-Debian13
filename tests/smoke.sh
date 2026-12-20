#!/usr/bin/env bash
set -Eeuo pipefail
cd -- "$(dirname "$0")/.."
root="$PWD"
for s in install.sh bin/zeroos system/zeroos-session; do bash -n "$s"; done
python3 - <<'PY'
import json, pathlib
for p in pathlib.Path('config/waybar').glob('*.json'):
    data=json.loads(p.read_text())
    assert len(data["modules-left"])==3
    assert data["modules-center"] == ["clock"]
    for module in (data["modules-left"]+data["modules-center"]+data["modules-right"]):
        assert module in data, (p,module)
    assert len(data["modules-right"])==9
print("Waybar JSON validated")
PY
t="$(mktemp -d)"
trap 'rm -rf -- "$t"' EXIT
export HOME="$t/home" XDG_CONFIG_HOME="$t/config" XDG_DATA_HOME="$t/data" XDG_STATE_HOME="$t/state"
unset ZEROOS_BACKEND ZEROOS_CONFIG_DIR WAYLAND_DISPLAY DISPLAY
mkdir -p "$HOME"
bash install.sh --dry-run --backend both --connectivity --zram
[[ ! -e $XDG_CONFIG_HOME/zeroos && ! -e $XDG_DATA_HOME/zeroos ]]
bash install.sh --config-only --backend both
cli="$HOME/.local/bin/zeroos"
[[ -x $cli && -f $XDG_CONFIG_HOME/zeroos/theme/waybar.css ]]
[[ $(cat "$XDG_CONFIG_HOME/zeroos/theme/name") == nord ]]
"$cli" theme graphite
[[ $(cat "$XDG_CONFIG_HOME/zeroos/theme/name") == graphite ]]
"$cli" theme tokyo
[[ $(cat "$XDG_CONFIG_HOME/zeroos/theme/name") == tokyo ]]
if "$cli" theme '../bad' >/dev/null 2>&1; then echo "Unsafe theme path accepted"; exit 1; fi
cat > "$t/colors.toml" <<'PALETTE'
background = "#112233"
foreground = "#DDEEFF"
accent = "#88C0D0"
selection = "#223344"
red = "#FF0000"
PALETTE
"$cli" import-theme "$t/colors.toml" imported
"$cli" theme imported
grep -q '#112233' "$XDG_CONFIG_HOME/zeroos/theme/waybar.css"
if "$cli" import-theme "$t/colors.toml" imported >/dev/null 2>&1; then echo "Theme overwrite allowed"; exit 1; fi
test -f "$XDG_CONFIG_HOME/zeroos/theme/sway.conf"
printf 'user config\n' > "$XDG_CONFIG_HOME/zeroos/custom-test"
if bash install.sh --config-only >/dev/null 2>&1; then echo "Unconfirmed replacement allowed"; exit 1; fi
"$cli" backup
bash install.sh --config-only --replace --backend sway
grep -rl 'user config' "$XDG_STATE_HOME/zeroos" >/dev/null
[[ $(cat "$XDG_CONFIG_HOME/zeroos/backend") == sway ]]
"$cli" doctor
out="$("$cli" remove)"
echo "$out"
backup="$(sed -n 's/^Removed user installation. Recoverable backup: //p' <<< "$out")"
[[ ! -e "$XDG_CONFIG_HOME/zeroos" && ! -e "$XDG_DATA_HOME/zeroos" && ! -e "$cli" ]]
bash "$backup/data/bin/zeroos" restore "$backup"
[[ -x $cli && -f "$XDG_CONFIG_HOME/zeroos/theme/foot.ini" ]]
if bash install.sh --backend invalid --dry-run >/dev/null 2>&1; then echo 'Invalid backend accepted'; exit 1; fi
echo "PASS: Bash syntax, JSON, dry-run isolation, config-only install, palette rendering, import, conflict protection, backup, replace, remove, restore, doctor, invalid argument."
