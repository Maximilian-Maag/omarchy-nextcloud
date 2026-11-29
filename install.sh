#!/usr/bin/env bash
# install.sh — install the omarchy-nextcloud plugin on this machine.
#
# Usage:
#   bash install.sh           # interactive (asks about bar placement)
#   bash install.sh --yes     # non-interactive, place in right section

set -euo pipefail

PLUGIN_ID="maximilian-maag.nextcloud"
PLUGINS_DIR="$HOME/.config/omarchy/plugins"
DEST="$PLUGINS_DIR/$PLUGIN_ID"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SHELL_JSON="$HOME/.config/omarchy/shell.json"

ASSUME_YES=0
UNINSTALL=0
case "${1:-}" in
  --yes)       ASSUME_YES=1 ;;
  --uninstall) UNINSTALL=1 ;;
  --help|-h)
    echo "Usage: bash install.sh [--yes|--uninstall]"
    echo "  (no flag)   ask where the widget goes, then install"
    echo "  --yes       place it in the right section without asking"
    echo "  --uninstall remove the plugin and the two changes it made to your config"
    exit 0 ;;
esac

# ── helpers ────────────────────────────────────────────────────────────────────
info()    { echo "  [nextcloud] $*"; }
success() { echo "  [nextcloud] ✓ $*"; }
fail()    { echo "  [nextcloud] ✗ $*" >&2; exit 1; }

command -v omarchy >/dev/null 2>&1 || fail "omarchy not found — is this an Omarchy system?"
command -v python3 >/dev/null 2>&1 || fail "python3 not found"

AUTOSTART_DIR="$HOME/.config/autostart"
AUTOSTART_FILE="$AUTOSTART_DIR/Nextcloud.desktop"

warn() { echo "  [nextcloud] ! $*" >&2; }

# Remove only what this script added, and only when it is still ours: the plugin
# copy (identified by the id in its manifest), the widget's entries in shell.json,
# the tray suppression that exists because the widget replaced the SNI icon, and
# the autostart entry carrying our own Exec line. Anything else in those files is
# somebody's configuration and stays.
uninstall() {
  if [[ -f "$DEST/manifest.json" ]] && grep -q "\"id\": \"$PLUGIN_ID\"" "$DEST/manifest.json"; then
    omarchy plugin disable "$PLUGIN_ID" >/dev/null 2>&1 || true
    rm -rf "$DEST"
    success "removed $DEST"
  elif [[ -e "$DEST" ]]; then
    warn "$DEST is not this plugin — left alone."
  fi

  if [[ -f "$SHELL_JSON" ]]; then
    python3 - "$SHELL_JSON" "$PLUGIN_ID" << 'PYEOF'
import json, sys
path, plugin_id = sys.argv[1], sys.argv[2]
with open(path) as f:
    d = json.load(f)
changed = False
layout = d.get("bar", {}).get("layout", {})
for section, entries in list(layout.items()):
    kept = [e for e in entries if e.get("id") != plugin_id]
    if len(kept) != len(entries):
        layout[section] = kept
        changed = True
for entry in layout.get("right", []):
    # The install hid the client's SNI entry because the widget made it redundant;
    # with the widget gone the icon must come back.
    if entry.get("id") == "omarchy.tray" and "Nextcloud" in entry.get("hidden", []):
        entry["hidden"].remove("Nextcloud")
        if not entry["hidden"]:
            entry.pop("hidden")
        changed = True
plugins = d.get("plugins")
if isinstance(plugins, list):
    kept = [p for p in plugins if p.get("id") != plugin_id]
    if len(kept) != len(plugins):
        d["plugins"] = kept
        changed = True
if changed:
    with open(path, "w") as f:
        json.dump(d, f, indent=2)
        f.write("\n")
    print("  [nextcloud] took the widget out of shell.json")
else:
    print("  [nextcloud] shell.json had nothing of ours")
PYEOF
  fi

  if [[ -f "$AUTOSTART_FILE" ]] && grep -q "nextcloud --background" "$AUTOSTART_FILE"; then
    rm -f "$AUTOSTART_FILE"
    success "removed $AUTOSTART_FILE"
  fi

  echo ""
  success "Done. The Nextcloud client is untouched; run 'nextcloud --background &' yourself if you want it."
}

if (( UNINSTALL )); then
  uninstall
  exit 0
fi

# ── copy plugin files ──────────────────────────────────────────────────────────
info "Installing plugin to $DEST"
mkdir -p "$DEST"
cp "$SCRIPT_DIR/manifest.json"      "$DEST/"
cp "$SCRIPT_DIR/Panel.qml"         "$DEST/"
cp "$SCRIPT_DIR/Service.qml"       "$DEST/"
cp "$SCRIPT_DIR/NextcloudIcon.qml" "$DEST/"
success "Files copied."

# ── validate ──────────────────────────────────────────────────────────────────
info "Validating manifest…"
omarchy plugin validate "$DEST" && success "Manifest valid." || fail "Manifest validation failed."

# ── rescan so the shell knows about the new plugin ─────────────────────────────
omarchy-shell shell rescanPlugins 2>/dev/null || true

# ── enable in bar ─────────────────────────────────────────────────────────────
if (( ASSUME_YES )); then
  omarchy plugin enable "$PLUGIN_ID" right
  success "Plugin enabled in right bar section."
else
  echo ""
  echo "  Where would you like to place the Nextcloud widget in the bar?"
  echo "  [1] right (recommended, default)"
  echo "  [2] center"
  echo "  [3] left"
  echo "  [q] skip (enable manually later with: omarchy plugin enable $PLUGIN_ID)"
  echo ""
  read -rp "  Choice [1]: " choice
  case "${choice:-1}" in
    1|"") omarchy plugin enable "$PLUGIN_ID" right   && success "Enabled in right section." ;;
    2)    omarchy plugin enable "$PLUGIN_ID" center  && success "Enabled in center section." ;;
    3)    omarchy plugin enable "$PLUGIN_ID" left    && success "Enabled in left section." ;;
    q|Q)  info "Skipped. Run: omarchy plugin enable $PLUGIN_ID" ;;
    *)    omarchy plugin enable "$PLUGIN_ID" right   && success "Enabled in right section." ;;
  esac
fi

# ── suppress duplicate SNI tray icon ─────────────────────────────────────────
# The Nextcloud client registers a system-tray SNI entry. Our bar widget makes
# that redundant. We hide "Nextcloud" from the tray drawer so it doesn't appear
# twice. This adds "hidden": ["Nextcloud"] to the omarchy.tray entry in shell.json.
info "Suppressing duplicate Nextcloud tray icon…"
python3 - "$SHELL_JSON" << 'PYEOF'
import json, sys
path = sys.argv[1]
with open(path) as f:
    d = json.load(f)
right = d.get('bar', {}).get('layout', {}).get('right', [])
changed = False
for entry in right:
    if entry.get('id') == 'omarchy.tray':
        hidden = entry.get('hidden', [])
        if 'Nextcloud' not in hidden:
            hidden.append('Nextcloud')
            entry['hidden'] = hidden
            changed = True
        break
if changed:
    with open(path, 'w') as f:
        json.dump(d, f, indent=2)
        f.write('\n')
    print('Updated tray hidden list.')
else:
    print('Tray hidden list already configured.')
PYEOF
success "Tray SNI entry suppressed."

# ── autostart tweak ────────────────────────────────────────────────────────────
# Ensure Nextcloud starts silently at login with --background.
if [[ ! -f "$AUTOSTART_FILE" ]]; then
  info "Creating Nextcloud autostart entry…"
  mkdir -p "$AUTOSTART_DIR"
  cat > "$AUTOSTART_FILE" << 'DESKTOPEOF'
[Desktop Entry]
Name=Nextcloud
GenericName=File Synchronizer
Exec=env QT_QPA_PLATFORM=xcb /usr/bin/nextcloud --background
Terminal=false
Icon=Nextcloud
Categories=Network
Type=Application
StartupNotify=false
X-GNOME-Autostart-enabled=true
X-GNOME-Autostart-Delay=10
DESKTOPEOF
  success "Autostart entry created."
else
  if ! grep -q "\-\-background" "$AUTOSTART_FILE"; then
    sed -i 's|^Exec=.*nextcloud.*|Exec=env QT_QPA_PLATFORM=xcb /usr/bin/nextcloud --background|' "$AUTOSTART_FILE"
    success "Autostart entry updated (added --background)."
  else
    info "Autostart entry already present and correct."
  fi
fi

echo ""
success "Done! The Nextcloud widget is now in your bar."
info "Start the client now with: nextcloud --background &"
info "Or set up a server: nextcloud (opens the wizard)"
