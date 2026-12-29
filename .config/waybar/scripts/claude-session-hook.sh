#!/usr/bin/env bash
# Claude Code hook script — manages /tmp/claude-waybar-sessions.json
# Called by Claude Code hooks with action as $1: register, approval, running, error, remove
#
# Reads JSON from stdin (Claude hook payload) to get session_id, cwd, agent_type.
# Identifies tmux pane from $TMUX_PANE env var.
# Skips subagents entirely (no state update, no notify-send).
#
# All state updates run in a backgrounded subshell so we never block Claude.

STATE_FILE="/tmp/claude-waybar-sessions.json"
LOCK_FILE="/tmp/claude-waybar-sessions.lock"
ACTION="${1:-}"

# Read stdin immediately (must happen before backgrounding)
INPUT=$(cat)

# Check if subagent — skip entirely
AGENT_TYPE=$(echo "$INPUT" | jq -r '.agent_type // empty')
if [[ -n "$AGENT_TYPE" ]]; then
    exit 0
fi

SESSION_ID=$(echo "$INPUT" | jq -r '.session_id // empty')
CWD=$(echo "$INPUT" | jq -r '.cwd // empty')

if [[ -z "$SESSION_ID" ]]; then
    exit 0
fi

# Get tmux coordinates from environment
if [[ -n "${TMUX_PANE:-}" ]]; then
    PANE_INFO=$(tmux display-message -p -t "$TMUX_PANE" '#{session_name}:#{window_index}.#{pane_index}' 2>/dev/null || echo "")
    TMUX_SESSION=$(echo "$PANE_INFO" | cut -d: -f1)
    TMUX_WINDOW=$(echo "$PANE_INFO" | cut -d: -f2 | cut -d. -f1)
    TMUX_PANE_IDX=$(echo "$PANE_INFO" | cut -d. -f2)
else
    TMUX_SESSION=""
    TMUX_WINDOW=""
    TMUX_PANE_IDX=""
fi

# Ring the pane's tmux bell indicator for events that want the user's eyes.
# Writes directly to the per-pane @bell_stuck option — tmux's after-select-pane
# hook clears it when the user focuses the pane.
if [[ -n "${TMUX_PANE:-}" ]]; then
    case "$ACTION" in
        idle|approval|error)
            # Skip if user is already looking at this pane.
            VISIBLE=$(tmux display -pt "$TMUX_PANE" -p '#{pane_active}#{window_active}' 2>/dev/null)
            if [[ "$VISIBLE" != "11" ]]; then
                tmux set -pt "$TMUX_PANE" @bell_stuck 1 2>/dev/null
                tmux set -pt "$TMUX_PANE" window-style 'bg=#2a0f12' 2>/dev/null
                tmux set -pt "$TMUX_PANE" window-active-style 'bg=#2a0f12' 2>/dev/null
            fi
            ;;
    esac
fi

# On register (SessionStart), capture workspace via hyprctl activewindow
# and store it as a tmux env var. This is reliable because at SessionStart
# the ghostty window IS focused.
if [[ "$ACTION" == "register" && -n "$TMUX_SESSION" ]]; then
    WS=$(hyprctl activewindow -j 2>/dev/null | jq -r '.workspace.id // empty' || echo "")
    if [[ -n "$WS" ]]; then
        tmux set-environment -t "$TMUX_SESSION" CLAUDE_HYPR_WORKSPACE "$WS"
    fi
fi

# Run state update in background so we don't block Claude
(
    flock -w 5 200 || exit 1

    # Read or initialize state file
    if [[ -f "$STATE_FILE" ]]; then
        STATE=$(cat "$STATE_FILE")
    else
        STATE='{"sessions":[]}'
    fi

    case "$ACTION" in
        register|running)
            STATE=$(echo "$STATE" | jq --arg id "$SESSION_ID" \
                --arg status "running" \
                --arg cwd "$CWD" \
                --arg ts "$(date +%s)" \
                --arg tmux_session "$TMUX_SESSION" \
                --arg tmux_window "$TMUX_WINDOW" \
                --arg tmux_pane "$TMUX_PANE_IDX" \
                '
                .sessions |= (
                    if any(.id == $id) then
                        map(if .id == $id then
                            .status = $status | .cwd = $cwd | .timestamp = ($ts | tonumber) |
                            .tmux_session = $tmux_session | .tmux_window = $tmux_window | .tmux_pane = $tmux_pane
                        else . end)
                    else
                        . + [{
                            id: $id, status: $status, cwd: $cwd,
                            timestamp: ($ts | tonumber),
                            tmux_session: $tmux_session, tmux_window: $tmux_window, tmux_pane: $tmux_pane
                        }]
                    end
                )')
            ;;
        idle)
            STATE=$(echo "$STATE" | jq --arg id "$SESSION_ID" \
                --arg ts "$(date +%s)" \
                '
                .sessions |= map(
                    if .id == $id then .status = "idle" | .timestamp = ($ts | tonumber)
                    else . end
                )')
            ;;
        approval)
            STATE=$(echo "$STATE" | jq --arg id "$SESSION_ID" \
                --arg ts "$(date +%s)" \
                '
                .sessions |= map(
                    if .id == $id then .status = "approval" | .timestamp = ($ts | tonumber)
                    else . end
                )')
            #notify-send -t 3000 'Claude waiting for approval...'
            ;;
        error)
            STATE=$(echo "$STATE" | jq --arg id "$SESSION_ID" \
                --arg ts "$(date +%s)" \
                '
                .sessions |= map(
                    if .id == $id then .status = "error" | .timestamp = ($ts | tonumber)
                    else . end
                )')
            notify-send -t 3000 'Claude encountered an error'
            ;;
        remove)
            STATE=$(echo "$STATE" | jq --arg id "$SESSION_ID" \
                '.sessions |= map(select(.id != $id))')
            notify-send 'Claude session ended'
            ;;
        *)
            exit 0
            ;;
    esac

    echo "$STATE" > "$STATE_FILE"

) 200>"$LOCK_FILE" &
