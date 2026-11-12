#! /usr/bin/env bash
# Blurs the noctalia wallpaper while a tiled window has focus or vicinae is open.

cache="$HOME/.cache/noctalia/blurred"
mkdir -p "$cache"

until current=$(noctalia msg wallpaper-get 2>/dev/null); do sleep 0.5; done
if [[ $current == "$cache"/* ]]; then
    sharp=$(cat "$cache/original")
else
    sharp=$current
fi

state=""
# niri sends no event when vicinae opens on an empty workspace, so a tick re-checks the layers too.
# ponytail: 0.3s poll, switch to a vicinae event hook if it ever exposes one.
{ niri msg -j event-stream & while sleep 0.3; do echo tick; done; } | while read -r _; do
    if niri msg -j layers | jq -e 'any(.[]; .namespace == "vicinae")' >/dev/null; then
        want=blur
    else
        want=$(niri msg -j focused-window | jq -r 'if . and (.is_floating | not) then "blur" else "sharp" end')
    fi
    [[ $want == "$state" ]] && continue
    state=$want

    # The user may have picked a new wallpaper since the last swap.
    current=$(noctalia msg wallpaper-get)
    [[ $current != "$cache"/* ]] && sharp=$current
    echo "$sharp" >"$cache/original"

    if [[ $want == blur ]]; then
        blurred="$cache/$(echo -n "$sharp" | md5sum | cut -d' ' -f1).png"
        [[ -f $blurred ]] || magick "$sharp" -resize 25% -blur 0x8 -fill black -colorize 30% -resize 400% "$blurred"
        noctalia msg wallpaper-set "$blurred"
    else
        noctalia msg wallpaper-set "$sharp"
    fi
done
