#!/usr/bin/env bash
# Waybar custom module script — outputs JSON for the Claude pill
# Polled every 1s by waybar. Reads /tmp/claude-waybar-sessions.json.

STATE_FILE="/tmp/claude-waybar-sessions.json"

if [[ ! -f "$STATE_FILE" ]]; then
    echo '{"text": "", "tooltip": ""}'
    exit 0
fi

STATE=$(cat "$STATE_FILE" 2>/dev/null)
# Fall back to empty state if file is empty or invalid JSON
if [[ -z "$STATE" ]] || ! echo "$STATE" | jq -e . > /dev/null 2>&1; then
    STATE='{"sessions":[]}'
fi

# Prune stale sessions
LOCK_FILE="/tmp/claude-waybar-sessions.lock"
# 1. Deduplicate by pane: keep only newest entry per tmux_session:tmux_window.tmux_pane
STATE=$(echo "$STATE" | jq '
    .sessions |= (group_by(.tmux_session + ":" + .tmux_window + "." + .tmux_pane)
    | map(sort_by(.timestamp) | last))')
# 2. Remove sessions whose pane no longer has a claude process
PRUNED=false
for SID in $(echo "$STATE" | jq -r '.sessions[].id'); do
    SESS=$(echo "$STATE" | jq -r --arg id "$SID" '.sessions[] | select(.id == $id) | .tmux_session')
    WIN=$(echo "$STATE" | jq -r --arg id "$SID" '.sessions[] | select(.id == $id) | .tmux_window')
    PANE=$(echo "$STATE" | jq -r --arg id "$SID" '.sessions[] | select(.id == $id) | .tmux_pane')
    PANE_PID=$(tmux display-message -p -t "${SESS}:${WIN}.${PANE}" '#{pane_pid}' 2>/dev/null || echo "")
    if [[ -z "$PANE_PID" ]] || ! pgrep -P "$PANE_PID" -f "claude" > /dev/null 2>&1; then
        STATE=$(echo "$STATE" | jq --arg id "$SID" '.sessions |= map(select(.id != $id))')
        PRUNED=true
    fi
done
if [[ "$PRUNED" == "true" ]] || [[ "$(cat "$STATE_FILE")" != "$STATE" ]]; then
    (flock -w 2 200 && echo "$STATE" > "$STATE_FILE") 200>"$LOCK_FILE"
fi

COUNT=$(echo "$STATE" | jq '.sessions | length')

if [[ "$COUNT" -eq 0 ]]; then
    echo '{"text": "", "tooltip": ""}'
    exit 0
fi

# Check if any session needs attention
ALERT_COUNT=$(echo "$STATE" | jq '[.sessions[] | select(.status == "approval" or .status == "error")] | length')

if [[ "$ALERT_COUNT" -gt 0 ]]; then
    echo "{\"text\": \"󰚩  ${COUNT} ●\", \"tooltip\": \"${ALERT_COUNT} session(s) need attention\", \"class\": \"alert\"}"
else
    echo "{\"text\": \"󰚩  ${COUNT}\", \"tooltip\": \"${COUNT} Claude session(s)\", \"class\": \"normal\"}"
fi
