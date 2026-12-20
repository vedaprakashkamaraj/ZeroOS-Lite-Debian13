# ZeroOS Lite • Debian 13
 
![ZeroOS Lite Nord desktop preview](zeroos-nord.png)

*Illustrative mockup with sample system readings. Actual layout and performance may vary.*
**An Omarchy-style desktop adaptation for low-memory Debian systems**

Designed for older laptops, such as a Dell Inspiron (Intel Pentium, 4 GB RAM, 500 GB SSD). The desktop uses Debian packages, a native Hyprland Lua setup, a common keyboard-driven workflow, and a Sway fallback.

> This is an independently written compatibility adaptation, not an official Omarchy release, ISO, byte-identical fork, or complete port of Omarchy's Quickshell UI. The upstream Git clone was not accessible in the build environment; the implementation follows the upstream public keyboard/configuration documentation and Debian/Hyprland docs. No Arch package managers or upstream installation scripts are invoked.

## 1. Before installation

- Use Debian 13 (trixie), ideally a minimal installation without a heavy desktop for a 4 GB machine.
- Keep your existing Debian installation, user data, network configuration, and login manager. This does **not** partition or format disks.
- Install while connected to the internet, from a normal local user with sudo privileges. Do not run the installer as root.
- Verify graphics with `lspci | grep -Ei 'VGA|3D|Display'` (if pciutils is installed) and `ls /dev/dri`. Hyprland requires suitable GPU/driver support; 4 GB RAM alone does not guarantee it will work. Sway is the alternate session, not a guarantee for unsupported GPUs.
- If this is a multipurpose home server, leave network management unchanged and consider using Sway only. Running a local AI model, desktop, and a browser simultaneously on 4 GB can exhaust RAM. Prefer a separate laptop or a server-only setup if AI services need most of the memory.

## 2. Installation

Download and unzip the source archive, then open a terminal in the extracted folder.

```bash
cd ZeroOS-Debian13
bash install.sh --dry-run
```

To install both Hyprland and the lightweight Sway fallback:

```bash
bash install.sh --backend both --zram
```

The installer uses official Debian repositories only. If required, it adds a separate signed trixie-backports source and selects the Hyprland packages from it. It runs an APT dependency simulation before installation and refuses removals. Debian stable packages supply the remaining programs. The login manager is not replaced or enabled automatically. Existing configuration outside the ZeroOS directories is not overwritten.

**4 GB / older graphics option:**

```bash
bash install.sh --backend sway --zram
```

This skips Hyprland and does not add the backports source.

**Optional Wi-Fi and Bluetooth controls:** On a normal laptop that uses NetworkManager, append `--connectivity` to the install command. This installs NetworkManager and BlueZ/Blueman. Do not enable this option on a remotely administered server that uses systemd-networkd, ifupdown or a manually configured network without first reviewing the implications. Without it, the desktop can still display network status and use pre-existing management tools.

**Zram:** `--zram` installs Debian's zram-tools without changing an existing zram configuration or disk swap. Check `swapon --show` and `free -h` after setup. If compressed swap is not active, inspect `systemctl status zramswap.service`. Zram does not add physical RAM; it trades CPU for compressed swap.

If APT refuses because packages must be removed (e.g., an existing PulseAudio stack) or a repository has an error, stop and review the package plan. Do not bypass APT's removal protection or add Debian testing/unstable repositories.

## 3. Start the desktop

Log out of your current graphical session. In a Wayland-capable login manager choose **ZeroOS Lite (Hyprland)** or **ZeroOS Lite (Sway fallback)**.

No graphical login manager? From the laptop's physical keyboard, switch to an unused TTY (e.g., Ctrl+Alt+F3), log in as your regular user and run:

```bash
~/.local/bin/zeroos start hyprland
# Or the fallback:
~/.local/bin/zeroos start sway
```

Do not launch the graphical compositor inside an existing desktop or over SSH. Some display managers (particularly X11-only greeters) will not list Wayland sessions; use the local TTY method instead. Use Super+Escape → Log out to end the session.

## 4. Main features

- Hyprland 0.55+ from Debian backports; modular Lua config files.
- Sway fallback with the same core keyboard shortcuts.
- Workspaces 1–10, current application, centered clock, Wi-Fi/LAN, Bluetooth when available, volume, CPU, RAM, battery, notifications, tray, power menu.
- Foot terminal, Fuzzel menus, Mako notifications, Thunar, Firefox ESR, Nano, screenshots (select area/full display; PNG + clipboard), media and brightness keys.
- Nord, Graphite, Tokyo themes, user palette import, optional wallpaper.
- Low-overhead defaults: no compositor blur/shadow/animations, integer display scale, no Electron/office suite, no background browser, no automatic package updates or heavy monitoring processes.

### Common hotkeys

| Shortcut | Action |
|---|---|
| Super + Return | Terminal |
| Super + Shift + Return / B | Firefox |
| Super + Shift + F | Files |
| Super + Shift + N | Editor |
| Super + Space | ZeroOS menu |
| Super + Alt + Space | Application launcher |
| Super + K | Shortcut help |
| Super + W | Close window |
| Super + F | Fullscreen |
| Super + arrows | Focus neighboring window |
| Super + Shift + arrows | Move window |
| Super + 1–9 / 0 | Switch workspace 1–10 |
| Super + Shift + 1–9 / 0 | Send window to workspace |
| Super + Ctrl + A | Audio |
| Super + Ctrl + N | Network |
| Super + Ctrl + B | Bluetooth |
| Super + Ctrl + T | Theme picker |
| Super + Ctrl + L | Lock |
| Print / Shift + Print | Area/full screenshots |
| Super + Escape | Power menu |

See KEYBINDINGS.txt for every documented binding.

## 5. Configuration layout

Isolated in `~/.config/zeroos/` (or the equivalent XDG config directory), so existing `~/.config/hypr`, `~/.config/waybar`, and Debian desktop settings are untouched. The Hyprland file names intentionally correspond to the current modular Omarchy pattern.

```
~/.config/zeroos/
  hypr/
    hyprland.lua
    bindings.lua
    monitors.lua
    input.lua
    looknfeel.lua
    autostart.lua
  sway/config
  waybar/{hyprland,sway}.json
  themes/{nord,graphite,tokyo}.toml
  theme/                           # generated colors
  backend
```

Code is installed in `~/.local/share/zeroos`; the CLI is linked at `~/.local/bin/zeroos`. You can customize Hyprland bindings/input/monitors and all bar modules without editing system files. After changing Hyprland configuration inside its running session, run `hyprctl reload` then `hyprctl configerrors`. For Sway, use `swaymsg reload`.

### Themes and wallpapers

```bash
~/.local/bin/zeroos theme
~/.local/bin/zeroos theme nord
~/.local/bin/zeroos theme graphite
~/.local/bin/zeroos theme tokyo
~/.local/bin/zeroos wallpaper ~/Pictures/wallpaper.jpg
```

Log out/in to apply theme or wallpaper changes across every component. Use `zeroos wallpaper --clear` to return to the theme's solid background.

### Import an Omarchy palette

If you have a local Omarchy theme, import its colors directly:

```bash
~/.local/bin/zeroos import-theme /path/to/omarchy/theme/colors.toml my-theme
~/.local/bin/zeroos theme my-theme
```

This reads six-digit hex color roles, not arbitrary shell or Lua programs. It maps compatible current and ANSI color roles, and uses sensible fallbacks. Importing native Omarchy application scripts, keybindings calling its own shell, Arch package scripts, plugins, or old Hyprlang files wholesale is **not** supported. Review and manually translate those settings.

## 6. Recovery and updates

```bash
~/.local/bin/zeroos doctor
```

Inside Hyprland, the doctor also asks the compositor for configuration errors. Verify real-world memory use after login: `free -h`, `swapon --show`, `htop`. For a failed start, switch to a local TTY and use Sway or your original environment; no login manager changes are needed.

Back up after making changes, **from a different desktop or local TTY**:

```bash
~/.local/bin/zeroos backup
```

To reinstall a new version while preserving previous ZeroOS config and data in a timestamped backup:

```bash
bash install.sh --replace
```

To remove ZeroOS user configuration (logout first), moving it into a restorable backup:

```bash
~/.local/bin/zeroos remove
```

The command prints the exact restore command. System packages remain to avoid removing shared dependencies. If you also want to remove the ZeroOS-only login session shortcuts, after all ZeroOS users have stopped using it:

```bash
sudo rm -f /usr/share/wayland-sessions/zeroos-hyprland.desktop /usr/share/wayland-sessions/zeroos-sway.desktop /usr/local/bin/zeroos-session
```

Keep backports enabled if you still rely on its installed packages. Never blindly autoremove packages on an important server.

For Debian updates, use APT normally, reviewing the package plan. If a new Hyprland version changes its Lua API, consult the corresponding version of the Hyprland documentation before changing configuration. The original upstream Omarchy updater is not used.

## 7. Testing status

The project was tested in an isolated user HOME on Debian 13.
- PASS: BASH syntax, CLI options, no-write dry-run, strict JSON, theme generator/import validation.
- PASS: configuration-only installation, conflict refusal, backup, replace, remove and restore.
- PASS: desktop-file validation.
- PASS: Lua files parsed and executed against a mocked Hyprland API with 59 unique bindings.
- NOT TESTED: real packages installing (no usable network/apt package index here), running actual Hyprland/Sway/Waybar, GPU drivers, login manager integration, real idle RAM usage on the 4 GB Pentium machine.

Run included tests: `bash tests/smoke.sh`; optional `python3 tests/lua_check.py` requires liblua5.4. The mocked config test validates syntax and control structure, not real Hyprland dispatcher compatibility.

## References
- Omarchy upstream: https://github.com/omacom/omarchy
- Omarchy hotkeys: https://github.com/omacom/omarchy/blob/quattro/manual/07-hotkeys.md
- Omarchy palette structure: https://github.com/omacom/omarchy/blob/quattro/docs/theming.md
- Debian Hyprland packages: https://packages.debian.org/search?keywords=hyprland
- Debian Backports instructions: https://backports.debian.org/Instructions/
- Hyprland 0.55 Lua configuration: https://wiki.hypr.land/0.55.0/configuring/start/
- Hyprland 0.55 performance tips: https://wiki.hypr.land/0.55.0/configuring/advanced-and-cool/performance/
- Waybar docs: https://manpages.debian.org/trixie/waybar/waybar-hyprland-workspaces.5.en.html

All third-party packages are installed through Debian and retain their own licenses and branding. No third-party package binaries, Omarchy scripts, artwork, or wallpaper are redistributed in this archive.
