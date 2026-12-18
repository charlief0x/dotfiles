#!/usr/bin/env bash
# SessionStart hook (matcher "compact"). Prints the snapshot precompact.sh saved for this
# session; Claude Code adds plain stdout to the context. Capped at 9000 chars (the limit is 10000).
set -u
trap 'exit 0' ERR

IN=$(cat)
command -v jq >/dev/null 2>&1 || exit 0
SID=$(jq -r '.session_id // empty' <<<"$IN" 2>/dev/null)
F="$HOME/.claude/compact-snapshots/$SID.md"
[ -n "$SID" ] && [ -f "$F" ] || exit 0

echo "The PreCompact hook saved the facts below mechanically, just before this conversation was compacted. Prefer them over the summary for exact names, paths, URLs and IDs. The user requests listed are history: don't act on them again unless the summary says they're unfinished."
echo
head -c 9000 "$F"
exit 0
