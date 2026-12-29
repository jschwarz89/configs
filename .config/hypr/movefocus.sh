#!/bin/bash
# ctrl+hjkl navigation, tmux-free.
# $1 = hyprland direction: l / r / u / d
# $2 = "move" to skip nvim-detection and just move window focus (called by nvim
#      itself when its cursor is already at a split edge).
#
# Normal path: if nvim is focused, hand the key to it (nvim walks its own splits
# and calls back here with "move" at the edge). Otherwise move window focus.
#
# move_if_neighbor only moves when a window truly exists in that direction, so
# ctrl+j at the bottom of a side-by-side layout does nothing instead of Hyprland
# greedily jumping to the horizontally-adjacent window.
dir=$1
mode=$2

declare -A key=( [l]=h [r]=l [u]=k [d]=j )

move_if_neighbor() {
    local info ax ay aw ah addr visible exists
    info=$(hyprctl activewindow -j)
    read -r ax ay aw ah addr < <(jq -r '"\(.at[0]) \(.at[1]) \(.size[0]) \(.size[1]) \(.address)"' <<<"$info")

    # Workspaces currently on-screen: the active workspace of every monitor.
    # Coordinates are global across monitors, so a neighbor on another monitor
    # matches the same geometry test as one on this monitor.
    visible=$(hyprctl monitors -j | jq -c '[.[].activeWorkspace.id]')

    exists=$(hyprctl clients -j | jq -r \
        --argjson ax "$ax" --argjson ay "$ay" --argjson aw "$aw" --argjson ah "$ah" \
        --argjson visible "$visible" --arg self "$addr" --arg dir "$dir" '
        any(.[];
          (.workspace.id as $wid | $visible | index($wid)) != null and .address != $self and (.at[0] != null) and
          ((.at[0]) as $cx | (.at[1]) as $cy | (.size[0]) as $cw | (.size[1]) as $ch |
            if   $dir=="r" then ($cx >= $ax+$aw) and ($cy < $ay+$ah) and ($cy+$ch > $ay)
            elif $dir=="l" then ($cx+$cw <= $ax) and ($cy < $ay+$ah) and ($cy+$ch > $ay)
            elif $dir=="d" then ($cy >= $ay+$ah) and ($cx < $ax+$aw) and ($cx+$cw > $ax)
            elif $dir=="u" then ($cy+$ch <= $ay) and ($cx < $ax+$aw) and ($cx+$cw > $ax)
            else false end))')

    if [ "$exists" = "true" ]; then
        hyprctl dispatch "hl.dsp.focus({ direction = \"$dir\" })"
    fi
}

if [ "$mode" = "move" ]; then
    move_if_neighbor
    exit
fi

info=$(hyprctl activewindow -j)
class=$(jq -r '.class' <<<"$info")
title=$(jq -r '.title' <<<"$info")

if [ "$class" = "com.mitchellh.ghostty" ] && [[ "${title,,}" == "nvim "* ]]; then
    wtype -d 10 -M ctrl "${key[$dir]}" -d 10 -m ctrl
else
    move_if_neighbor
fi
