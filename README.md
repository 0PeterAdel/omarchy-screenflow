# ScreenFlow for Omarchy

A native, cinematic music overlay for the Omarchy shell. Built with QML, Quickshell and MPRIS. Independent project; not affiliated with Omarchy, ScreenPlayer or music providers.

## Status

Experimental 0.1.0 plugin. Uses the official overlay manifest and the existing Omarchy shell process; no second Quickshell instance is required. Tested on the developer's Omarchy installation; other versions and fresh installs need validation.

## Install

Requires Omarchy with its shell plugin system, Python 3, python-pillow, curl, and optionally pipewire-pulse's compatible parec tool (typically libpulse). For this private development repository, GitHub authentication and access are required.

```sh
omarchy plugin add https://github.com/0PeterAdel/omarchy-screenflow.git --enable
omarchy-shell shell toggle io.github.0peteradel.screenflow
```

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

Install Sonora separately from https://github.com/sonorahq/sonora/releases and launch it. The plugin uses the sonora executable on PATH or a user-configured executable path. Write the absolute path to your trusted Sonora executable or extracted AppRun (one line) in `~/.config/screenflow/sonora-path`. No binary, account, cookies or credentials are bundled. The original engine is GPL-3.0-or-later; see upstream source and notices. ScreenFlow is GPL-3.0.

## Optional Firefox queue bridge

Run `python3 ~/.config/omarchy/plugins/io.github.0peteradel.screenflow/setup-browser.py`, then load the browser-bridge/manifest.json from that folder using Firefox about:debugging > This Firefox > Load Temporary Add-on. Refresh YouTube Music. This unsigned extension is temporary. It reads visible YouTube Music queue metadata and accepts guarded row-selection messages through a local native host. It does not read cookies or transmit data to a server. Full live queue is not verified yet. MPRIS alone only guarantees current-track metadata.

## Frosted glass

The plugin has a translucent surface with namespace screenflow-glass. Real backdrop blur requires compositor blur enabled and a matching Hyprland layer rule. The plugin does not alter compositor settings automatically. Example for Lua-based Hyprland (review existing blur preferences):
```lua
hl.layer_rule({ match = { namespace = "^screenflow-glass$" }, blur = true, ignore_alpha = 0.05 })
```

## Privacy and limitations

No telemetry. Artwork requests go to the artwork host and are cached locally. Provider support varies by MPRIS capabilities and upstream Sonora authentication. No claim of full Spotify/Apple Music library access or true optical refraction. No third-party artwork, wallpaper, or proprietary source is included.
