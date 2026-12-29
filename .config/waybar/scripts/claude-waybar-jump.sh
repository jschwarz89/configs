#!/usr/bin/env bash
# Receives a wofi selection line, parses it, and jumps to the workspace + tmux pane.
# Input format: "[WS] session:window.pane — dirname [status]"

set -euo pipefail

SELECTED="${1:-}"
[[ -z "$SELECTED" ]] && exit 0

# Parse: [WS] session:window.pane — dirname [status]
WS=$(echo "$SELECTED" | grep -oP '^\[\K[^\]]+')
TMUX_TARGET=$(echo "$SELECTED" | grep -oP '\] \K[^ ]+')

if [[ -z "$WS" || "$WS" == "?" || -z "$TMUX_TARGET" ]]; then
    exit 1
fi

# Parse tmux target: session:window.pane
TMUX_SESS=$(echo "$TMUX_TARGET" | cut -d: -f1)
TMUX_WIN_PANE=$(echo "$TMUX_TARGET" | cut -d: -f2)

# Focus the tmux window and pane first
tmux select-window -t "${TMUX_SESS}:${TMUX_WIN_PANE%%.*}" 2>/dev/null || true
tmux select-pane -t "${TMUX_SESS}:${TMUX_WIN_PANE}" 2>/dev/null || true

# Find the ghostty window on the target workspace and focus it by address
ADDR=$(hyprctl clients -j 2>/dev/null | jq -r --argjson ws "$WS" \
    '[.[] | select(.class | test("ghostty"; "i")) | select(.workspace.id == $ws)] | .[0].address // empty')

if [[ -n "$ADDR" ]]; then
    hyprctl dispatch "hl.dsp.focus({ window = \"address:${ADDR}\" })" 2>/dev/null
else
    hyprctl dispatch "hl.dsp.focus({ workspace = \"$WS\" })" 2>/dev/null
fi
