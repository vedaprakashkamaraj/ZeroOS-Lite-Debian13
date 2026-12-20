# Verification log
Environment: Debian GNU/Linux 13 (trixie), unprivileged workspace.
Results:
- bash -n: install.sh, bin/zeroos, system/zeroos-session — PASS
- tests/smoke.sh — PASS
- desktop-file-validate system/*.desktop — PASS
- tests/lua_check.py — Lua 5.4 mock execution; 59 unique bindings — PASS

Limitations: no actual Wayland compositor/GPU available, no apt package lists,
and upstream git clone blocked by trust/network conditions. This is a source
build for target-machine installation, not a tested live image or an exact fork.
The installer performs actual dependency simulation on the target before package installation.
