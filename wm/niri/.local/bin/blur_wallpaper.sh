#! /usr/bin/env bash
# Blurs the noctalia wallpaper while a tiled window has focus or vicinae is open.
# The blurred copy shows on an awww layer above noctalia's wallpaper, so noctalia never
# sees a wallpaper change and never re-runs its theme templates (which reload ghostty).

cache="$HOME/.cache/noctalia/blurred"
mkdir -p "$cache"

awww-daemon --layer bottom --namespace blur &
until awww query --namespace blur >/dev/null 2>&1; do sleep 0.2; done
until noctalia msg wallpaper-get >/dev/null 2>&1; do sleep 0.5; done

if [[ $XDG_CURRENT_DESKTOP == umbriel ]]; then
    events() { umbriel subscribe windows,workspaces,layers; }
    layers() { umbriel layers --json; }
    focused_tiled() { umbriel focused-window --json 2>/dev/null | jq -e '.floating == false' >/dev/null; }
else
    # niri sends no event when vicinae opens on an empty workspace, so a tick re-checks the layers too.
    # ponytail: 0.3s poll, switch to a vicinae event hook if it ever exposes one.
    events() { niri msg -j event-stream & while sleep 0.3; do echo tick; done; }
    layers() { niri msg -j layers; }
    focused_tiled() { niri msg -j focused-window | jq -e '. and (.is_floating | not)' >/dev/null; }
fi

state=""
events | while read -r _; do
    if layers | jq -e 'any(.[]; .namespace == "vicinae")' >/dev/null || focused_tiled; then
        want=blur
    else
        want=sharp
    fi
    [[ $want == "$state" ]] && continue
    state=$want

    if [[ $want == blur ]]; then
        sharp=$(noctalia msg wallpaper-get)
        blurred="$cache/$(echo -n "$sharp" | md5sum | cut -d' ' -f1).png"
        [[ -f $blurred ]] || magick "$sharp" -resize 25% -blur 0x8 -fill black -colorize 30% -resize 400% "$blurred"
        awww img --namespace blur --transition-type none "$blurred"
    else
        awww clear --namespace blur 00000000
    fi
done
