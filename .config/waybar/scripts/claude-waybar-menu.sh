#!/usr/bin/env bash
# Spawns wofi dmenu with Claude sessions list. Selection triggers jump.

STATE_FILE="/tmp/claude-waybar-sessions.json"
JUMP_SCRIPT="$HOME/.config/waybar/scripts/claude-waybar-jump.sh"
WOFI_STYLE="$HOME/.config/wofi/claude-sessions.css"

if [[ ! -f "$STATE_FILE" ]]; then
    exit 0
fi

STATE=$(cat "$STATE_FILE" 2>/dev/null || echo '{"sessions":[]}')
COUNT=$(echo "$STATE" | jq '.sessions | length')

if [[ "$COUNT" -eq 0 ]]; then
    exit 0
fi

# Build menu entries: resolve workspace at display time
# Format: "WS:N SESSION:WIN.PANE — dirname [status]"
MENU=""
while IFS= read -r line; do
    TMUX_SESS=$(echo "$line" | jq -r '.tmux_session')
    TMUX_WIN=$(echo "$line" | jq -r '.tmux_window')
    TMUX_PANE=$(echo "$line" | jq -r '.tmux_pane')
    STATUS=$(echo "$line" | jq -r '.status')
    CWD=$(echo "$line" | jq -r '.cwd')
    SID=$(echo "$line" | jq -r '.id')
    DIRNAME=$(basename "$CWD")

    # Read workspace from tmux env (set at SessionStart by hook)
    WS=$(tmux show-environment -t "$TMUX_SESS" CLAUDE_HYPR_WORKSPACE 2>/dev/null | cut -d= -f2)
    [[ -z "$WS" ]] && WS="?"

    # Status indicator
    case "$STATUS" in
        running)  STATUS_TAG="running" ;;
        idle)     STATUS_TAG="idle" ;;
        approval) STATUS_TAG="approval" ;;
        error)    STATUS_TAG="error" ;;
        *)        STATUS_TAG="$STATUS" ;;
    esac

    # Color code: white=idle, green=running, red=error/approval
    DISPLAY_TEXT="[${WS}] ${TMUX_SESS}:${TMUX_WIN}.${TMUX_PANE} — ${DIRNAME} [${STATUS_TAG}]"
    case "$STATUS" in
        running)    DISPLAY="<span color='#c3e88d'>${DISPLAY_TEXT}</span>" ;;
        approval|error) DISPLAY="<span color='#f07178'>${DISPLAY_TEXT}</span>" ;;
        *)          DISPLAY="$DISPLAY_TEXT" ;;
    esac

    if [[ -n "$MENU" ]]; then
        MENU="${MENU}\n${DISPLAY}"
    else
        MENU="${DISPLAY}"
    fi
done < <(echo "$STATE" | jq -c '.sessions[]')

WOFI_WIDTH=400
POSITION_ARGS=""
if [[ "${1:-}" == "center" ]]; then
    POSITION_ARGS="--location 0"
else
    # Position wofi under the cursor, relative to the active monitor
    CURSOR_POS=$(hyprctl cursorpos -j)
    CURSOR_X=$(echo "$CURSOR_POS" | jq '.x')
    ACTIVE_MON=$(hyprctl activeworkspace -j | jq -r '.monitor')
    MON_X=$(hyprctl monitors -j | jq -r --arg mon "$ACTIVE_MON" '.[] | select(.name == $mon) | .x')
    XOFF=$((CURSOR_X - MON_X - WOFI_WIDTH / 2))
    [[ "$XOFF" -lt 0 ]] && XOFF=0
    POSITION_ARGS="--location 1 --yoffset 8 --xoffset $XOFF"
fi

# Launch wofi
SELECTED=$(echo -e "$MENU" | wofi --dmenu --style "$WOFI_STYLE" \
    --width "$WOFI_WIDTH" --height 200 \
    $POSITION_ARGS \
    --cache-file /dev/null \
    --allow-markup \
    --prompt "Claude Sessions" 2>/dev/null)

if [[ -n "$SELECTED" ]]; then
    "$JUMP_SCRIPT" "$SELECTED"
fi
