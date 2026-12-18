#!/usr/bin/env bash
# Usage: tmux-state.sh <working|waiting|done|clear>
# Called by Claude Code hooks (see ~/.claude/settings.json). Sets the tmux
# window option @cc on the window holding this Claude pane:
#   ⚙ working   ● needs me   ✓ done   (empty) no Claude / session ended
# Which Notification types count as "waiting" vs "done" is decided by the
# hook matchers in settings.json, not here.
# Must never fail or block Claude: every path exits 0.

cat >/dev/null 2>&1 # drain the JSON payload on stdin

[ -n "${TMUX:-}" ] && [ -n "${TMUX_PANE:-}" ] || exit 0

case "${1:-}" in
  working) mark='⚙' ;;
  waiting) mark='●' ;;
  done)    mark='✓' ;;
  clear)   mark='' ;;
  *) exit 0 ;;
esac

# Only mark the pane if this Claude actually runs inside it. Background
# (`claude --bg`) workers can inherit TMUX_PANE from the pane that dispatched
# them; walk up from our parent and require the pane's shell as an ancestor.
pane_pid=$(tmux display-message -p -t "$TMUX_PANE" '#{pane_pid}' 2>/dev/null) || exit 0
[ -n "$pane_pid" ] || exit 0
pid=$PPID
for _ in 1 2 3 4 5 6 7 8 9 10; do
  [ "$pid" = "$pane_pid" ] && break
  pid=$(ps -o ppid= -p "$pid" 2>/dev/null | tr -d ' ')
  case "$pid" in ''|0|1) exit 0 ;; esac
done
[ "$pid" = "$pane_pid" ] || exit 0

if [ -n "$mark" ]; then
  tmux set-option -w -t "$TMUX_PANE" @cc "$mark" 2>/dev/null
else
  tmux set-option -w -u -t "$TMUX_PANE" @cc 2>/dev/null
fi
exit 0
