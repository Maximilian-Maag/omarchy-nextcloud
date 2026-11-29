# omarchy-nextcloud

An [Omarchy](https://omarchy.org/) shell plugin that integrates the Nextcloud
desktop client into the Hyprland bar.

| Field | Value |
|-------|-------|
| Plugin id | `maximilian-maag.nextcloud` |
| Kind | `bar-widget` — entry point `Panel.qml` |
| Licence | MIT |
| Requires | Omarchy with Quickshell ≥ 0.3.1, and the `nextcloud-client` package |

Check it before installing (the same schema checks the shell runs at load time):

```bash
omarchy plugin validate .
```

## What it does

- Shows a **cloud icon** in the bar that reflects your sync state in real time
  - Spinning while syncing
  - Dimmed / red on error
  - Green dot when up to date
- **Click** to open a panel with status details, the sync folder path, and
  quick-launch buttons
- **Right-click** to open the Nextcloud window directly
- **Suppresses the duplicate system-tray SNI entry** — no more redundant
  Nextcloud icon in the tray drawer

## Requirements

- [Omarchy](https://omarchy.org/) with Quickshell ≥ 0.3.1
- `nextcloud-client` package installed  
  (`omarchy pkg add nextcloud-client` or `pacman -S nextcloud-client`)

## Installation

### From git (recommended)

The bar widget is the whole plugin, so the plugin manager installs it without
an install script:

```bash
omarchy plugin add https://github.com/Maximilian-Maag/omarchy-nextcloud.git --enable
```

### Manual

```bash
git clone https://github.com/Maximilian-Maag/omarchy-nextcloud.git
bash omarchy-nextcloud/install.sh
```

### After installing

Start the Nextcloud daemon if it isn't running yet:

```bash
nextcloud --background &
```

If you haven't configured a server yet, click the bar icon (or run
`nextcloud`) to open the setup wizard.

## Suppress the SNI tray icon (optional)

The plugin automatically suppresses the Nextcloud entry from the system tray
drawer when the Nextcloud widget is present in the bar — exactly the same way
Omarchy handles Dropbox. No extra configuration needed.

## Uninstall

```bash
omarchy plugin remove maximilian-maag.nextcloud
```

If you installed it by hand, `install.sh --uninstall` reverses that too: the
plugin copy (only when its manifest is this plugin's), the widget's entries in
`shell.json`, the tray-suppression entry that existed because the widget replaced
the client's SNI icon, and the autostart entry carrying this script's own `Exec`
line. The Nextcloud client itself is untouched.

## Licence

MIT — see [LICENSE](LICENSE).
