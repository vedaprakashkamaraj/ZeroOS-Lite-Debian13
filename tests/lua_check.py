#!/usr/bin/env python3
"""Validate Lua files and evaluate them with a mocked Hyprland API using liblua5.4.
Does not test actual compositor API behavior or driver compatibility.
"""
import ctypes as C
import ctypes.util
from pathlib import Path
import os
import shutil
import subprocess
import tempfile

root = Path(__file__).resolve().parent.parent
lib = ctypes.util.find_library("lua5.4")
if not lib:
    raise SystemExit("SKIP: liblua5.4 unavailable")
lua = C.CDLL(lib)
lua.luaL_newstate.restype = C.c_void_p
lua.luaL_openlibs.argtypes = [C.c_void_p]
lua.luaL_loadstring.argtypes = [C.c_void_p, C.c_char_p]
lua.luaL_loadstring.restype = C.c_int
lua.lua_pcallk.argtypes = [C.c_void_p, C.c_int, C.c_int, C.c_int, C.c_int64, C.c_void_p]
lua.lua_pcallk.restype = C.c_int
lua.lua_tolstring.argtypes = [C.c_void_p, C.c_int, C.c_void_p]
lua.lua_tolstring.restype = C.c_char_p
lua.lua_close.argtypes = [C.c_void_p]
with tempfile.TemporaryDirectory() as tmp:
    cfg = Path(tmp) / "zeroos"
    shutil.copytree(root / "config", cfg)
    subprocess.run(["python3", str(root / "bin/render-theme.py"), "--config", str(cfg), "nord"], check=True)
    os.environ["ZEROOS_CONFIG_DIR"] = str(cfg)
    script = r'''
local bindings = {}
local dispatch = function(value) return value or true end
hl = {
  config = function(v) assert(type(v) == "table") end,
  monitor = function(v) assert(v.scale == 1) end,
  bind = function(keys, fn)
    assert(type(keys) == "string" and not bindings[keys], keys)
    assert(fn ~= nil, keys)
    bindings[keys] = true
  end,
  on = function(event, fn) assert(event == "hyprland.start"); fn() end,
  exec_cmd = function(command) assert(command == "zeroos desktop") end,
  dsp = { exec_cmd = dispatch, focus = dispatch,
    window = { close = dispatch, fullscreen = dispatch, float = dispatch, cycle_next = dispatch, move = dispatch } }
}
dofile(os.getenv("ZEROOS_CONFIG_DIR") .. "/hypr/hyprland.lua")
for i = 1, 10 do
  assert(bindings["SUPER + " .. (i % 10)])
  assert(bindings["SUPER + SHIFT + " .. (i % 10)])
end
assert(bindings["SUPER + Space"])
assert(bindings["SUPER + W"])
local count = 0
for _ in pairs(bindings) do count = count + 1 end
print("Lua syntax and mocked configuration execution OK; unique bindings: " .. count)
'''
    L = lua.luaL_newstate()
    if not L:
        raise RuntimeError("Unable to open Lua state")
    try:
        lua.luaL_openlibs(L)
        status = lua.luaL_loadstring(L, script.encode())
        if status == 0:
            status = lua.lua_pcallk(L, 0, 0, 0, 0, None)
        if status:
            raise RuntimeError(lua.lua_tolstring(L, -1, None).decode(errors="replace"))
    finally:
        lua.lua_close(L)
