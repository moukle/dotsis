#!/bin/sh
# Mod+J/K like niri: switch tabs inside a tab group, move focus up/down elsewhere.
# Usage: focus-vertical.sh down|up

if umbriel focused-window --json | jq -e '.tabbed' >/dev/null; then
    [ "$1" = down ] && exec umbriel msg column-focus-tab-next
    exec umbriel msg column-focus-tab-previous
fi
exec umbriel msg window-focus-"$1"
