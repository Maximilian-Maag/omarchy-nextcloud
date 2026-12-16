# Changelog

All notable changes to omarchy-nextcloud are documented here.
The format follows Keep a Changelog; versions are `MAJOR.MINOR.PATCH`.

## [1.1.1]

### Fixed
- The cloud and the panel read the palette through `Commons.Color.*`: Qt 6.12's own
  `QtQuick.Color` type shadowed the bare `Color` name, so the icon tint and the
  dim/urgent states resolved against the wrong type and the marketplace flagged the
  plugin as `qt612-unqualified-color` twice (#6).

### Added
- `make check` runs `tests/qml_theme.sh`, the gate for that contract (#6).

## [1.1.0]

### Added
- `LICENSE` (MIT), the root licence file the plugin marketplace requires.

### Changed
- `barWidget.description` says what the widget does rather than repeating the
  display name, which is what the marketplace card shows.
- The README documents the plugin id and kind, the dependency, removal, and the
  `omarchy plugin validate` check.
