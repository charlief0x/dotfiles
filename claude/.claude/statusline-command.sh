#!/bin/bash
# Claude Code statusline, styled like the tmux status bar: rounded pills in the
# same softened Dracula Pro palette as the tmux bar's pills. Every pill is skipped when it has nothing to show.
#   Line 1: [SSH]  host  user  current dir  [GitHub account]  [AWS profile]  [git]
#   Line 2: [session name]  [context]  [5h]  [7d]  [⚙ running]  [● needs me]
# Needs bash 3.2+ (macOS /bin/bash), jq, and a Nerd Font for the pill caps and icons.

input=$(cat)

# Pill palette: the xterm-256 color nearest each Dracula Pro color, used everywhere
# (inside and outside tmux) so this matches the tmux bar's pills (@pill_* in
# ~/.config/tmux/conf.d/40-theme-dracula.conf). Inside tmux Claude Code caps its output
# at 256 colors anyway, and these hand-picked indices read softer than the exact hex.
GREEN=120 PINK=211 YELLOW=228 MAUVE=105 PEACH=222
RED=210 TEAL=122 SKY=123 LAVENDER=141 CRUST=234
SURFACE1=237 SUBTEXT1=251 # the dim "running" pill; 251 is also the GitHub account pill

ESC=$'\033'
CAP_L=$'\xee\x82\xb6' CAP_R=$'\xee\x82\xb4' # rounded caps (U+E0B6 / U+E0B4)

color() { printf '5;%s' "$1"; } # <xterm-256 index>: the SGR color body, e.g. "5;120"
TEXT=$(color "$CRUST")

pill() { # <color> <text> [<text color>]: text (crust by default) on the color, with rounded caps
    local c t=$TEXT; c=$(color "$1"); [ -n "$3" ] && t=$(color "$3")
    printf '%s' "${ESC}[38;${c}m${CAP_L}${ESC}[48;${c};38;${t}m $2 ${ESC}[0m${ESC}[38;${c}m${CAP_R}${ESC}[0m"
}

line1="" line2=""
add1() { line1+="$(pill "$1" "$2")"; }
add2() { line2+="$(pill "$1" "$2" "$3")"; }

pct_color() { # <percent>: green below 50, yellow below 80, red from 80
    if [ "$1" -ge 80 ]; then echo "$RED"; elif [ "$1" -ge 50 ]; then echo "$YELLOW"; else echo "$GREEN"; fi
}

fmt_reset() { # <unix time>: time left as 1h30m or 2d7h
    local s=$(( $1 - $(date +%s) )); [ "$s" -lt 0 ] && s=0
    if [ "$s" -ge 86400 ]; then printf '%dd%dh' $((s/86400)) $((s%86400/3600))
    else printf '%dh%02dm' $((s/3600)) $((s%3600/60)); fi
}

# One jq call for everything; "-" marks a missing field (keeps tab-separated fields aligned).
# join("\t") rather than @tsv, which would double any backslash in a session name.
IFS=$'\t' read -r cwd session ctx h5 h5r d7 d7r < <(printf '%s' "$input" | jq -r '
  def num: if . == null then "-" else floor end;
  [ (.workspace.current_dir // .cwd // "-"),
    ((.session_name // "") | if . == "" then "-" else . end),
    (.context_window.used_percentage | num),
    (.rate_limits.five_hour.used_percentage | num),
    (.rate_limits.five_hour.resets_at | num),
    (.rate_limits.seven_day.used_percentage | num),
    (.rate_limits.seven_day.resets_at | num) ] | map(tostring) | join("\t")' 2>/dev/null)
[ -z "$cwd" ] || [ "$cwd" = "-" ] && cwd=$PWD
ctx=${ctx:--} h5=${h5:--} h5r=${h5r:--} d7=${d7:--} d7r=${d7r:--}

# --- Line 1: where am I ---
# Inside tmux, ask tmux: Claude's own env is frozen at launch, so it misses SSH
# attaches/detaches that happen later. @ssh_active is kept current by ssh-status.sh.
if [ -n "$TMUX" ]; then
    ssh_active=$(tmux show -gqv @ssh_active 2>/dev/null)
elif [ -n "$SSH_CONNECTION" ] || [ -n "$SSH_CLIENT" ]; then
    ssh_active=1
fi
if [ -n "$ssh_active" ]; then
    add1 "$TEAL" "󰣀 SSH"
fi
add1 "$GREEN" "󰌢 $(hostname -s)"
add1 "$PINK" "󰀄 $(whoami)"
if [ "$cwd" = "$HOME" ]; then dir="~"; else dir=${cwd##*/}; fi
add1 "$YELLOW" "󰉋 ${dir:-/}"

# GitHub account, only when origin is on github.com: gh's active account (the one git
# pushes with, since gh is the credential helper), read from gh's config file. No network.
case "$(git -C "$cwd" remote get-url origin 2>/dev/null)" in
    *github.com[:/]*)
        gh_hosts="${GH_CONFIG_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/gh}/hosts.yml"
        gh_user=$(awk '/^[^ ]/ { host = $1 } host == "github.com:" && /^ +user:/ { print $2; exit }' "$gh_hosts" 2>/dev/null)
        [ -n "$gh_user" ] && add1 "$SUBTEXT1" "󰊤 $gh_user" ;;
esac

if [ -n "$AWS_PROFILE" ]; then
    aws="$AWS_PROFILE${AWS_REGION:+@$AWS_REGION}"
    case "$AWS_PROFILE" in *prod*) add1 "$RED" "$aws" ;; *) add1 "$LAVENDER" "$aws" ;; esac
fi

# One git call. --no-optional-locks: never take the index lock, so this can't collide
# with git commands you run yourself.
if status=$(git -C "$cwd" --no-optional-locks status --porcelain=v2 --branch --show-stash 2>/dev/null); then
    # Dirty markers match starship's [git_status] (starship/.config/starship.toml): same
    # symbols and counting, in its $all_status order (⚡ conflicted, ≡ stashed, ✘ deleted,
    # » renamed, ! modified, + staged, ? untracked), then ⇡ ahead / ⇣ behind / ⇕ diverged.
    IFS=$'\t' read -r branch git_status < <(printf '%s\n' "$status" | awk '
        /^# branch.oid /  { oid = substr($3, 1, 7) }
        /^# branch.head / { head = $3 }
        /^# branch.ab /   { a = substr($3, 2) + 0; b = substr($4, 2) + 0 }
        /^# stash /       { st = $3 + 0 }
        /^1 / { x = substr($2, 1, 1); y = substr($2, 2, 1)
                if (x == "D" || y == "D") del++
                if (y == "M") mod++
                if (x != "." && x != "D") stg++ }
        /^2 / { ren++; if (substr($2, 2, 1) == "M") mod++ }
        /^u / { con++ }
        /^\? / { unt++ }
        function n(sym, c) { return c ? sym c : "" }
        END { if (head == "(detached)") head = oid
              ab = (a && b) ? "⇕⇡" a "⇣" b : n("⇡", a) n("⇣", b)
              printf "%s\t%s\n", head, n("⚡", con) n("≡", st) n("✘", del) n("»", ren) n("!", mod) n("+", stg) n("?", unt) ab }')
    git_text="󰘬 $branch${git_status:+ $git_status}"
    add1 "$MAUVE" "$git_text"
fi

# --- Line 2: this session ---
[ "$session" != "-" ] && [ -n "$session" ] && add2 "$SKY" "󰛄 $session"

if [ "$ctx" != "-" ]; then
    filled=$((ctx / 10)) bar=""
    for i in 1 2 3 4 5 6 7 8 9 10; do
        if [ "$i" -le "$filled" ]; then bar+="▓"; else bar+="░"; fi
    done
    add2 "$(pct_color "$ctx")" "$bar $ctx%"
fi

rate_pill() { # <label> <percent> <resets_at>
    [ "$2" = "-" ] && return
    local text="$1 $2%"
    [ "$3" != "-" ] && text+=" ↻$(fmt_reset "$3")"
    add2 "$(pct_color "$2")" "$text"
}
rate_pill 5h "$h5" "$h5r"
rate_pill 7d "$d7" "$d7r"

# Claudes running / needing me, the same two pills (and counts) as the tmux status bar:
# a dim "⚙ N" for running and a peach "● M" for waiting on me. Counts tmux tabs by their
# @cc marker (inside tmux only) plus agent-view background sessions. The background list
# shares a 30s cache with the tmux pills (~/.config/tmux/scripts/claude-status);
# `claude agents --json` exits immediately and leaves no processes behind.
running=0 waiting=0
if [ -n "$TMUX" ] && marks=$(tmux list-windows -a -F '#{@cc}' 2>/dev/null); then
    running=$(printf '%s\n' "$marks" | grep -c '⚙')
    waiting=$(printf '%s\n' "$marks" | grep -c '●')
fi
if command -v claude >/dev/null 2>&1; then
    cache="${TMPDIR:-/tmp}/claude-agents-${UID}.json"
    mtime=$(stat -c %Y "$cache" 2>/dev/null || stat -f %m "$cache" 2>/dev/null) # GNU form first
    case "$mtime" in ''|*[!0-9]*) mtime=0 ;; esac
    if [ $(( $(date +%s) - mtime )) -gt 30 ]; then
        claude agents --json > "$cache.$$" 2>/dev/null && mv -f "$cache.$$" "$cache"
        rm -f "$cache.$$"
    fi
    IFS=$'\t' read -r bg_working bg_blocked < <(jq -r '[
      ([.[] | select(.kind == "background" and .state == "working")] | length),
      ([.[] | select(.kind == "background" and .state == "blocked")] | length)] | @tsv' "$cache" 2>/dev/null)
    case "$bg_working" in ''|*[!0-9]*) bg_working=0 ;; esac
    case "$bg_blocked" in ''|*[!0-9]*) bg_blocked=0 ;; esac
    running=$(( ${running:-0} + bg_working ))
    waiting=$(( ${waiting:-0} + bg_blocked ))
fi
[ "${running:-0}" -gt 0 ] && add2 "$SURFACE1" "⚙ $running" "$SUBTEXT1"
[ "${waiting:-0}" -gt 0 ] && add2 "$PEACH" "● $waiting"

printf '%s\n' "$line1"
[ -n "$line2" ] && printf '%s\n' "$line2"
exit 0
