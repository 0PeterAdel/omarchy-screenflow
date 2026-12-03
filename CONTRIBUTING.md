# Contributing to ScreenFlow

Thanks for helping make music on Linux desktops more enjoyable.

## Start here

- Read the [README](README.md) and [compatibility notes](docs/compatibility.md).
- Search existing issues before reporting a bug or suggesting a feature.
- For a compatibility report, include the Omarchy version, player, and what worked or failed. Screenshots are welcome, but redact private data.

## Development

Clone the repository and create a focused branch from `main`. Keep runtime changes separate from screenshots and documentation when possible.

Run the regression tests:

```sh
node --test tests/*.test.cjs
```

The tests use Node.js 22 in CI and exercise JavaScript helpers from the real QML source. They do not launch the QML interface or replace desktop smoke testing.

For UI changes, use a development checkout rather than overwriting an installed stable copy without a backup. Test on Omarchy with an active media session, including keyboard navigation, manual card browsing, track changes, and reopening the overlay. Include before/after screenshots where relevant.

## Pull requests

Describe the problem and the user-visible change, include a test plan and results, and identify any untested configurations. Avoid introducing unnecessary dependencies, automatic package installation, telemetry or provider credentials. Keep existing accessibility and layout behavior intact.

See [LICENSE](LICENSE) for licensing. By contributing, you agree to license contributions under the project's license.
