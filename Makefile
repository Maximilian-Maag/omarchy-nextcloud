# omarchy-nextcloud — canonical entry points.
# `make check` is the gate: the QML theme contract the marketplace's compatibility
# check enforces. Qt 6.12 (Omarchy 4.5 / 4.6+) adds a QtQuick.Color value type that
# shadows a bare `Color` imported from qs.Commons, so every palette lookup has to go
# through the `Commons` alias or the icon and the panel render in the wrong colour.
.PHONY: check test

check:
	@bash tests/qml_theme.sh

test: check
