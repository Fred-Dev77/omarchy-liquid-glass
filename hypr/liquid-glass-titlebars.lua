-- macOS traffic-light titlebar buttons for Omarchy's floating workspaces.
-- Loaded BEFORE default.hypr.toggles so workspace-modes.lua's hyprbars button
-- registration is intercepted only when Liquid Glass Windows is enabled.
-- When Liquid Glass Windows is disabled, any prior hook is restored so
-- Omarchy's stock titlebars render completely untouched.
local home = os.getenv("HOME") or ""

local function file_exists(path)
  local f = io.open(path, "r")
  if f then
    f:close()
    return true
  end
  return false
end

local windows_enabled = file_exists(home .. "/.config/omarchy/liquid-glass-windows.enabled")
  or file_exists(home .. "/.config/omarchy/liquid-glass.enabled")

if not windows_enabled then
  if hl.plugin and hl.plugin.hyprbars and hl.plugin.hyprbars._liquid_glass_orig_add_button then
    hl.plugin.hyprbars.add_button = hl.plugin.hyprbars._liquid_glass_orig_add_button
    hl.plugin.hyprbars._liquid_glass_orig_add_button = nil
  end
  if hl.plugin and hl.plugin._liquid_glass_orig_load then
    hl.plugin.load = hl.plugin._liquid_glass_orig_load
    hl.plugin._liquid_glass_orig_load = nil
  end
  return
end

local function theme_palette()
  local f = io.open(home .. "/.local/state/omarchy/current/theme/colors.toml", "r")
  local bg_hex, bar_hex = "1b1b1b", "262626"
  if f then
    local content = f:read("*a") or ""
    f:close()
    bg_hex = content:match('\n?background%s*=%s*["\']?#(%x%x%x%x%x%x)') or bg_hex
    bar_hex = content:match('\n?lighter_background%s*=%s*["\']?#(%x%x%x%x%x%x)')
      or content:match('\n?selection%s*=%s*["\']?#(%x%x%x%x%x%x)')
      or bg_hex
  end
  local r = tonumber(bg_hex:sub(1, 2), 16) / 255
  local g = tonumber(bg_hex:sub(3, 4), 16) / 255
  local b = tonumber(bg_hex:sub(5, 6), 16) / 255
  local is_light = (0.2126 * r + 0.7152 * g + 0.0722 * b) > 0.45
  return is_light, bar_hex
end

local is_light, bar_hex = theme_palette()

local function apply_macos_hyprbars_config()
  hl.config({
    plugin = {
      hyprbars = {
        bar_height = 30,
        bar_color = "rgba(" .. bar_hex .. "cc)",
        bar_blur = true,
        bar_text_align = "center",
        bar_buttons_alignment = "left",
        bar_padding = 12,
        bar_button_padding = 8,
        button_rounding = -1,
        button_border_size = 1,
        button_border_color = is_light and "rgba(00000024)" or "rgba(ffffff24)",
        icon_on_hover = true,
        inactive_button_color = is_light and "rgba(00000022)" or "rgba(ffffff28)",
      },
    },
  })

  -- GTK/libadwaita CSD apps (Files/Nautilus, etc.) already draw integrated headerbars
  -- with macOS traffic lights via GTK CSS; suppress duplicate hyprbars titlebars on them.
  hl.window_rule({
    match = { class = "^(org\\.gnome\\..*|gnome-.*)$" },
    ["hyprbars:no_bar"] = true,
  })
end

local function install_hyprbars_hook()
  if not hl.plugin or not hl.plugin.hyprbars or not hl.plugin.hyprbars.add_button then
    return
  end

  local orig_add_button = hl.plugin.hyprbars._liquid_glass_orig_add_button or hl.plugin.hyprbars.add_button
  hl.plugin.hyprbars._liquid_glass_orig_add_button = orig_add_button

  local captured = {}
  hl.plugin.hyprbars.add_button = function(btn)
    if type(btn) ~= "table" then
      return orig_add_button(btn)
    end

    local action = tostring(btn.action or "")
    if action:find("window%.close") then
      captured.close = action
      return
    elseif action:find("fullscreen") then
      captured.maximize = action
      return
    elseif action:find("minimize") then
      captured.minimize = action
      apply_macos_hyprbars_config()

      -- Emit in macOS left-to-right traffic-light order: Red, Yellow, Green.
      local dots = {
        { bg = "rgb(ff5f57)", fg = "rgb(4d0000)", icon = "×", action = captured.close },
        { bg = "rgb(febc2e)", fg = "rgb(995700)", icon = "−", action = captured.minimize },
        { bg = "rgb(28c840)", fg = "rgb(006500)", icon = "+", action = captured.maximize },
      }
      for _, dot in ipairs(dots) do
        if dot.action then
          orig_add_button({
            bg_color = dot.bg,
            fg_color = dot.fg,
            size = 13,
            icon = dot.icon,
            action = dot.action,
          })
        end
      end
      captured = {}
      return
    end

    return orig_add_button(btn)
  end
end

-- Hook immediately if hyprbars is already loaded on reload.
install_hyprbars_hook()

-- Also hook lazily if hyprbars gets loaded later (e.g. via Super+L floating toggle).
if hl.plugin and hl.plugin.load then
  local orig_load = hl.plugin._liquid_glass_orig_load or hl.plugin.load
  hl.plugin._liquid_glass_orig_load = orig_load
  hl.plugin.load = function(path, ...)
    local res = orig_load(path, ...)
    if type(path) == "string" and path:find("titlebars") then
      install_hyprbars_hook()
    end
    return res
  end
end
