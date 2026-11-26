#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OMARCHY_CFG="$HOME/.config/omarchy"
HYPR_CFG="$HOME/.config/hypr"
HYPRGLASS_REF="v0.8.1"
HYPRGLASS_REPO="https://github.com/hyprnux/hyprglass.git"
SKIP_BUILD=0
ENABLE_NOW=1

for arg in "$@"; do
  case "$arg" in
    --skip-build) SKIP_BUILD=1 ;;
    --no-enable) ENABLE_NOW=0 ;;
    -h|--help)
      cat <<'USAGE'
Usage: ./install.sh [--skip-build] [--no-enable]

Installs Omarchy Liquid Glass into ~/.config/omarchy and ~/.config/hypr:
  - Builds patched HyprGlass (hyprnux/hyprglass v0.8.1) against local Hyprland headers
  - Installs Hyprland Liquid Glass compositor & macOS traffic-light titlebar hooks
  - Installs Liquid Glass Quickshell plugins (OSD, Notifications, Dock, Audio, Bluetooth, Network)
  - Installs theme-change hook and Omarchy Appearance menu entries

Options:
  --skip-build   Skip compiling hyprglass.so (keep existing ~/.config/omarchy/hyprglass/hyprglass.so)
  --no-enable    Install files without turning Liquid Glass on immediately
USAGE
      exit 0
      ;;
    *) echo "Unknown option: $arg" >&2; exit 2 ;;
  esac
done

require_cmd() {
  command -v "$1" >/dev/null 2>&1 || {
    echo "Error: required command '$1' not found." >&2
    exit 1
  }
}

require_cmd jq
require_cmd python3

if (( ! SKIP_BUILD )); then
  require_cmd git
  require_cmd make
  require_cmd g++
  require_cmd pkg-config

  echo "==> Building patched HyprGlass ($HYPRGLASS_REF)..."
  build_dir="$(mktemp -d)"
  trap 'rm -rf "$build_dir"' EXIT
  git clone --depth 1 --branch "$HYPRGLASS_REF" "$HYPRGLASS_REPO" "$build_dir/hyprglass"
  git -C "$build_dir/hyprglass" apply "$REPO_DIR/patches/hyprglass-shaders.patch"
  make -C "$build_dir/hyprglass" -j"$(nproc)"
  mkdir -p "$OMARCHY_CFG/hyprglass"
  install -m 755 "$build_dir/hyprglass/hyprglass.so" "$OMARCHY_CFG/hyprglass/hyprglass.so"
fi

echo "==> Installing liquid-glass manager, Hyprland configs, and theme hook..."
mkdir -p "$OMARCHY_CFG/plugins" "$OMARCHY_CFG/extensions" "$OMARCHY_CFG/hooks/theme-set.d" "$HYPR_CFG"
install -m 755 "$REPO_DIR/bin/liquid-glass" "$OMARCHY_CFG/liquid-glass"
install -m 644 "$REPO_DIR/hypr/liquid-glass.lua" "$HYPR_CFG/liquid-glass.lua"
install -m 644 "$REPO_DIR/hypr/liquid-glass-titlebars.lua" "$HYPR_CFG/liquid-glass-titlebars.lua"
install -m 755 "$REPO_DIR/hooks/20-liquid-glass" "$OMARCHY_CFG/hooks/theme-set.d/20-liquid-glass"

echo "==> Installing Liquid Glass Quickshell plugins..."
for plugin_dir in "$REPO_DIR"/plugins/liquidglass.*; do
  id="$(basename "$plugin_dir")"
  rm -rf "$OMARCHY_CFG/plugins/$id"
  cp -r "$plugin_dir" "$OMARCHY_CFG/plugins/$id"
done

echo "==> Wiring ~/.config/hypr/hyprland.lua..."
hyprland_lua="$HYPR_CFG/hyprland.lua"
if [[ -f $hyprland_lua ]]; then
  cp "$hyprland_lua" "${hyprland_lua}.bak.$(date +%s)"
  python3 - "$hyprland_lua" <<'PY'
import pathlib, re, sys

path = pathlib.Path(sys.argv[1])
text = path.read_text()

# Remove any previous managed blocks before re-inserting cleanly.
text = re.sub(r'\n?-- BEGIN OMARCHY LIQUID GLASS PRE\n.*?-- END OMARCHY LIQUID GLASS PRE\n?', '\n', text, flags=re.S)
text = re.sub(r'\n?-- BEGIN OMARCHY LIQUID GLASS\n.*?-- END OMARCHY LIQUID GLASS\n?', '\n', text, flags=re.S)

pre_block = (
    '-- BEGIN OMARCHY LIQUID GLASS PRE\n'
    'require("hypr.liquid-glass-titlebars")\n'
    '-- END OMARCHY LIQUID GLASS PRE\n'
)
post_block = (
    '-- BEGIN OMARCHY LIQUID GLASS\n'
    'hl.plugin.load((os.getenv("HOME") or "") .. "/.config/omarchy/hyprglass/hyprglass.so")\n'
    'require("hypr.liquid-glass")\n'
    '-- END OMARCHY LIQUID GLASS\n'
)

if 'require("hypr.liquid-glass-titlebars")' not in text:
    if 'require("default.hypr.toggles")' in text:
        text = text.replace('require("default.hypr.toggles")', pre_block + '\nrequire("default.hypr.toggles")', 1)
    else:
        text = pre_block + '\n' + text

if 'require("hypr.liquid-glass")' not in text:
    if 'require("default.hypr.toggles")' in text:
        text = text.replace('require("default.hypr.toggles")', 'require("default.hypr.toggles")\n\n' + post_block, 1)
    else:
        text = text.rstrip() + '\n\n' + post_block

path.write_text(text)
PY
else
  echo "Warning: $hyprland_lua not found; add require(\"hypr.liquid-glass-titlebars\") before toggles and require(\"hypr.liquid-glass\") after toggles manually." >&2
fi

echo "==> Merging Omarchy Appearance menu entries..."
menu_file="$OMARCHY_CFG/extensions/omarchy-menu.jsonc"
if [[ -f $menu_file ]]; then
  cp "$menu_file" "${menu_file}.bak.$(date +%s)"
fi
python3 - "$menu_file" "$REPO_DIR/menu/omarchy-menu-entries.json" <<'PY'
import json, pathlib, re, sys

menu_path = pathlib.Path(sys.argv[1])
entries = json.loads(pathlib.Path(sys.argv[2]).read_text())

existing = {}
if menu_path.exists():
    raw = menu_path.read_text()
    stripped = re.sub(r'^\s*//[^\n]*(\n|$)', '', raw, flags=re.M)
    stripped = re.sub(r',(\s*[}\]])', r'\1', stripped)
    if stripped.strip():
        existing = json.loads(stripped)

existing.update(entries)
menu_path.write_text(json.dumps(existing, indent=2, ensure_ascii=False) + '\n')
PY

echo "==> Refreshing Omarchy shell plugins & menu..."
omarchy-shell shell rescanPlugins >/dev/null 2>&1 || true
omarchy menu refresh >/dev/null 2>&1 || true

if (( ENABLE_NOW )); then
  echo "==> Enabling Liquid Glass (Windows + Menu Bar)..."
  "$OMARCHY_CFG/liquid-glass" enable
  omarchy restart shell >/dev/null 2>&1 || true
fi

echo "Done! Toggle anytime under Omarchy Menu -> Appearance -> Window Opacity / Menu Bar -> Bar Background."
