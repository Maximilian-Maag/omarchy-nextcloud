#!/bin/bash
# The theme contract the marketplace's compatibility check enforces.
#
# Qt 6.12 (Omarchy 4.5 / 4.6+) ships its own QtQuick.Color value type, which
# shadows a bare `Color` imported from qs.Commons: `Color.foreground` then
# resolves against that type instead of the palette, the cloud and the panel's
# dim state come out wrong, and the marketplace reports the plugin as
# qt612-unqualified-color. The fix is `import qs.Commons as Commons` plus
# `Commons.Color.*`; this keeps a copy-pasted bare lookup out of the repo.
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

fail=0
pass() { printf '  PASS %s\n' "$1"; }
notpass() { printf '  FAIL %s\n' "$1"; fail=1; }

# The palette keys the marketplace's checker knows about. A preceding `.` or word
# character means the lookup is already qualified (`Commons.Color.foreground`), so
# the pattern is anchored on a boundary that `Commons.` does not satisfy.
palette='(^|[^.A-Za-z0-9_$])Color\.(background|foreground|accent|selection|muted|urgent|bar|popups|menu|osd|lock|border|surface|text|bg|fg)([^A-Za-z0-9_]|$)'

qualified=0
withpalette=0
printf '=== QML theme tokens ===\n'
for file in "$ROOT"/*.qml; do
  name="$(basename "$file")"

  bare=$(grep -nE "$palette" "$file" || true)
  if [[ -n $bare ]]; then
    withpalette=$((withpalette + 1))
    notpass "$name has unqualified palette lookups:"
    printf '%s\n' "$bare" >&2
    continue
  fi

  # A file that asks for the palette through the alias must import it, or the
  # name resolves to nothing and the binding silently drops the colour.
  if grep -qF 'Commons.Color.' "$file"; then
    withpalette=$((withpalette + 1))
    qualified=$((qualified + 1))
    if ! grep -qF 'import qs.Commons as Commons' "$file"; then
      notpass "$name uses the Commons alias without importing it"
      continue
    fi
    pass "$name: every palette lookup is qualified for Qt 6.12"
  fi
done

# Both shipped QML files carry palette lookups, so a run that qualified none of
# them is a broken test, not a clean repository.
if (( withpalette >= 2 && qualified == withpalette )); then
  pass "$qualified of $withpalette QML files with palette lookups are qualified"
else
  notpass "expected every QML file with palette lookups to be qualified, got $qualified of $withpalette"
fi

exit "$fail"
