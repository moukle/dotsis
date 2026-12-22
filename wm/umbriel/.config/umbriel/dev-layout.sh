#!/bin/sh
# Rebuilds the dev1 and dev2 workspaces at login.
# Window rules in config.toml route each terminal by app-id and tab nvim with tuicr.

H=~/dev/hooklash

# Opens a ghostty with app-id com.mitchellh.ghostty.$1 in $2 running the rest of the args,
# then waits until Umbriel has mapped it so the next one lands after it.
term() {
    app=com.mitchellh.ghostty.$1
    dir=$2
    shift 2
    ghostty --gtk-single-instance=false --class="$app" --working-directory="$dir" -e zsh -ic "${*:+$*;} exec zsh" >/dev/null 2>&1 &
    for _ in $(seq 100); do
        umbriel windows | grep -qF "$app" && return
        sleep 0.1
    done
}

term dev2.nvim "$H" nvim
term dev2.tuicr "$H" tuicr
term dev2.claude "$H" claude
term dev2.dotsis ~/dotsis claude

term dev1.zellij "$H" zellij attach -c default
