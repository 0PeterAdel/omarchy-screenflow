# Compatibility

ScreenFlow is a native Omarchy shell overlay. It uses MPRIS for standard media controls; Sonora is optional for integrated music browsing. Compatibility depends on the player, its current media session, and the installed shell version.

| Configuration | Status | Notes |
| --- | --- | --- |
| Omarchy + Sonora | Development build tested on the maintainer's desktop | Playback, queue and CoverFlow synchronization exercised with real tracks. |
| Other MPRIS-compatible desktop players | Supported by design; individual players not yet validated | Play/pause, seek, track changes and volume depend on exposed MPRIS capabilities. |
| Browser MPRIS sessions | Supported by design; individual sessions not yet validated | Standard metadata and transport controls; a full queue is not guaranteed. |
| Firefox + optional YouTube Music queue bridge | Experimental | Temporary extension and local native host; full live queue not yet validated. |
| Standalone Hyprland / other Wayland desktops | Planned, not supported yet | Current plugin integrates with the Omarchy shell. |

## Quick verification

1. Install ScreenFlow using the [README](../README.md#quick-start--one-command-install).
2. Play audio in a compatible player, then open the overlay.
3. Verify that the title, artist, artwork and playback state agree with the player.
4. Browse the CoverFlow without starting another track. The selected card should stay in place.
5. Change tracks from your player; the center card should follow the current track when it appears in the queue.
6. Close and reopen ScreenFlow; it should return to the current track.
7. If you enable optional features, test them separately.

To help extend this matrix, [open a compatibility report](https://github.com/0PeterAdel/omarchy-screenflow/issues/new?template=compatibility.yml) with your shell version, player, results and optional screenshots. Remove personal information from screenshots and logs before posting.
