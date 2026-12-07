# 43PR look for Ryoku on NixOS

A small, reversible set of local customisations: the 43PR monochrome lock screen
as a qylock theme, the same look on the SDDM greeter, and a four-rail `sumi` bar
layout.

This is not a port of the 43PR shell. The bar is Ryoku's built-in `sumi` style
configured through `frameBars`; the lock and greeter themes are new files in the
[SddmComponents](https://doc.qt.io/qt-6/) greeter format so they load in both the
qylock host and `sddm-greeter`.

## Requirements

- Ryoku on NixOS with the `ryoku-shell`, `ryoku-hub` and `ryoku-sddm-theme-apply`
  binaries on `PATH`.
- JetBrainsMono NF installed system-wide (the themes reference it by name).
- The greeter step needs root; the rest runs as the desktop user.

## Usage

```bash
./install.sh              # qylock theme + sumi bar layout
./install.sh --greeter    # also apply the theme to the SDDM login screen (sudo)
./install.sh --dry-run    # print the actions without changing anything
./install.sh --revert     # restore the bar config and the previous lock theme
```

The lock theme becomes active for the next `Super+L` or idle lock. The greeter
is used from the next logout or reboot.

`install.sh` copies the current ryogami wallpaper into the theme directory as
`bg.jpg` when it can read it; otherwise the greeter and lock render on the plain
black background.

## Revert

`--revert` restores `~/.config/ryoku/shell.json` from
`~/.config/ryoku/shell.json.bak-43pr`, sets the qylock theme back to
`material-you-dark` and removes the installed theme directory. The greeter keeps
the 43PR files until `sudo ryoku-sddm-theme-apply material-you-dark` (or another
theme) replaces them.

## Note

These files modify only user state (`~/.config`, `~/.local/share`) plus
`/var/lib/ryoku/sddm-theme` through `ryoku-sddm-theme-apply`. No shell QML files
are patched, so Ryoku updates do not overwrite anything installed here.
