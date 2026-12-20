# ScreenFlow for Omarchy

**Turn your Linux desktop into a cinematic music experience.**

ScreenFlow is a native Omarchy music overlay with animated 3D album cards, floating frosted-glass widgets, adaptive colors and automatic media controls. Built with QML, Quickshell and MPRIS. Use your existing music player, or add Sonora for integrated browsing.

[![Validate ScreenFlow](https://github.com/0PeterAdel/omarchy-screenflow/actions/workflows/validate.yml/badge.svg)](https://github.com/0PeterAdel/omarchy-screenflow/actions/workflows/validate.yml) [![License: GPL-3.0](https://img.shields.io/badge/license-GPL--3.0-blue.svg)](LICENSE)

[Install](#quick-start--one-command-install) · [Screenshots](#screenshots) · [Compatibility](docs/compatibility.md) · [Contribute](CONTRIBUTING.md)

<!-- screenflow-gallery:start -->
## ScreenFlow in motion

[![ScreenFlow animated demo — click for HD video](docs/demo/screenflow.gif)](docs/demo/screenflow.mp4)

[Watch the live MP4 preview](docs/demo/screenflow.mp4) · [HD animated WebP](docs/demo/screenflow.webp) · Live ScreenFlow on Omarchy with YouTube Music playback, real album covers, music providers, suggested-track scrolling and Appearance controls. Recorded on an empty workspace; audio and system bar omitted. Third-party album art and wallpaper belong to their respective rights holders.

**Want this on your desktop?** [Install ScreenFlow](#quick-start--one-command-install) with one command.

## Screenshots

| Classic layout | Sunset cover flow |
| :---: | :---: |
| [![Classic music rail](docs/screenshots/classic-layout.webp)](docs/screenshots/classic-layout.webp) | [![Sunset desktop](docs/screenshots/sunset-coverflow.webp)](docs/screenshots/sunset-coverflow.webp) |
| **Flat cards · desktop wallpaper** | **Overlay above active applications** |
| [![Flat cards over desktop wallpaper](docs/screenshots/compact-layout.webp)](docs/screenshots/compact-layout.webp) | [![ScreenFlow above terminals](docs/screenshots/desktop-overlay.webp)](docs/screenshots/desktop-overlay.webp) |
| **Immersive mode · 3D CoverFlow** | **Immersive mode · flat cards** |
| [![Immersive mode with 3D CoverFlow](docs/screenshots/immersive-mode.webp)](docs/screenshots/immersive-mode.webp) | [![Full desktop with flat album cards](docs/screenshots/flat-coverflow-desktop.webp)](docs/screenshots/flat-coverflow-desktop.webp) |

*Screenshots show ScreenFlow in use. Wallpapers and album artwork belong to their respective rights holders and are not bundled with the plugin runtime.*
<!-- screenflow-gallery:end -->

## Status

Experimental 0.1.0 plugin. Uses the official overlay manifest and the existing Omarchy shell process; no second Quickshell instance is required. Tested on the developer's Omarchy installation; other versions and fresh installs need validation. See the [compatibility matrix](docs/compatibility.md).

## Quick start — one-command install

ScreenFlow's core MPRIS media controls work with compatible desktop applications and browser media sessions without a separate music engine. Sonora is optional for integrated search, queues and provider selection.

```bash
omarchy plugin add https://github.com/0PeterAdel/omarchy-screenflow.git --enable
```

Open the overlay:

```bash
omarchy-shell shell toggle io.github.0peteradel.screenflow
```

Start music in a compatible player or browser tab. Automatic mode follows the active MPRIS session. No additional setup script, browser extension or automatic package installation is required for basic media controls.

### Optional: Sonora for integrated music search and playback

**[Download Sonora for Linux — official releases](https://github.com/sonorahq/sonora/releases/latest)** · [Source code](https://github.com/sonorahq/sonora)

For the full experience, install Sonora if it is not already available:

```bash
if ! command -v sonora >/dev/null 2>&1; then
  yay -S --needed sonora-bin
fi
```

Launch Sonora and configure your preferred music provider. If using an AppImage, follow the optional Sonora configuration below.

### Dependencies

The native overlay uses Omarchy's existing Quickshell runtime and MPRIS. Python 3 and curl support the artwork cache and optional browser bridge. Pillow (python-pillow) is used for automatic album colors. The compatible parec utility (libpulse) enables optional audio-reactive edge lighting. These helpers do not install packages automatically.

Add a free shortcut in your user Hyprland bindings, e.g.:
```lua
o.bind("SUPER + M", "ScreenFlow", "omarchy-shell shell toggle io.github.0peteradel.screenflow")
```
Do not duplicate an existing binding. Reload Hyprland.

## Removal

```bash
omarchy plugin disable io.github.0peteradel.screenflow
omarchy plugin remove io.github.0peteradel.screenflow
```

Remove the optional user keybind or browser bridge registration if you added them. The plugin does not install system packages or modify compositor configuration automatically.

## Features

- **3D CoverFlow** is enabled by default. Turn it off in Appearance for three flat, evenly spaced album cards without perspective or overlap. Both modes retain card navigation and playback synchronization.

- Optional Immersive Mode in Appearance: softly blurred current album artwork, animated transitions and a color-adaptive spotlight. It only runs while the full overlay is open and does not change your wallpaper. Toggle from Appearance or press `Ctrl+I` with the overlay open. Disabled by default; requires QtQuick.Effects.

![Immersive Mode on Omarchy](docs/screenshots/immersive-mode.webp)


- Optional compact Mini Player in Appearance settings: shows current artwork, title, progress and transport controls while the full overlay is closed. Disabled by default.

![Mini Player on Omarchy](docs/screenshots/mini-player.webp)


- Automatic MPRIS player discovery; play/pause, next, previous, seek and volume where supported.
- Perspective music rail, animated cover flow, album art cache and adaptive accents.
- Ctrl+E: edit widget positions and scale. Esc: dismiss. See KEYBOARD.md.
- Optional audio-reactive edge lighting, disabled by default. Open Music sources → Appearance settings to toggle it, adjust strength, and cycle between screen edges, sidebar, cover flow, player, or all widgets. The setting is saved. Samples the default speaker monitor locally, not the microphone; no audio is saved. Screen edges mode uses a separate click-through desktop layer and continues while the music overlay is closed. Widget-only lighting stops when the overlay closes. All monitoring stops when playback pauses or lighting is disabled. Choose a screen lighting Style: Beat Orbit launches localized perimeter waves on detected bass onsets; Spectrum Bars shows 12 mirrored spectral probes; Spectral Aurora blends overlapping frequency-driven color gradients; Corner Bloom expands from the corners on bass hits. Styles and strength persist. No style relies on randomly generated motion. Wave speed adapts to recent onset intervals; this is not a full beat-grid or BPM estimator. Visibility over fullscreen applications depends on the compositor.
- Optional Sonora CLI integration for search, queue, lyrics and providers. Native MPRIS controls do not require Sonora.

## Optional Sonora

If you prefer an AppImage, download it from the [official Sonora releases](https://github.com/sonorahq/sonora/releases/latest), make it executable, and launch it. The plugin uses the sonora executable on PATH or a user-configured executable path. Write the absolute path to your trusted Sonora executable or extracted AppRun (one line) in `~/.config/screenflow/sonora-path`:

```bash
mkdir -p ~/.config/screenflow
printf '%s\n' '/absolute/path/to/sonora.AppImage' > ~/.config/screenflow/sonora-path
```

Replace the example path with the actual executable path. No binary, account, cookies or credentials are bundled. The original engine is GPL-3.0-or-later; see upstream source and notices. ScreenFlow is GPL-3.0.

### Sonora startup and reopening

Use **Music sources → Open Sonora** to open or reopen the optional player. ScreenFlow's `sonora-engine` launcher waits for a live Wayland socket before launching the GUI, including when a user service starts before Omarchy has imported the display environment. It fails with a diagnostic if the graphical session is still unavailable after approximately 30 seconds; CLI requests such as `--json current` remain immediate.

ScreenFlow does not install a systemd service. If you maintain your own Sonora user service, point its `ExecStart` at the installed plugin's `sonora-engine` launcher rather than launching the raw Sonora binary. Keep its restart policy and graphical-session lifecycle under your control. Avoid starting a second Sonora autostart entry.

If Sonora was already launched without a display before this update, reopening may still fail because the existing single instance has no window. Close that instance normally (or restart your own Sonora user service after the desktop is ready), then reopen it. ScreenFlow does not terminate running music players automatically.

## Optional Firefox queue bridge

Run `python3 ~/.config/omarchy/plugins/io.github.0peteradel.screenflow/setup-browser.py`, then load `browser-bridge/extension/manifest.json` from that folder using Firefox `about:debugging` → This Firefox → Load Temporary Add-on. Refresh YouTube Music. The bridge reads the visible player queue plus the active page’s playlist/album/mix context (ID, title, owner and track count when exposed), current track metadata, artwork, video IDs and durations. ScreenFlow shows the detected collection in the queue panel and includes available album/duration details on track rows. Queue rows are limited to items currently exposed by YouTube Music’s page; a virtualised playlist may not expose its entire library at once. The bridge accepts guarded row-selection messages through a local native host. It does not read cookies, access account credentials or transmit data to a server. MPRIS remains the playback fallback when the optional bridge is not installed.

## Frosted glass

The plugin has a translucent surface with namespace screenflow-glass. Real backdrop blur requires compositor blur enabled and a matching Hyprland layer rule. The plugin does not alter compositor settings automatically. Example for Lua-based Hyprland (review existing blur preferences):
```lua
hl.layer_rule({ match = { namespace = "^screenflow-glass$" }, blur = true, ignore_alpha = 0.05 })
```

## Privacy and limitations

No telemetry. Artwork requests go to the artwork host and are cached locally. Provider support varies by MPRIS capabilities and upstream Sonora authentication. No claim of full Spotify/Apple Music library access or true optical refraction. No third-party artwork, wallpaper, or proprietary source is bundled with the plugin runtime. Documentation screenshots depict third-party artwork and wallpapers.

### Audio lighting design references

ScreenFlow's lightweight original implementation is informed by [Vibe](https://github.com/TattvaOrg/vibe) (GPL-3.0; adaptive bass onset detection and perimeter lighting), [CAVA](https://github.com/karlstav/cava) (MIT; audio smoothing), and [LedFx](https://github.com/LedFx/LedFx) (GPL-3.0; Bands, Wavelength and Energy effects). No upstream source files or external visualizer engines are bundled.

### Favorites and provider library

The compact heart in the playback bar reflects Sonora's current favorite state. Clicking it uses Sonora's documented `like on/off` command and checks the track identity and resulting state. The feature is unavailable for generic external MPRIS players. Sonora's current-track CLI is not an atomic ID-addressed favorite endpoint; a track change during a command may prevent confirmation.

Selecting Sonora or a connected music service opens the library browser. Use Suggested, Playlists and Recent to browse existing suggested queue entries, saved playlists, and recent queue history without typing a search. The current playlist is prioritized if it appears in the saved library. The queue button toggles between this browser and the playing queue. Playlist playback links currently support YouTube Music and Spotify; unsupported or local IDs are omitted rather than guessed. This uses only Sonora's public CLI and does not fetch a provider's full personalized Home feed or maintain a separate listening history.

## Join the community

- [Share your desktop setup or compatibility results](https://github.com/0PeterAdel/omarchy-screenflow/issues/new?template=compatibility.yml).
- [Report a bug](https://github.com/0PeterAdel/omarchy-screenflow/issues/new?template=bug.yml) or browse [open issues](https://github.com/0PeterAdel/omarchy-screenflow/issues).
- [Contribute a fix](CONTRIBUTING.md) and help make ScreenFlow better for more music players.

If ScreenFlow makes your desktop feel more like yours, a star helps other Linux users discover the project.

*Independent project; not affiliated with Omarchy, ScreenPlayer or music providers.*
