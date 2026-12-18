# Copy and paste

How copying and pasting work across Ghostty, tmux, Claude Code, zsh and nvim, on macOS
and Linux, locally and over SSH.

## How it works

There are two separate places copied text can end up:

- **The system clipboard**: what Cmd+V (macOS) or Ctrl+Shift+V (Linux) pastes, in any
  app.
- **tmux's paste buffer**: only tmux can paste it, and only into a tmux pane.

Every tmux copy goes to tmux's buffer. With `set-clipboard on` (in `00-core.conf`), tmux
also sends the text to the outer terminal using **OSC 52**, an escape sequence that asks
the terminal to put text on the system clipboard. That's why a tmux copy can reach your
Mac's clipboard without `pbcopy`, `xclip` or `wl-copy`, even from a remote host over SSH.
The terminal has to support OSC 52 for this to work; see [Terminal support](#terminal-support).

Pasting with the terminal's own paste key is always sent as a *bracketed paste*. The
program in the pane, such as Claude, zsh or nvim, receives it as one pasted block rather
than as typed keys.

## Quick reference

| I want to… | Do this |
| --- | --- |
| Copy text in tmux | Drag with the mouse; it copies on release |
| Copy a word or a line in tmux | Double-click (word) or triple-click (line) |
| Use the terminal's own selection | **Shift+drag** in Ghostty, then Cmd+C / Ctrl+Shift+C |
| Paste from the system clipboard | Cmd+V (macOS), Ctrl+Shift+V (Linux) |
| Paste tmux's last copy | Middle-click, right-click → **Paste**, or `` ` ] `` |
| Pick an older tmux copy | `` ` Space `` (buffer list), then Enter |
| Copy Claude's last answer | `/copy` in Claude Code |
| Edit or delete a selection in a prompt | Open it in nvim: Ctrl+G (Claude), Ctrl+X Ctrl+E (zsh) |

The tmux prefix is the backtick (`` ` ``).

## tmux

The mouse is on (`set -g mouse on`), so a plain drag selects in tmux, not in the terminal.

- **Drag**: selects, then copies when you release. The highlight clears when you release.
  That's deliberate: keeping it would leave the pane in copy mode, which would swallow your
  next keystrokes.
- **Double-click** copies a word; **triple-click** copies a line.
- **Copy mode with the keyboard** (vi keys):
  - `` ` [ `` enters copy mode; move with `h j k l`, `w b`, `0 $`, `Ctrl+U` / `Ctrl+D`, `/` to search.
  - `v` or `Space` starts a selection, `V` toggles rectangle selection, and `o` jumps to the other end.
  - `y` or `Enter` copies and leaves copy mode; `Escape` clears the selection; `q` leaves without copying.
- **Mouse wheel** scrolls tmux's history (it enters copy mode); `q` returns to the live pane.
- **Paste tmux's buffer**: middle-click, right-click → **Paste**, or `` ` ] ``.
  `` ` Space `` lists every buffer to choose from.

These bindings live in `tmux/.config/tmux/conf.d/20-copy-paste.conf`. There's no
tmux-yank plugin; tmux's built-in copy plus OSC 52 replaces it.

### Deleting text

tmux can't delete text. Its selection is a read-only view of what's on screen, and so is
the terminal's. Deleting is always done by the program you're typing into; see the
sections below.

## Native terminal selection

Hold **Shift** while dragging in Ghostty to bypass tmux's (and any program's) mouse
handling. You get Ghostty's own selection, then:

- **Copy:** Cmd+C (macOS) or Ctrl+Shift+C (Linux).
- **Downside:** it doesn't know about tmux panes, so it can run across a split pane or the
  status bar.

## Pasting

- **System clipboard:** Cmd+V (macOS) or Ctrl+Shift+V (Linux), as a bracketed paste
  through tmux into the program. This works over SSH too, because the text is sent as
  input, not read from the remote machine.
- **Paste protection:** Ghostty asks before pasting text that could run a command, unless
  the program is using bracketed paste.
- **Don't enable clipboard reads:** keep Ghostty's `clipboard-read = ask`. OSC 52 reads let
  any program, including one on a remote host, read your clipboard silently. Paste with the
  paste key instead.

## Claude Code

- **Copy Claude's last answer:** `/copy` writes it to the clipboard. It works inside tmux.
- **Pasting** more than 800 characters or three lines collapses to a `[Pasted text #N]`
  placeholder in the prompt; the full text is still sent.
- **Deleting in the prompt:**
  - `Ctrl+W` deletes a word, `Ctrl+U` deletes to the start of the line, and `Ctrl+K`
    deletes to the end of the line.
  - `Ctrl+Y` puts back what you just deleted.
- **Select and delete like an editor:** `Ctrl+G` opens the prompt in `$EDITOR` (nvim).
  Edit it, then `:wq` to send it back to the prompt.

## zsh

- **Deleting:** `Ctrl+W` deletes a word, `Ctrl+U` deletes the line, and `Ctrl+K` deletes to
  the end of the line.
- **Full editing:** `Ctrl+X Ctrl+E` opens the current command line in nvim. After `:wq`,
  the edited line is back on the prompt, ready to run (it doesn't run by itself).
- **Where it's set:** `EDITOR`/`VISUAL` are set to `nvim` in
  `zsh/.config/zsh/os/common/env.zsh`, and the binding is in
  `zsh/.config/zsh/os/common/interactive.zsh`.

## nvim

The nvim config is LazyVim (the `nvim` submodule). Locally, `y` and `p` use the system
clipboard (`clipboard=unnamedplus`).

Over SSH, LazyVim turns the system clipboard off, so `y` only fills nvim's registers.
To copy from a remote nvim to your Mac, use one of these:

- Shift+drag, then Cmd+C.
- Set `vim.g.clipboard = 'osc52'` in the nvim config when `SSH_TTY` is set. This isn't
  configured yet.

## Terminal support

| Terminal | tmux copy reaches the clipboard (OSC 52) | Native selection inside tmux |
| --- | --- | --- |
| Ghostty (macOS, Linux) | yes | Shift+drag |
| Kitty, WezTerm, foot, Alacritty | yes | Shift+drag |
| Windows Terminal (WSL) | yes | Shift+drag |
| macOS Terminal.app | **no** (tested on version 2.15) | Fn+drag (untested) |
| GNOME Terminal and other VTE-based terminals | no | Shift+drag |

In a terminal without OSC 52, a tmux copy stays in tmux's buffer. You can still paste it
inside tmux (middle-click, right-click → Paste, `` ` ] ``), but not into other apps. For
text going to other apps, use native selection and the terminal's copy key.

## Troubleshooting

- **A tmux copy didn't reach the clipboard:**
  - Check that `tmux show -sv set-clipboard` prints `on`.
  - Check that the terminal supports OSC 52 (table above).
  - Outside tmux, test the terminal directly; your clipboard should then contain `hello`:
    `printf '\033]52;c;%s\a' "$(printf hello | base64)"`
- **Keys stop working after copying:** the pane is probably still in copy mode (there's a
  position counter like `[0/120]` in its top-right corner). Press `q`.
- **Paste arrives garbled or split:** another program in the same pane may be reading the
  terminal too, such as a password or `[Y/n]` prompt from a background process. Check what
  else runs in that pane.
