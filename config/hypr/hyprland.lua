-- Hyprland 0.55+ / compatible layout, not imported Arch scripts.
-- Change the files below rather than editing the packaged installer.
local root = os.getenv("ZEROOS_CONFIG_DIR") or ((os.getenv("XDG_CONFIG_HOME") or (os.getenv("HOME") .. "/.config")) .. "/zeroos")
for _, file in ipairs({"monitors", "input", "looknfeel", "bindings", "autostart"}) do
  dofile(root .. "/hypr/" .. file .. ".lua")
end
