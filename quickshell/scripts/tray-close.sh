#!/usr/bin/env bash
# Asks the application behind a tray icon to quit (SIGTERM): tray-close.sh <StatusNotifierItem id>
# Used by modules/TrayMenu.qml for the applications whose own menu has no "Quit".
# Does nothing when several processes share the id, or for a Flatpak (the bus only sees its proxy).
id=$1
[ -n "$id" ] || exit 1
fail() { notify-send -a "Tray" "Can't close this application" "$1"; exit 1; }

pids=()
while read -r entry; do
    service=${entry%%/*}
    path=/${entry#*/}
    [[ $entry == */* ]] || path=/StatusNotifierItem
    [ "$(busctl --user --json=short get-property "$service" "$path" \
        org.kde.StatusNotifierItem Id 2>/dev/null | jq -r .data)" = "$id" ] || continue
    pids+=("$(busctl --user --json=short call org.freedesktop.DBus / org.freedesktop.DBus \
        GetConnectionUnixProcessID s "$service" 2>/dev/null | jq -r '.data[0]')")
done < <(busctl --user --json=short get-property org.kde.StatusNotifierWatcher \
    /StatusNotifierWatcher org.kde.StatusNotifierWatcher RegisteredStatusNotifierItems | jq -r '.data[]')

mapfile -t pids < <(printf '%s\n' "${pids[@]}" | grep -E '^[0-9]+$' | sort -u)
[ ${#pids[@]} -eq 1 ] || fail "${#pids[@]} processes match $id"
[ "$(cat "/proc/${pids[0]}/comm")" != xdg-dbus-proxy ] || fail "$id runs in a Flatpak"
kill -TERM "${pids[0]}"
