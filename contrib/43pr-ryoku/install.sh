#!/usr/bin/env bash
# 43PR look for Ryoku on NixOS: qylock theme, optional SDDM greeter, bar, launcher.
#
# Usage:
#   ./install.sh               # lock theme + 43PR bar + 43PR launcher
#   ./install.sh --greeter     # also apply the same theme to the SDDM greeter (sudo)
#   ./install.sh --dry-run     # print what would change
#   ./install.sh --revert      # restore the bar, launcher and previous lock theme
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SLUG="43pr"
THEMES_DIR="$HOME/.local/share/qylock/themes"
THEME_DIR="$THEMES_DIR/$SLUG"
CONFIG="$HOME/.config/ryoku/shell.json"
BACKUP="$CONFIG.bak-43pr"
QLOCK_CONFIG="$HOME/.config/qylock/theme"
LAUNCHER_CONFIG="$HOME/.config/ryoku/launcher.json"
LAUNCHER_BACKUP="$LAUNCHER_CONFIG.bak-43pr"

do_lock=1
do_bar=1
do_launcher=1
do_greeter=0
dry=0
revert=0

usage() {
    sed -n '2,9p' "$0" | sed 's/^# \{0,1\}//'
}

while [ $# -gt 0 ]; do
    case "$1" in
    --lock) do_lock=1 ;;
    --no-lock) do_lock=0 ;;
    --bar) do_bar=1 ;;
    --no-bar) do_bar=0 ;;
    --launcher) do_launcher=1 ;;
    --no-launcher) do_launcher=0 ;;
    --greeter) do_greeter=1 ;;
    --dry-run) dry=1 ;;
    --revert) revert=1 ;;
    -h | --help) usage; exit 0 ;;
    *) echo "43pr: unknown option: $1" >&2; usage; exit 2 ;;
    esac
    shift
done

run() {
    if [ "$dry" = 1 ]; then
        printf '  would: %s\n' "$*"
    else
        "$@"
    fi
}

write_file() { # path, content
    if [ "$dry" = 1 ]; then
        printf '  would: write %s\n' "$1"
    else
        printf '%s\n' "$2" >"$1"
    fi
}

wallpaper_path() {
    [ -r "$HOME/.cache/ryogami/outputs.json" ] || return 0
    jq -r 'if has("*") then .["*"] else (to_entries[0].value) end
           | select((.type // "static") == "static")
           | .path // empty' "$HOME/.cache/ryogami/outputs.json" 2>/dev/null \
        | sed "s|^~|$HOME|" | head -n1
}

install_lock() {
    echo "lock theme -> $THEME_DIR"
    run install -d -m 0755 "$THEME_DIR"
    run cp "$DIR/theme/Main.qml" "$THEME_DIR/Main.qml"
    run cp "$DIR/theme/metadata.desktop" "$THEME_DIR/metadata.desktop"
    run cp "$DIR/theme/theme.conf" "$THEME_DIR/theme.conf"

    local wp
    wp="$(wallpaper_path || true)"
    if [ -n "$wp" ] && [ -r "$wp" ]; then
        run cp "$wp" "$THEME_DIR/bg.jpg"
    else
        echo "  no readable ryogami wallpaper; the greeter background stays plain" >&2
    fi

    run install -d -m 0755 "$(dirname "$QLOCK_CONFIG")"
    write_file "$QLOCK_CONFIG" "$SLUG"
}

# The bar is the shell's built-in `43pr` style; this selects it and turns off
# the standalone bottom dock, which would sit under 43PR's bottom tab.
install_bar() {
    echo "bar -> $SLUG"
    if [ ! -f "$BACKUP" ]; then
        run cp "$CONFIG" "$BACKUP"
    fi
    local tmp
    tmp="$(mktemp)"
    jq '.dock.enabled = false' "$CONFIG" >"$tmp"
    run mv "$tmp" "$CONFIG"
    run ryoku-shell barstyle "$SLUG"
}

install_greeter() {
    echo "SDDM greeter -> $SLUG (sudo)"
    run sudo ryoku-sddm-theme-apply "$SLUG"
}

# The launcher is built into the shell (variants/43pr); this only selects it.
# The shell watches launcher.json, so no restart is needed.
install_launcher() {
    echo "launcher -> $SLUG"
    if [ -f "$LAUNCHER_CONFIG" ]; then
        [ -f "$LAUNCHER_BACKUP" ] || run cp "$LAUNCHER_CONFIG" "$LAUNCHER_BACKUP"
        local tmp
        tmp="$(mktemp)"
        jq --arg v "$SLUG" '.variant = $v' "$LAUNCHER_CONFIG" >"$tmp"
        run mv "$tmp" "$LAUNCHER_CONFIG"
    else
        write_file "$LAUNCHER_CONFIG" "{\"variant\": \"$SLUG\"}"
    fi
}

revert_all() {
    echo "reverting"
    if [ -f "$BACKUP" ]; then
        run cp "$BACKUP" "$CONFIG"
        run systemctl --user restart ryoku-shell.service
    else
        echo "  no bar backup at $BACKUP" >&2
    fi
    if [ -f "$LAUNCHER_BACKUP" ]; then
        run cp "$LAUNCHER_BACKUP" "$LAUNCHER_CONFIG"
    else
        echo "  no launcher backup at $LAUNCHER_BACKUP" >&2
    fi
    write_file "$QLOCK_CONFIG" "material-you-dark"
    run rm -rf "$THEME_DIR"
    echo "  greeter: run 'sudo ryoku-sddm-theme-apply material-you-dark' to restore it too" >&2
}

if [ "$revert" = 1 ]; then
    revert_all
    exit 0
fi

[ "$do_lock" = 1 ] && install_lock
[ "$do_bar" = 1 ] && install_bar
[ "$do_launcher" = 1 ] && install_launcher
[ "$do_greeter" = 1 ] && install_greeter
echo "done"
