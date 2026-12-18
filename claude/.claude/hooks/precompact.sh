#!/usr/bin/env bash
# PreCompact hook. Two jobs:
#  1. Save a mechanical snapshot of facts summaries tend to blur to
#     ~/.claude/compact-snapshots/<session_id>.md (restored by sessionstart-compact.sh).
#  2. Print instructions on stdout; Claude Code adds them to the compaction summary prompt.
# It must never exit non-zero: exit 2 would block compaction.
set -u
trap 'exit 0' ERR
umask 077

instructions() {
  cat <<'EOF'
When writing this summary, keep these verbatim instead of paraphrasing: branch names, commit SHAs, PR and issue URLs and numbers, ticket and case IDs, absolute file paths, exact commands that worked, and account or resource IDs.
Keep a list of: questions asked to the user that are still unanswered, offers the user hasn't accepted or declined, things the user declined or said not to do, and the next unfinished step.
Keep each decision together with its reason.
EOF
}

IN=$(cat)
if ! command -v jq >/dev/null 2>&1; then instructions; exit 0; fi

DIR="$HOME/.claude/compact-snapshots"
mkdir -p "$DIR" && chmod 700 "$DIR"

SID=$(jq -r '.session_id // empty' <<<"$IN" 2>/dev/null)
TP=$(jq -r '.transcript_path // empty' <<<"$IN" 2>/dev/null)
CWD=$(jq -r '.cwd // empty' <<<"$IN" 2>/dev/null)
TRIG=$(jq -r '.trigger // "unknown"' <<<"$IN" 2>/dev/null)
[ -n "$SID" ] || SID=unknown
[ -n "$CWD" ] || CWD=$PWD
OUT="$DIR/$SID.md"

{
  echo "# Pre-compaction snapshot"
  echo "- Taken: $(date '+%Y-%m-%d %H:%M %Z'), trigger: $TRIG"
  echo "- Working directory: $CWD"
  if git -C "$CWD" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    echo "- Git branch: $(git -C "$CWD" branch --show-current 2>/dev/null)"
    echo "- Last commit: $(git -C "$CWD" log -1 --format='%h %s' 2>/dev/null)"
    echo "- Uncommitted tracked changes: $(git -C "$CWD" status --porcelain --untracked-files=no 2>/dev/null | wc -l | tr -d ' ') files"
  fi
  if [ -f "$TP" ]; then
    PRS=$(jq -r 'select(.type=="pr-link") | .prUrl // empty' "$TP" 2>/dev/null | awk '!s[$0]++')
    if [ -n "$PRS" ]; then echo; echo "## Pull requests in this session"; sed 's/^/- /' <<<"$PRS"; fi

    FILES=$(jq -r 'select(.type=="assistant") | .message.content[]? | select(.type=="tool_use" and (.name=="Edit" or .name=="Write" or .name=="NotebookEdit")) | .input.file_path // .input.notebook_path // empty' "$TP" 2>/dev/null | awk '!s[$0]++' | tail -20)
    if [ -n "$FILES" ]; then echo; echo "## Files edited (last 20)"; sed 's/^/- /' <<<"$FILES"; fi

    REQS=$(jq -r 'select(.type=="user" and (.message.content|type)=="string" and ((.isMeta // false)|not)) | .message.content | gsub("(?s)<system-reminder>.*?</system-reminder>"; "") | gsub("\\s+"; " ") | ltrimstr(" ") | select(length > 0) | .[0:300]' "$TP" 2>/dev/null | tail -8)
    if [ -n "$REQS" ]; then echo; echo "## Last user requests (oldest first, 300 chars max)"; sed 's/^/- /' <<<"$REQS"; fi
  fi
} > "$OUT.tmp" 2>/dev/null && mv "$OUT.tmp" "$OUT"

find "$DIR" -name '*.md' -mtime +14 -delete 2>/dev/null
instructions
exit 0
