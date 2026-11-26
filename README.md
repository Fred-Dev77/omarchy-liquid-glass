# Omarchy Liquid Glass

Apple-inspired **Liquid Glass** appearance mode for [Omarchy](https://omarchy.org/) (Hyprland + Quickshell + GTK3/GTK4), cleanly integrated into Omarchy's **Appearance** menu with independent toggles for **Windows** and **Menu Bar**—and 100% reversible back to stock Omarchy.

## Features

- **True optical glass refraction** via patched [HyprGlass](https://github.com/hyprnux/hyprglass) (`patches/hyprglass-shaders.patch`) with convex meniscus lensing, directional Liquid Rim specular catchlights, and adaptive light/dark theme detection.
- **Independent Menu Bar & Windows modes** directly under `Omarchy Menu → Appearance`:
  - `Windows → Window Opacity → Liquid Glass Windows`
  - `Menu Bar → Bar Background → Liquid Glass Bar`
- **Fluid bouncy spring animations** across Hyprland windows, workspaces, popups/menus, OSD (`liquidglass.osd`), and notification stacks (`liquidglass.notifications`)—all strictly gated on the Liquid Glass toggle (nothing hardcoded when switched off).
- **Apple Liquid Glass toggle switches** in Omarchy's Audio, Bluetooth, and Network popups (`liquidglass.audio`, `liquidglass.bluetooth`, `liquidglass.network`) as well as GTK3/GTK4 apps, dynamically colored with your active Omarchy theme's `accent` color (with a `theme-set` hook to stay in sync when switching themes).
- **macOS traffic-light window controls** (Red close, Yellow minimize, Green maximize circular dots with hover glyphs):
  - Hyprland floating workspace titlebars (`omarchy-hyprland-titlebars` / `hyprbars`), left-aligned with centered window titles and frosted blur.
  - GTK4 / libadwaita & GTK3 apps (Files/Nautilus, etc.) with duplicate `hyprbars` titlebars suppressed on GNOME CSD apps.
- **Floating iPad-style Liquid Glass dock** (`liquidglass.dock`) wrapped in a refracted rounded glass pill with hover magnification and running-app indicator dots.
- **Zero-trace rollback**: switching back to **Opaque**, **Transparent**, or **Glassy** automatically restores stock `omarchy.*` plugins, Hyprland defaults, `shell.toml`, GTK CSS, and `gsettings` button layout.

## Requirements

- [Omarchy](https://omarchy.org/) (Hyprland + Quickshell)
- Build tools for compiling `hyprglass.so` against your installed Hyprland headers: `git`, `make`, `gcc`, `pkg-config`, `jq`, `python`

## Installation

```bash
git clone https://github.com/Fred-Dev77/omarchy-liquid-glass.git
cd omarchy-liquid-glass
./install.sh
```

Options:
- `./install.sh --skip-build` — keep an existing `~/.config/omarchy/hyprglass/hyprglass.so`
- `./install.sh --no-enable` — install without enabling Liquid Glass right away

## Usage

Toggle from the **Omarchy Menu** (`Super + Alt + Space`):
- **Appearance → Windows → Window Opacity → Liquid Glass Windows**
- **Appearance → Menu Bar → Bar Background → Liquid Glass Bar**

Or from the terminal:
```bash
~/.config/omarchy/liquid-glass enable          # Enable both windows & bar
~/.config/omarchy/liquid-glass disable         # Restore stock Omarchy
~/.config/omarchy/liquid-glass windows toggle  # Toggle windows, popups, dock, switches, animations
~/.config/omarchy/liquid-glass bar toggle      # Toggle menu bar glass only
```

> **Tip for Chromium / Brave browsers:** Right-click empty space on the browser tab bar and enable **"Use system title bar and borders"** so floating browser windows display a single macOS traffic-light titlebar with no duplicate buttons.

## Uninstall

```bash
./uninstall.sh
```

## Credits

- Built for [Omarchy](https://omarchy.org/).
- Glass compositor shader built on [hyprnux/hyprglass](https://github.com/hyprnux/hyprglass) (`v0.8.1`).

## License

MIT
