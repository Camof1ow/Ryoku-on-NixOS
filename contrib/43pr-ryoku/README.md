# 43PR look for Ryoku on NixOS

A small, reversible set of local customisations: the 43PR monochrome lock screen
as a qylock theme, the same look on the SDDM greeter, and the shell's built-in
`43pr` bar style and launcher.

The bar and launcher ship with the shell (ports of 43PR's `Bar.qml` and
`AppLauncher.qml`); this script only selects them. The lock and greeter themes
are new files in the [SddmComponents](https://doc.qt.io/qt-6/) greeter format so
they load in both the qylock host and `sddm-greeter`.

## Requirements

- Ryoku on NixOS with the `ryoku-shell`, `ryoku-hub` and `ryoku-sddm-theme-apply`
  binaries on `PATH`.
- JetBrainsMono NF installed system-wide (the themes reference it by name).
- The greeter step needs root; the rest runs as the desktop user.

## Usage

```bash
./install.sh              # qylock theme + 43PR bar + 43PR launcher
./install.sh --greeter    # also apply the theme to the SDDM login screen (sudo)
./install.sh --dry-run    # print the actions without changing anything
./install.sh --revert     # restore the bar, launcher and previous lock theme
```

The lock theme becomes active for the next `Super+L` or idle lock. The greeter
is used from the next logout or reboot.

The launcher is the shell's built-in `43pr` variant (`Super+Space`), a port of
43PR's `AppLauncher.qml`: prefix-ranked apps with recently launched first, `>`
runs a shell command, `Tab` switches to Ryoku's clipboard history (`Del` removes
an entry), and the card can be dragged (double-click recentres it). The Hyprland
opacity mode is not ported. The bar step also turns off the standalone bottom
dock; 43PR's bottom tab shows the open apps instead.

`install.sh` copies the current ryogami wallpaper into the theme directory as
`bg.jpg` when it can read it; otherwise the greeter and lock render on the plain
black background.

## Revert

`--revert` restores `~/.config/ryoku/shell.json` and
`~/.config/ryoku/launcher.json` from their `.bak-43pr` copies, sets the qylock
theme back to `material-you-dark` and removes the installed theme directory. The
greeter keeps the 43PR files until `sudo ryoku-sddm-theme-apply material-you-dark`
(or another theme) replaces them.

## Note

These files modify only user state (`~/.config`, `~/.local/share`) plus
`/var/lib/ryoku/sddm-theme` through `ryoku-sddm-theme-apply`. The bar and the
launcher ship with the shell, so the script only selects them.
