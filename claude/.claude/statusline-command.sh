#!/bin/bash

# Read JSON input from stdin
input=$(cat)

# Extract data from JSON
cwd=$(echo "$input" | jq -r '.workspace.current_dir')
session_name=$(echo "$input" | jq -r '.session_name // empty')

# Colors (using ANSI codes)
RED='\033[38;2;191;97;106m'
BLUE='\033[38;2;129;161;193m'
GRAY='\033[38;2;108;108;108m'
GREEN='\033[38;2;163;190;140m'
PURPLE='\033[38;2;180;142;173m'
CYAN='\033[38;2;136;192;208m'
PINK='\033[38;2;255;175;215m'
YELLOW='\033[38;2;235;203;139m'
RESET='\033[0m'

output=""

# Session indicator + username@hostname
username=$(whoami)
hostname=$(hostname -s)
ssh_indicator=""
if [ -n "$SSH_CONNECTION" ] || [ -n "$SSH_CLIENT" ]; then
    ssh_indicator="󰣀 "
fi
output="${output}$(printf "${RED}${ssh_indicator}${username}@${hostname} ${RESET}")"

# Path
output="${output}$(printf "${BLUE}${cwd} ${RESET}")"

# AWS Profile and Region
if [ -n "$AWS_PROFILE" ]; then
    aws_region="${AWS_REGION:-}"
    aws_display=" ${AWS_PROFILE}"
    if [ -n "$aws_region" ]; then
        aws_display="${aws_display}@${aws_region}"
    fi
    output="${output}${aws_display}"
fi

# Git information (if in a git repository)
if git -c core.useBuiltinFSMonitor=false rev-parse --git-dir > /dev/null 2>&1; then
    output="${output}\n"
    
    # Get current branch
    branch=$(git -c core.useBuiltinFSMonitor=false symbolic-ref --short HEAD 2>/dev/null || git -c core.useBuiltinFSMonitor=false rev-parse --short HEAD 2>/dev/null)
    
    # Get upstream status
    upstream_icon=""
    if git -c core.useBuiltinFSMonitor=false rev-parse --abbrev-ref @{upstream} > /dev/null 2>&1; then
        ahead=$(git -c core.useBuiltinFSMonitor=false rev-list --count @{upstream}..HEAD 2>/dev/null || echo 0)
        behind=$(git -c core.useBuiltinFSMonitor=false rev-list --count HEAD..@{upstream} 2>/dev/null || echo 0)
        
        if [ "$ahead" -gt 0 ]; then
            upstream_icon="$(printf "${CYAN}⇡ ${RESET}")"
        fi
        if [ "$behind" -gt 0 ]; then
            upstream_icon="${upstream_icon}$(printf "${CYAN}⇣ ${RESET}")"
        fi
    fi
    
    # Working and staging changes
    working=""
    staging=""
    
    # Count changes
    working_count=$(git -c core.useBuiltinFSMonitor=false status --porcelain 2>/dev/null | grep -c "^.[^ ]"; true)
    staging_count=$(git -c core.useBuiltinFSMonitor=false status --porcelain 2>/dev/null | grep -c "^[^ ]"; true)
    
    if [ "$working_count" -gt 0 ]; then
        working="$(printf "${PINK}*${RESET}") ${working_count}"
    fi
    
    if [ "$staging_count" -gt 0 ]; then
        if [ -n "$working" ]; then
            working="${working} |"
        fi
        staging=" 󰐕 ${staging_count}"
    fi
    
    # Stash count
    stash_count=$(git -c core.useBuiltinFSMonitor=false stash list 2>/dev/null | wc -l | tr -d ' ')
    stash_display=""
    if [ "$stash_count" -gt 0 ]; then
        stash_display=" 󰜦 ${stash_count}"
    fi
    
    git_info="$(printf "${GRAY}${upstream_icon}${branch}${working}${staging}${stash_display} ${RESET}")"
    output="${output}${git_info}"
fi

# Session name (Claude Code specific)
if [ -n "$session_name" ]; then
    output="${output}\n$(printf "${GREEN}󰭹 ${session_name} ${RESET}")"
fi

# Context window and rate limits (each segment skipped when its field is missing)
pct_color() {
    if [ "$1" -ge 80 ]; then printf '%s' "$RED"
    elif [ "$1" -ge 50 ]; then printf '%s' "$YELLOW"
    else printf '%s' "$GREEN"; fi
}

fmt_reset() {
    local s=$(( $1 - $(date +%s) )); [ "$s" -lt 0 ] && s=0
    if [ "$s" -ge 86400 ]; then printf '%dd%dh' $((s/86400)) $((s%86400/3600))
    else printf '%dh%02dm' $((s/3600)) $((s%3600/60)); fi
}

read -r ctx h5 h5r d7 d7r < <(echo "$input" | jq -r '[
  (.context_window.used_percentage // "-" | if . == "-" then . else floor end),
  (.rate_limits.five_hour.used_percentage // "-" | if . == "-" then . else floor end),
  (.rate_limits.five_hour.resets_at // "-" | if . == "-" then . else floor end),
  (.rate_limits.seven_day.used_percentage // "-" | if . == "-" then . else floor end),
  (.rate_limits.seven_day.resets_at // "-" | if . == "-" then . else floor end)] | @tsv' 2>/dev/null)
# Bad or empty input leaves these unset; treat that as "missing".
ctx=${ctx:--} h5=${h5:--} h5r=${h5r:--} d7=${d7:--} d7r=${d7r:--}

rate_segment() { # <label> <pct> <resets_at>
    [ "$2" = "-" ] && return
    printf '%s' " ${GRAY}$1${RESET} $(pct_color "$2")$2%${RESET}"
    [ "$3" != "-" ] && printf '%s' "${GRAY} ↻$(fmt_reset "$3")${RESET}"
}

usage=""
if [ "$ctx" != "-" ]; then
    filled=$((ctx / 10)); bar=""
    for i in 1 2 3 4 5 6 7 8 9 10; do
        if [ "$i" -le "$filled" ]; then bar+="▓"; else bar+="░"; fi
    done
    usage+="$(pct_color "$ctx")${bar} ${ctx}%${RESET}"
fi
usage+="$(rate_segment 5h "$h5" "$h5r")$(rate_segment 7d "$d7" "$d7r")"
usage=${usage# } # no leading space when the context bar is absent

# Background agents (claude --bg / agent view): ⚙ working, ● waiting on me.
# Shares a 30s cache with the tmux status pill (~/.config/tmux/scripts/claude-status).
# `claude agents --json` exits immediately and leaves no processes behind.
if command -v claude >/dev/null 2>&1; then
    cache="${TMPDIR:-/tmp}/claude-agents-${UID}.json"
    mtime=$(stat -c %Y "$cache" 2>/dev/null || stat -f %m "$cache" 2>/dev/null)
    case "$mtime" in ''|*[!0-9]*) mtime=0 ;; esac
    if [ $(( $(date +%s) - mtime )) -gt 30 ]; then
        claude agents --json > "$cache.$$" 2>/dev/null && mv -f "$cache.$$" "$cache"
        rm -f "$cache.$$"
    fi
    read -r bg_working bg_blocked < <(jq -r '[
      ([.[] | select(.kind == "background" and .state == "working")] | length),
      ([.[] | select(.kind == "background" and .state == "blocked")] | length)] | @tsv' "$cache" 2>/dev/null)
    bg=""
    [ "${bg_working:-0}" -gt 0 ] 2>/dev/null && bg+=" ${YELLOW}⚙ ${bg_working}${RESET}"
    [ "${bg_blocked:-0}" -gt 0 ] 2>/dev/null && bg+=" ${RED}● ${bg_blocked}${RESET}"
    [ -n "$bg" ] && usage+="${usage:+ }${GRAY}bg${RESET}${bg}"
fi

if [ -n "$usage" ]; then
    output="${output}\n${usage}"
fi

# Output the status line
echo -e "$output"
