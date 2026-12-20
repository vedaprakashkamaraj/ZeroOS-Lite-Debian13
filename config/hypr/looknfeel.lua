local root = os.getenv("ZEROOS_CONFIG_DIR") or ((os.getenv("XDG_CONFIG_HOME") or (os.getenv("HOME") .. "/.config")) .. "/zeroos")
local theme = dofile(root .. "/theme/hypr.lua")
hl.config({
  general = {
    gaps_in = 4, gaps_out = 7, border_size = 2,
    col = { active_border = theme.accent, inactive_border = theme.border },
    layout = "dwindle"
  },
  decoration = {
    rounding = 4, blur = { enabled = false }, shadow = { enabled = false }
  },
  animations = { enabled = false },
  misc = { vfr = true, disable_hyprland_logo = true }
})
