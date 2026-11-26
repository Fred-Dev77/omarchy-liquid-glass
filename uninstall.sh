#!/usr/bin/env bash
set -euo pipefail

OMARCHY_CFG="$HOME/.config/omarchy"
HYPR_CFG="$HOME/.config/hypr"

echo "==> Disabling Liquid Glass and restoring stock Omarchy defaults..."
if [[ -x "$OMARCHY_CFG/liquid-glass" ]]; then
  "$OMARCHY_CFG/liquid-glass" disable || true
fi

echo "==> Removing installed plugins, hooks, scripts, and Hyprland files..."
for name in osd notifications audio bluetooth network dock; do
  omarchy-shell shell setPluginEnabled "liquidglass.$name" false >/dev/null 2>&1 || true
  rm -rf "$OMARCHY_CFG/plugins/liquidglass.$name"
done

rm -f "$OMARCHY_CFG/liquid-glass" \
      "$OMARCHY_CFG/liquid-glass.enabled" \
      "$OMARCHY_CFG/liquid-glass-windows.enabled" \
      "$OMARCHY_CFG/liquid-glass-bar.enabled" \
      "$OMARCHY_CFG/liquid-glass-prev-button-layout" \
      "$OMARCHY_CFG/hooks/theme-set.d/20-liquid-glass" \
      "$HYPR_CFG/liquid-glass.lua" \
      "$HYPR_CFG/liquid-glass-titlebars.lua"
rm -rf "$OMARCHY_CFG/hyprglass"

hyprland_lua="$HYPR_CFG/hyprland.lua"
if [[ -f $hyprland_lua ]]; then
  python3 - "$hyprland_lua" <<'PY'
import pathlib, re, sys
p = pathlib.Path(sys.argv[1])
text = p.read_text()
text = re.sub(r'\n?-- BEGIN OMARCHY LIQUID GLASS PRE\n.*?-- END OMARCHY LIQUID GLASS PRE\n?', '\n', text, flags=re.S)
text = re.sub(r'\n?-- BEGIN OMARCHY LIQUID GLASS\n.*?-- END OMARCHY LIQUID GLASS\n?', '\n', text, flags=re.S)
p.write_text(text)
PY
fi

menu_file="$OMARCHY_CFG/extensions/omarchy-menu.jsonc"
if [[ -f $menu_file ]]; then
  python3 - "$menu_file" <<'PY'
import json, pathlib, re, sys
p = pathlib.Path(sys.argv[1])
raw = p.read_text()
stripped = re.sub(r'^\s*//[^\n]*(\n|$)', '', raw, flags=re.M)
stripped = re.sub(r',(\s*[}\]])', r'\1', stripped)
if not stripped.strip():
    sys.exit(0)
data = json.loads(stripped)
for key in [
    "appearance.windows.transparency.opaque",
    "appearance.windows.transparency.transparent",
    "appearance.windows.transparency.glassy",
    "appearance.windows.transparency.liquid-glass",
    "appearance.top-bar.background.opaque",
    "appearance.top-bar.background.glassy",
    "appearance.top-bar.background.clear",
    "appearance.top-bar.background.liquid-glass",
]:
    data.pop(key, None)
p.write_text(json.dumps(data, indent=2, ensure_ascii=False) + '\n')
PY
fi

hyprctl reload >/dev/null 2>&1 || true
omarchy-shell shell rescanPlugins >/dev/null 2>&1 || true
omarchy menu refresh >/dev/null 2>&1 || true
omarchy restart shell >/dev/null 2>&1 || true

echo "Uninstalled Omarchy Liquid Glass and restored stock Omarchy settings."
