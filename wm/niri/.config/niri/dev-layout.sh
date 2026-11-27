#!/bin/sh
# Rebuilds the dev1 and dev2 workspaces at login.
# Window rules in config.kdl route each terminal to its workspace by app-id.

H=~/dev/hooklash

# Opens a ghostty with app-id com.mitchellh.ghostty.$1 in $2 running the rest of the args.
# Prints its window id once niri has mapped it.
term() {
    app=com.mitchellh.ghostty.$1
    dir=$2
    shift 2
    ghostty --gtk-single-instance=false --class="$app" --working-directory="$dir" -e zsh -ic "${*:+$*;} exec zsh" >/dev/null 2>&1 &
    for _ in $(seq 100); do
        id=$(niri msg -j windows | jq -r --arg a "$app" '.[] | select(.app_id == $a) | .id')
        [ -n "$id" ] && echo "$id" && return
        sleep 0.1
    done
}

# Background windows open right after the first column, so dev2 spawns in reverse.
term dev2.dotsis ~/dotsis claude >/dev/null
term dev2.claude "$H" claude >/dev/null
tuicr=$(term dev2.tuicr "$H" tuicr)
term dev2.nvim "$H" nvim >/dev/null
niri msg action consume-or-expel-window-left --id "$tuicr"

term dev1.zellij "$H" zellij attach -c default >/dev/null
