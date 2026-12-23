-- Overrides on Omarchy's default/hypr/looknfeel.lua
hl.config({
  decoration = {
    rounding = 5,
    dim_inactive = true,
    dim_strength = 0.15,
    dim_around = 0.3,
  },
})

-- Omarchy leaves workspace switches unanimated; a fast slide shows which way you went.
hl.animation({ leaf = "workspaces", enabled = true, speed = 2.5, bezier = "easeOutQuint", style = "slide" })
