#!/usr/bin/env bash
set -Eeuo pipefail
root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
backend=both; dry=0; config_only=0; replace=0; yes=0; zram=0; connectivity=0
usage() {
  cat <<'HELP'
ZeroOS Lite — Debian 13 desktop
Usage: bash install.sh [--backend both|hyprland|sway] [--dry-run]
       [--config-only] [--replace] [--yes] [--zram] [--connectivity]
Default: install Hyprland + Sway fallback, with a shared lightweight desktop.
--dry-run       Print package and file plan without changing the system.
--config-only   Install isolated user files only (no package/session setup).
--replace       Back up and replace an existing ZeroOS user installation.
--yes           Answer yes to apt package confirmation.
--zram          Opt into Debian zram-tools (uses its stock configuration).
--connectivity  Opt into NetworkManager and Bluetooth management tools.
                Skip this on a server with manually configured networking.
HELP
}
die(){ printf 'Error: %s\n' "$*" >&2; exit 1; }
while (($#)); do
  case "$1" in
    --backend) (($# >= 2)) || die "--backend requires a value"; backend="$2"; shift;;
    --dry-run) dry=1;; --config-only) config_only=1;; --replace) replace=1;;
    --yes) yes=1;; --zram) zram=1;; --connectivity) connectivity=1;;
    -h|--help) usage; exit 0;; *) die "Unknown option: $1";;
  esac; shift
done
case "$backend" in both|hyprland|sway) ;; *) die "Invalid backend: $backend";; esac
[[ $EUID != 0 ]] || die "Run as your desktop user, not root."
. /etc/os-release
[[ ${ID:-} == debian && ${VERSION_ID:-} == 13 ]] || die "This installer targets Debian 13 (trixie)."
config="${XDG_CONFIG_HOME:-$HOME/.config}/zeroos"
data="${XDG_DATA_HOME:-$HOME/.local/share}/zeroos"
state="${XDG_STATE_HOME:-$HOME/.local/state}/zeroos"
link="$HOME/.local/bin/zeroos"
declare -a pkgs=()
read_packages(){ local p; while IFS= read -r p; do [[ -z $p || $p == \#* ]] || pkgs+=("$p"); done < "$root/packages/$1.txt"; }
read_packages base
[[ $backend == sway ]] || read_packages hyprland
[[ $backend == hyprland ]] || read_packages sway
((connectivity == 0)) || read_packages connectivity
((zram == 0)) || pkgs+=(zram-tools)
echo "ZeroOS Lite / Debian 13 / $backend"
printf 'Memory: '; free -h | awk '/^Mem:/{print $2}'
printf 'Config: %s\nData: %s\nCommand: %s\n' "$config" "$data" "$link"
if ((config_only == 0)); then
  printf 'Packages: %s\n' "${pkgs[*]}"
  [[ $backend == sway ]] || echo "Repository: official trixie-backports (if not already configured)."
  echo "Existing desktop, display manager, kernel and network setup are not replaced."
  ((connectivity == 0)) || echo "NetworkManager/BlueZ packages may start services; confirm this suits your network."
fi
((dry == 0)) || { echo "Dry run only: no files or packages changed."; exit 0; }
command -v python3 >/dev/null || {
  ((config_only == 0)) || die "Python 3 is required for config-only installation."
}
for p in "$config" "$data"; do
  [[ ! -L $p ]] || die "Refusing symlink at $p"
  if [[ -e $p ]]; then ((replace == 1)) || die "$p already exists; use --replace to back it up."; fi
done
if [[ -e $link || -L $link ]]; then
  [[ -L $link && $(readlink "$link") == "$data/bin/zeroos" ]] || die "Existing command at $link; rename it before installing."
fi
if ((config_only == 0)); then
  command -v sudo >/dev/null || die "sudo is needed. Configure sudo for this user first."
  sudo -v
  if [[ $backend != sway ]]; then
    # Avoid duplicate repository entries, and do not replace an existing source file.
    if ! grep -RqE '^[[:space:]]*(deb([[:space:]]|\[)|Suites:).*trixie-backports([[:space:]]|$)' /etc/apt/sources.list /etc/apt/sources.list.d 2>/dev/null; then
      [[ ! -e /etc/apt/sources.list.d/zeroos-backports.sources ]] || die "Existing zeroos-backports.sources needs review."
      sudo install -m 0644 "$root/system/zeroos-backports.sources" /etc/apt/sources.list.d/zeroos-backports.sources
    fi
  fi
  sudo apt-get -o APT::Update::Error-Mode=any update
  echo "Checking dependency resolution (removals forbidden)..."
  sudo apt-get -s --no-remove --no-install-recommends install "${pkgs[@]}"
  opts=(--no-remove --no-install-recommends)
  ((yes == 0)) || opts+=(-y)
  sudo apt-get "${opts[@]}" install "${pkgs[@]}"
  if ((zram)); then
    echo "zram-tools installed; Debian package settings are retained."
    echo "Check active compressed swap after setup with: swapon --show"
  fi
fi
# Stage a complete user configuration before moving any existing installation.
mkdir -p -- "$(dirname "$config")" "$(dirname "$data")" "$state" "$(dirname "$link")"
cdtemp="$(mktemp -d "$(dirname "$config")/.zeroos-config.XXXXXX")"
ddtemp="$(mktemp -d "$(dirname "$data")/.zeroos-data.XXXXXX")"
trap 'rm -rf -- "$cdtemp" "$ddtemp"' EXIT
cp -a "$root/config/." "$cdtemp/"
cp -a "$root/bin" "$ddtemp/"
cp -a "$root/KEYBINDINGS.txt" "$ddtemp/"
chmod +x "$ddtemp/bin/"*
printf '%s\n' "$backend" > "$cdtemp/backend"
python3 "$ddtemp/bin/render-theme.py" --config "$cdtemp" nord
backup=""
if [[ -e $config || -e $data ]]; then
  backup="$(mktemp -d "$state/backup-$(date +%Y%m%d-%H%M%S)-XXXXXX")"
  [[ ! -e $config ]] || mv -- "$config" "$backup/config"
  [[ ! -e $data ]] || mv -- "$data" "$backup/data"
  echo "Previous ZeroOS files saved: $backup"
fi
mv -- "$cdtemp" "$config"; mv -- "$ddtemp" "$data"
ln -sfn -- "$data/bin/zeroos" "$link"
if ((config_only == 0)); then
  if [[ -e /usr/local/bin/zeroos-session ]] && ! cmp -s "$root/system/zeroos-session" /usr/local/bin/zeroos-session; then
    die "A different /usr/local/bin/zeroos-session already exists. Review it before installing session entries."
  fi
  sudo install -m 0755 "$root/system/zeroos-session" /usr/local/bin/zeroos-session
  if [[ $backend != sway ]]; then
    sudo install -D -m 0644 "$root/system/zeroos-hyprland.desktop" /usr/share/wayland-sessions/zeroos-hyprland.desktop
  fi
  if [[ $backend != hyprland ]]; then
    sudo install -D -m 0644 "$root/system/zeroos-sway.desktop" /usr/share/wayland-sessions/zeroos-sway.desktop
  fi
fi
echo "Installation complete. Log out and select ZeroOS Lite or start from a local TTY:"
[[ $backend == sway ]] || echo '  ~/.local/bin/zeroos start hyprland'
[[ $backend == hyprland ]] || echo '  ~/.local/bin/zeroos start sway'
echo 'Diagnostics: ~/.local/bin/zeroos doctor'
