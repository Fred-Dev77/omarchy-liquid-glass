-- User-owned Apple Liquid Glass compositor treatment. Loaded after Omarchy toggles.
local home = os.getenv("HOME") or ""

local function file_exists(path)
  local f = io.open(path, "r")
  if f then
    f:close()
    return true
  end
  return false
end

-- Auto-detect light vs. dark Omarchy theme from current colors.toml background luminance.
local function detect_light_theme()
  local f = io.open(home .. "/.local/state/omarchy/current/theme/colors.toml", "r")
  if not f then return false end
  local content = f:read("*a") or ""
  f:close()
  local hex = content:match('background%s*=%s*["\']?#(%x%x%x%x%x%x)')
  if not hex then return false end
  local r = tonumber(hex:sub(1, 2), 16) / 255
  local g = tonumber(hex:sub(3, 4), 16) / 255
  local b = tonumber(hex:sub(5, 6), 16) / 255
  local lum = 0.2126 * r + 0.7152 * g + 0.0722 * b
  return lum > 0.45
end

local legacy_enabled = file_exists(home .. "/.config/omarchy/liquid-glass.enabled")
local windows_enabled = file_exists(home .. "/.config/omarchy/liquid-glass-windows.enabled") or legacy_enabled
local bar_enabled = file_exists(home .. "/.config/omarchy/liquid-glass-bar.enabled") or legacy_enabled
local layers_enabled = windows_enabled or bar_enabled
local is_light = detect_light_theme()

-- HyprGlass samples the rendered backdrop before compositing each surface,
-- delivering true convex-meniscus refraction and directional Liquid Rim highlights.
if hl.plugin.hyprglass then
  local hg = hl.plugin.hyprglass
  hg.config({
    enabled = windows_enabled,
    manage_window_blur = true,
    default_theme = is_light and "light" or "dark",
    default_preset = "liquid",
    layers = {
      enabled = layers_enabled,
      live_resample = true,
      live_resample_fps = 30,
      mask_mode = "alpha",
      manage_blur = true,
    },
  })

  -- Menu bar preset: pure non-reflective UI-bending optical lens along the bar's
  -- exposed inner edge (zero specular glare, zero Fresnel reflection, neutral clear).
  hg.preset("liquid-bar", {
    glass_opacity = 1.0,
    blur_strength = 0.0,
    blur_iterations = 0,
    refraction_strength = 0.42,
    chromatic_aberration = 0.0,
    fresnel_strength = 0.0,
    specular_strength = 0.0,
    edge_thickness = 0.12,
    lens_distortion = 0.06,
    tint_color = 0x00000000,
    dark = {
      brightness = 1.0,
      contrast = 1.0,
      saturation = 1.04,
      vibrancy = 0.0,
      vibrancy_darkness = 0.0,
      adaptive_dim = 0.0,
      adaptive_boost = 0.0,
    },
    light = {
      brightness = 1.0,
      contrast = 1.0,
      saturation = 1.04,
      vibrancy = 0.0,
      vibrancy_darkness = 0.0,
      adaptive_dim = 0.0,
      adaptive_boost = 0.0,
    },
  })

  -- Windows preset: Apple Liquid Glass with velvety frosted clarity so terminal/app
  -- text stays effortlessly readable over busy backdrops, paired with smooth squircle
  -- meniscus refraction, caustic rim color pickup, and crisp directional Liquid Rim.
  hg.preset("liquid", {
    glass_opacity = 0.96,
    blur_strength = 0.85,
    blur_iterations = 2,
    refraction_strength = 1.25,
    chromatic_aberration = 0.0,
    fresnel_strength = 0.48,
    specular_strength = 0.65,
    edge_thickness = 0.075,
    lens_distortion = 0.38,
    tint_color = 0x00000000,
    dark = {
      brightness = 0.94,
      contrast = 1.03,
      saturation = 1.08,
      vibrancy = 0.16,
      vibrancy_darkness = 0.0,
      adaptive_dim = 0.18,
      adaptive_boost = 0.0,
    },
    light = {
      brightness = 1.04,
      contrast = 1.02,
      saturation = 1.08,
      vibrancy = 0.14,
      vibrancy_darkness = 0.0,
      adaptive_dim = 0.0,
      adaptive_boost = 0.14,
    },
  })

  -- Popups, notifications, OSD, dropdown panels, and menus: compact floating glass pills
  -- with readable light frost, alpha-silhouette bevel lensing, and crisp Apple catchlights.
  hg.preset("liquid-popup", {
    glass_opacity = 0.96,
    blur_strength = 0.65,
    blur_iterations = 2,
    refraction_strength = 0.68,
    chromatic_aberration = 0.0,
    fresnel_strength = 0.36,
    specular_strength = 0.65,
    edge_thickness = 0.09,
    lens_distortion = 0.14,
    tint_color = 0x00000000,
    dark = {
      brightness = 0.90,
      contrast = 1.04,
      saturation = 1.08,
      vibrancy = 0.16,
      vibrancy_darkness = 0.0,
      adaptive_dim = 0.22,
      adaptive_boost = 0.0,
    },
    light = {
      brightness = 1.04,
      contrast = 1.02,
      saturation = 1.08,
      vibrancy = 0.14,
      vibrancy_darkness = 0.0,
      adaptive_dim = 0.0,
      adaptive_boost = 0.16,
    },
  })

  -- Whitelist the menu bar only when Menu Bar Liquid Glass is active.
  if bar_enabled then
    hg.layer("omarchy-bar", { preset = "liquid-bar", mask_mode = "alpha", mask_threshold = 0.02 })
  end

  -- Whitelist all Omarchy popups/overlays when Windows Liquid Glass is active.
  if windows_enabled then
    -- Non-scrim floating surfaces (notifications, volume/brightness OSD, bar panels, dock, etc.)
    for _, namespace in ipairs({
      "omarchy-notifications",
      "omarchy-osd",
      "omarchy-keyboard-panel",
      "omarchy-reminders",
      "omarchy-image-selector",
      "omarchy-network-qr",
      "omarchy-dock",
      "omarchy-lock-preview",
    }) do
      hg.layer(namespace, { preset = "liquid-popup", mask_mode = "alpha", mask_threshold = 0.02 })
    end

    -- Scrim-bearing overlays: mask_threshold sits above scrim-alpha (0.05-0.06) and below
    -- card background-alpha (0.18-0.24), so only the card gets glassed while scrim passes through.
    for _, namespace in ipairs({
      "omarchy-menu",
      "omarchy-polkit",
      "omarchy-clipboard",
      "omarchy-emojis",
      "omarchy-dock-apps",
      "sia-cockpit",
    }) do
      hg.layer(namespace, { preset = "liquid-popup", mask_mode = "alpha", mask_threshold = 0.10 })
    end
  end
end

if not windows_enabled then return end

-- Apple squircle geometry, delicate 1px translucent hairlines, and deep ambient elevation shadow.
-- Native Hyprland blur is intentionally NOT disabled globally here so mixed modes
-- (e.g. Liquid Glass Windows + Glassy Bar) keep working via HyprGlass's per-surface blur management.
hl.config({
  general = {
    gaps_in = 8,
    gaps_out = 14,
    border_size = 1,
    col = {
      active_border = is_light and "rgba(00000028)" or "rgba(ffffff34)",
      inactive_border = is_light and "rgba(00000014)" or "rgba(ffffff16)",
    },
  },
  decoration = {
    rounding = 20,
    rounding_power = 4.0,
    shadow = {
      enabled = true,
      range = 32,
      render_power = 3,
      offset = { 0, 8 },
      color = "rgba(00000050)",
      color_inactive = "rgba(00000026)",
    },
  },
})

-- Give see-through windows clear liquid transparency
hl.window_rule({
  match = { tag = "transparent-window" },
  opacity = "0.80 0.74",
})

-- Apple-style bouncy spring animations (snappy takeoff, tactile overshoot, silky settle)
hl.curve("appleSpring", { type = "bezier", points = { { 0.22, 1.26 }, { 0.36, 1.0 } } })
hl.curve("appleBounce", { type = "bezier", points = { { 0.30, 1.46 }, { 0.38, 1.0 } } })
hl.curve("appleOut", { type = "bezier", points = { { 0.36, 0.0 }, { 0.66, 1.0 } } })

hl.animation({ leaf = "windows", enabled = true, speed = 6.0, bezier = "appleSpring" })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 5.7, bezier = "appleBounce", style = "popin 82%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 3.9, bezier = "appleOut", style = "popin 88%" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 6.0, bezier = "appleSpring" })
hl.animation({ leaf = "layers", enabled = true, speed = 5.7, bezier = "appleSpring" })
hl.animation({ leaf = "layersIn", enabled = true, speed = 5.7, bezier = "appleBounce", style = "popin 84%" })
hl.animation({ leaf = "layersOut", enabled = true, speed = 3.4, bezier = "appleOut", style = "fade" })
hl.animation({ leaf = "fadeLayersIn", enabled = true, speed = 3.1, bezier = "appleSpring" })
hl.animation({ leaf = "fadeLayersOut", enabled = true, speed = 2.6, bezier = "appleOut" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 5.9, bezier = "appleSpring", style = "slide" })
hl.animation({ leaf = "specialWorkspaceIn", enabled = true, speed = 5.5, bezier = "appleBounce", style = "slide top" })

-- Override Omarchy's default no_anim rule so menu bar widget popups and overlays bounce in.
-- Bar dropdown panels (Wi-Fi, Bluetooth, Audio, Clock, Power, Weather, Monitor, Antigravity, etc.)
-- spring straight down from the menu bar; centered overlays pop in from the center.
hl.layer_rule({
  match = { namespace = "^omarchy-keyboard-panel$" },
  no_anim = false,
  animation = "slide top",
})
hl.layer_rule({
  match = { namespace = "^(omarchy-menu|omarchy-clipboard|omarchy-emojis|omarchy-polkit|omarchy-reminders|omarchy-image-selector|omarchy-network-qr|omarchy-dock-apps|sia-cockpit)$" },
  no_anim = false,
  animation = "popin 82%",
})
