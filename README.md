# ScreenFlow for Omarchy

A native, cinematic music overlay for the Omarchy shell. Built with QML, Quickshell and MPRIS. Independent project; not affiliated with Omarchy, ScreenPlayer or music providers.

<!-- screenflow-gallery:start -->
![ScreenFlow on Omarchy — centered clock and cinematic music overlay](docs/screenshots/centered-clock.webp)

## Screenshots

| Classic layout | Sunset cover flow |
| :---: | :---: |
| [![Classic music rail](docs/screenshots/classic-layout.webp)](docs/screenshots/classic-layout.webp) | [![Sunset desktop](docs/screenshots/sunset-coverflow.webp)](docs/screenshots/sunset-coverflow.webp) |
| **Compact layout** | **Overlay above active applications** |
| [![Compact widgets](docs/screenshots/compact-layout.webp)](docs/screenshots/compact-layout.webp) | [![ScreenFlow above terminals](docs/screenshots/desktop-overlay.webp)](docs/screenshots/desktop-overlay.webp) |

*Screenshots show ScreenFlow in use. Wallpapers and album artwork belong to their respective rights holders and are not bundled with the plugin runtime.*
<!-- screenflow-gallery:end -->

## Status

Experimental 0.1.0 plugin. Uses the official overlay manifest and the existing Omarchy shell process; no second Quickshell instance is required. Tested on the developer's Omarchy installation; other versions and fresh installs need validation.

## Quick start

### 1. Install Sonora first

For the full ScreenFlow experience (music search, queue, lyrics and provider selection), install [Sonora](https://sonorahq.org/) before installing the plugin.

**[Download Sonora for Linux — official releases](https://github.com/sonorahq/sonora/releases/latest)** · [Source code](https://github.com/sonorahq/sonora)

On Omarchy / Arch Linux, install the prebuilt AUR package if Sonora is not already available:

```bash
if ! command -v sonora >/dev/null 2>&1; then
  yay -S --needed sonora-bin
fi
```

Launch Sonora and configure your preferred music provider. If using an AppImage instead, follow the optional Sonora configuration below.

### 2. Install ScreenFlow

Requires Omarchy with its shell plugin system, Python 3, python-pillow, curl, and optionally pipewire-pulse's compatible parec tool (typically libpulse). Install missing dependencies with your package manager. This private development repository requires GitHub authentication and access.

```bash
omarchy plugin add https://github.com/0PeterAdel/omarchy-screenflow.git --enable
```

### 3. Open ScreenFlow

```bash
omarchy-shell shell toggle io.github.0peteradel.screenflow
```

Sonora is optional for basic MPRIS control of external media players, but recommended for the integrated experience.

Add a free shortcut in your user Hyprland bindings, e.g.:
```lua
o.bind("SUPER + M", "ScreenFlow", "omarchy-shell shell toggle io.github.0peteradel.screenflow")
```
Do not duplicate an existing binding. Reload Hyprland. Disable with `omarchy plugin disable io.github.0peteradel.screenflow` and remove the user keybind if desired.

## Features

- Automatic MPRIS player discovery; play/pause, next, previous, seek and volume where supported.
- Perspective music rail, animated cover flow, album art cache and adaptive accents.
- Ctrl+E: edit widget positions and scale. Esc: dismiss. See KEYBOARD.md.
- Optional edge lighting, disabled by default. Samples the default speaker monitor locally, not the microphone; no audio is saved.
- Optional Sonora CLI integration for search, queue, lyrics and providers. Native MPRIS controls do not require Sonora.

## Optional Sonora

If you prefer an AppImage, download it from the [official Sonora releases](https://github.com/sonorahq/sonora/releases/latest), make it executable, and launch it. The plugin uses the sonora executable on PATH or a user-configured executable path. Write the absolute path to your trusted Sonora executable or extracted AppRun (one line) in `~/.config/screenflow/sonora-path`:

```bash
mkdir -p ~/.config/screenflow
printf '%s\n' '/absolute/path/to/sonora.AppImage' > ~/.config/screenflow/sonora-path
```

Replace the example path with the actual executable path. No binary, account, cookies or credentials are bundled. The original engine is GPL-3.0-or-later; see upstream source and notices. ScreenFlow is GPL-3.0.

## Optional Firefox queue bridge

Run `python3 ~/.config/omarchy/plugins/io.github.0peteradel.screenflow/setup-browser.py`, then load the browser-bridge/manifest.json from that folder using Firefox about:debugging > This Firefox > Load Temporary Add-on. Refresh YouTube Music. This unsigned extension is temporary. It reads visible YouTube Music queue metadata and accepts guarded row-selection messages through a local native host. It does not read cookies or transmit data to a server. Full live queue is not verified yet. MPRIS alone only guarantees current-track metadata.

## Frosted glass

The plugin has a translucent surface with namespace screenflow-glass. Real backdrop blur requires compositor blur enabled and a matching Hyprland layer rule. The plugin does not alter compositor settings automatically. Example for Lua-based Hyprland (review existing blur preferences):
```lua
hl.layer_rule({ match = { namespace = "^screenflow-glass$" }, blur = true, ignore_alpha = 0.05 })
```

## Privacy and limitations

No telemetry. Artwork requests go to the artwork host and are cached locally. Provider support varies by MPRIS capabilities and upstream Sonora authentication. No claim of full Spotify/Apple Music library access or true optical refraction. No third-party artwork, wallpaper, or proprietary source is bundled with the plugin runtime. Documentation screenshots depict third-party artwork and wallpapers.
