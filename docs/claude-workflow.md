# Claude Code workflow

**What I'm steering lives in tmux. What I've delegated lives in agent view.**

- **Steering:** one tmux session per project. Window 1 runs `claude` and window 2 is a
  shell. Every tab shows that Claude's state.
- **Delegating:** fire-and-forget tasks run as background sessions (`claude --bg`), which I
  check on in agent view (`claude agents`).

---

## Commands

The tmux prefix is the backtick (`` ` ``).

### In tmux

| Keys | What it does |
| --- | --- |
| `` ` P `` | **Project switcher.** Fuzzy list of open sessions (with Claude state), then git repos under `~/code`. Picking a repo creates its session. |
| `` ` W `` | **Jump to the next Claude that needs me** (`●`), in any session. |
| `` ` N `` | **Dispatch a background task** from the current pane's directory. Type the task and press Enter. |
| `` ` C `` | **Open agent view** in a popup to see, attach to, and manage background sessions. |
| `` ` s `` | Tree of all sessions and their windows. Pick one with Enter. |
| `` ` ( `` / `` ` ) `` | Previous / next session. |
| `` ` L `` | Back to the last session I was in. |
| `` ` d `` | Detach. Plain `tmux` reattaches the most recent session; `tmux attach -t <name>` picks one. |

### In the shell

| Command | What it does |
| --- | --- |
| `tmux` | With no arguments, attaches the most recently used session if one exists; otherwise starts a new session named `default`. |
| `tmux <name>` | Attach session `<name>`, creating it if needed. Inside tmux it switches to it instead of nesting. A word that is a tmux command or the start of one (`ls`, `att`, `new`…) still runs that command. |
| `p` | Project switcher, outside tmux too (same as `` ` P ``). |
| `claude --bg "<task>"` | Start a background session in the current directory. Prints its id. |
| `claude agents` | Open agent view in this terminal. |
| `claude agents --json` | List live and background sessions as JSON. Add `--all` to include finished ones, `--cwd <path>` to filter by directory. |
| `claude attach <id>` | Open a background session here as a full interactive session. Works with a name while it's running. |
| `claude logs <id>` | Print a background session's recent output without attaching. |
| `claude stop <id>` | Stop a background session. The conversation is kept, so it can be reattached later. |
| `claude respawn <id>` | Restart a background session, for example after updating Claude Code. |
| `claude rm <id>` | Remove a finished background session. |

### Inside Claude

| Command | What it does |
| --- | --- |
| `/bg [instruction]` | **Hand this session off to agent view.** An optional instruction is sent first. The terminal is freed and the work continues in the background. |
| `←` on an empty prompt | Background the session and open agent view. In an attached session, it detaches instead. |
| `/stop` | End an attached background session (detaching never stops it). |
| `/rename <name>` | Name the session; the name shows in Claude's statusline and in agent view. |
| `/copy` | Copy Claude's last answer to the clipboard. |
| `Ctrl+G` | Edit the prompt in nvim. |

### In agent view (`` ` C `` or `claude agents`)

| Keys | What it does |
| --- | --- |
| Type, then `Enter` | Dispatch a new background session from the input at the top. |
| `Space` | Peek at the selected session. |
| `Enter` or `→` | Attach to it. Claude posts a recap of what happened while you were away. |
| `←` on an empty prompt, or `Ctrl+Z` | Detach from an attached session and return to the list (or to your shell). |
| `Ctrl+X` | Stop the selected session. Press it again within two seconds to delete it. |
| `Ctrl+S` | Group the list by state or by directory. |
| `?` | Show all shortcuts. |
| `Esc` | Close the peek panel, clear the input, or exit. |

---

## What you see

### Window tabs

Each tab shows the program running in it, then the Claude state marker:

| Marker | Meaning |
| --- | --- |
| `⚙` | Working |
| `●` | **Needs me**: a permission prompt or a question |
| `✓` | Done (clears when I visit the window) |

The current tab also shows which pane is active when the window is split, such as
`·2/3`.

### tmux status bar

Two pills on the right, each shown only when its count is above zero:

- **`⚙ N` (dim):** N Claudes are running: tmux tabs marked `⚙` plus background sessions
  that are working.
- **`● M` (peach):** M Claudes need me: tmux tabs marked `●` plus background sessions
  blocked on me (agent view's *Needs input*).

### Claude's statusline

`~/.claude/statusline-command.sh` draws rounded pills in the same Dracula Pro colors as the
tmux bar, on two lines:

| Line | Pills |
| --- | --- |
| 1 (where am I) | `󰣀 SSH` (teal, over SSH only) · `󰌢` host (green) · `󰀄` user (pink) · `󰉋` **current directory name** (yellow; `~` for home) · AWS profile (lavender, **red** if it contains `prod`) · `󰊤` GitHub account (light grey; GitHub remotes only, gh's active account) · `󰘬` git branch with the same dirty markers as starship: `⚡` conflicted, `≡` stashed, `✘` deleted, `»` renamed, `!` modified, `+` staged, `?` untracked, then `⇡`/`⇣` (`⇕` when diverged) (mauve) |
| 2 (this session) | session name (sky) · context bar · 5h and 7d rate limits with reset countdowns · `⚙ N` running (dim) and `● M` waiting on me (peach): the same pills and counts as the tmux bar |

Usage pills turn green, yellow and red at 50% and 80%. Each pill is skipped when there's
nothing to show.

The 5h and 7d pills need Claude Code to send `rate_limits`, which it does on personal
Claude.ai Pro and Max plans. On other accounts, such as a work account, the field is
missing and both pills stay hidden. The same config works on both kinds of machine with
nothing to change.

Both bars draw their pills in the same palette: the xterm-256 shade nearest each Dracula
Pro color, inside tmux and out. It's softer than the theme's exact colors and matches what
Claude Code can show inside tmux, where it is limited to 256 colors. Tabs, pane borders and
menus keep the theme's exact colors. Git status is read with `--no-optional-locks`, so the
statusline never takes git's index lock.

---

## Typical flows

**Start or switch projects.** Press `` ` P `` and pick a repo. A session named after the
repo opens with Claude in window 1 and a shell in window 2.

**Delegate something.** Press `` ` N `` and type the task. Glance at Claude's statusline
or the tmux bar for `bg ● N`, and open `` ` C `` when something needs you.

**Hand off what you're steering.** Type `/bg` in the Claude window. The work continues in
agent view and the pane drops back to a shell.

**Take one back.** Run `claude attach <id>` in a tmux window. The id is shown in agent view
or by `claude agents --json`.

---

## Setup

The repo provides the scripts. `~/.claude/settings.json` is deliberately **not** in the
repo (the repo is public, and the file holds machine- and org-specific permissions and
auto-mode context), so two entries go in it by hand. Add to existing arrays rather than
replacing them:

```json
"statusLine": { "type": "command", "command": "~/.claude/statusline-command.sh", "padding": 0, "refreshInterval": 30 },
"hooks": {
  "UserPromptSubmit": [{ "hooks": [{ "type": "command", "command": "~/.claude/hooks/tmux-state.sh working", "timeout": 5 }] }],
  "PostToolUse":      [{ "hooks": [{ "type": "command", "command": "~/.claude/hooks/tmux-state.sh working", "timeout": 5 }] }],
  "Notification":     [{ "matcher": "permission_prompt|elicitation_dialog|elicitation_url_dialog|agent_needs_input",
                         "hooks": [{ "type": "command", "command": "~/.claude/hooks/tmux-state.sh waiting", "timeout": 5 }] }],
  "Stop":             [{ "hooks": [{ "type": "command", "command": "~/.claude/hooks/tmux-state.sh done", "timeout": 5 }] }],
  "SessionEnd":       [{ "hooks": [{ "type": "command", "command": "~/.claude/hooks/tmux-state.sh clear", "timeout": 5 }] }],
  "PreCompact":       [{ "hooks": [{ "type": "command", "command": "~/.claude/hooks/precompact.sh", "timeout": 30,
                                     "statusMessage": "Saving a pre-compaction snapshot" }] }],
  "SessionStart":     [{ "matcher": "compact",
                         "hooks": [{ "type": "command", "command": "~/.claude/hooks/sessionstart-compact.sh", "timeout": 10 }] }]
}
```

The last two are optional and unrelated to tmux: they carry exact facts across context
compaction (see [How it works](#how-it-works)).

The `Notification` matcher leaves out `idle_prompt` on purpose. That notification fires
after Claude has sat idle and would bring back a `✓` you already cleared. `Stop` sets `✓`
instead.

Requirements: tmux 3.2 or later (popups), `fzf`, `jq`, and Claude Code with agent view.
All of them are in the Brewfile.

### Where things live

| File | Role |
| --- | --- |
| `claude/.claude/hooks/tmux-state.sh` | Hook script: sets the tab marker (`@cc`) on the window running that Claude |
| `claude/.claude/hooks/precompact.sh` | `PreCompact` hook: snapshot of exact facts, plus instructions for the summary |
| `claude/.claude/hooks/sessionstart-compact.sh` | `SessionStart` (`compact`) hook: prints that snapshot back after compaction |
| `claude/.claude/statusline-command.sh` | Claude's statusline |
| `tmux/.config/tmux/conf.d/100-claude.conf` | The `P` / `C` / `N` / `W` binds, ✓-clearing hooks, Claude-recommended tmux settings |
| `tmux/.config/tmux/conf.d/40-theme-dracula.conf` | Tab text: marker and pane position |
| `tmux/.config/tmux/conf.d/50-misc.conf` | Status bar layout, including the Claude pills |
| `tmux/.config/tmux/scripts/tmux-projects` | Project switcher (`PROJECT_ROOTS`, `PROJECT_DEPTH` override the defaults) |
| `tmux/.config/tmux/scripts/tmux-next-waiting` | `` ` W `` |
| `tmux/.config/tmux/scripts/claude-dispatch` | `` ` N `` |
| `tmux/.config/tmux/scripts/claude-status` | The running and waiting pills |

---

## How it works

- **Tab markers.** Claude Code runs `tmux-state.sh` on each prompt, tool call, permission
  prompt, stop and session end. The script sets a tmux window option, `@cc`, which the tab
  format displays.
  - It does nothing outside tmux.
  - It only marks a window if that Claude actually runs inside it, so a background worker
    can't mark the pane that dispatched it.
- **Background counts.** Both the tmux pill and Claude's statusline read
  `claude agents --json` through one shared cache (`$TMPDIR/claude-agents-<uid>.json`),
  refreshed at most every 30 seconds. The command exits immediately and leaves no
  processes behind.
- **Dispatching.** `` ` N `` passes the task text to `claude-dispatch` through a tmux
  buffer, never through a shell command line, so quotes, apostrophes and `$` are safe.
- **Compaction snapshots.** Before Claude compacts a conversation, `precompact.sh` does two
  things:
  - Its stdout tells the summarizer to keep branch names, SHAs, PR and ticket IDs, file
    paths, open questions and declined actions word for word.
  - It writes `~/.claude/compact-snapshots/<session_id>.md`: the working directory, git
    branch and status, PR links, edited files and the last 8 prompts, read from the
    transcript. The folder is mode 700 and snapshots are deleted after 14 days.

  After compaction, `sessionstart-compact.sh` prints that snapshot back (at most 9,000
  characters), labelled as history so old prompts aren't acted on again. Both scripts
  always exit 0: a `PreCompact` exit code of 2 would block compaction. Messages sent while
  Claude is mid-turn aren't stored as prompts in the transcript, so the snapshot misses them.

---

## Limitations

- **An attached session doesn't update its tab marker.** Its hooks run in the background
  worker, outside the pane.
- **`●` can appear a few seconds after the permission prompt.** Claude sends the
  notification with a short delay.
- **The background counts lag by up to about 30 seconds**, because of the shared cache.

---

## Test it

1. **Start fresh.** Run `tmux kill-server`, then `tmux` (or `p`), so the current config
   loads.
2. **Dispatch.** Press `` ` N `` and type
   `List the files in this directory and summarize what this repo is for`. A message
   shows `backgrounded · <id>`.
3. **Watch it.** Press `` ` C ``. The session shows under *Working*, then *Completed*.
   Use `Space` to peek, `Enter` to attach, `←` to go back, and `Esc` to close.
4. **Make one wait on you.** Dispatch
   `Before doing anything, ask me which file to start with, using a question`.
   Within about 30 seconds, `bg ● 1` appears in the tmux bar and in Claude's statusline.
   Answer it in `` ` C `` and both go away.
5. **Hand off.** In a project's Claude window, start a longer task and type `/bg`. The
   pane drops to a shell, and `` ` C `` shows the task running.
6. **Pull back.** Run `claude attach <id>` in any tmux window, then detach with `←`.
7. **Steering markers.** In a project's Claude window, ask for something that needs a
   permission prompt. The tab goes `⚙`, then `●` (and `` ` W `` jumps to it from
   anywhere), then `⚙` after you approve, then `✓`.
8. **Clean up.** Press `Ctrl+X` twice on a row in `` ` C ``, or run `claude stop <id>`
   and then `claude rm <id>`.

---

## Troubleshooting

- **No tab markers:**
  - Check that the hooks above are in `~/.claude/settings.json`.
  - Check that Claude runs inside tmux, not in a plain terminal window.
  - `tmux show -wv @cc` in that window shows the current marker.
- **The `bg` counts never change:**
  - `claude agents --json --all` shows each session's `state`. The counts only include
    `working` and `blocked`.
  - Delete `$TMPDIR/claude-agents-$UID.json` to force a refresh.
- **A 1Password "add an account manually? [Y/n]" prompt inside Claude in tmux:**
  - The tmux server was started from a context macOS doesn't credit with access to
    1Password's app data. Inside it, `op` can't reach the desktop app.
  - Fix: quit the Claudes in it, run `tmux kill-server`, and start tmux again from Ghostty.
  - Check with `op account list` inside tmux; it should list your accounts.
- **Keystrokes or pastes seem swallowed:**
  - The pane may still be in copy mode (a position counter shows top-right). Press `q`.
  - Or another program in the pane is reading the terminal, such as the `op` prompt above.

Copy and paste details are in [copy-paste.md](copy-paste.md).
