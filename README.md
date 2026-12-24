# Dotfiles (GNU Stow)

Personal dotfiles managed with [GNU Stow](https://www.gnu.org/software/stow/).

## Packages

| Package     | Stow target | Notes |
| ----------- | ----------- | ----- |
| `1Password` | `~` | |
| `claude`    | `~` | |
| `curlrc`    | `~` | |
| `fonts`     | n/a | not stowed — managed by `fonts/fonts.sh`; installs Nerd Fonts to `~/Library/Fonts` (macOS) or `~/.fonts` (Linux) |
| `ghostty`   | `~` | themes via [dracula-pro-ghostty](https://github.com/charlief0x/dracula-pro-ghostty) submodule |
| `ghostty-vm` | `~` | Linux VMs only (`systemd-detect-virt --vm`); systemd drop-in that runs Ghostty with software rendering (`LIBGL_ALWAYS_SOFTWARE=1`) |
| `homebrew`  | `~` | `~/.Brewfile` for `brew bundle --global`; host Brewfiles in `homebrew/hosts/` (not stowed — used directly by `install.sh`) |
| `nvim`      | `~` | config via [charlief0x/nvim](https://github.com/charlief0x/nvim) submodule |
| `ssh`       | `~/.ssh` | private repo — see [Bootstrap](#bootstrap) |
| `starship`  | `~` | |
| `tmux`      | `~` | |
| `zsh`       | `~` | |

## Usage

```bash
./install.sh                   # apply all symlinks + install fonts (skips if up to date)
./install.sh --dry-run         # preview without changes
./install.sh --adopt           # pull existing ~/.config files into repo before linking
./install.sh --upgrade-fonts   # re-download all Nerd Fonts (e.g. after a new release)
fonts/fonts.sh                 # run font manager standalone
fonts/fonts.sh --upgrade       # force re-download of all fonts
```

`install.sh` initializes all git submodules before stowing and handles GitHub
authentication via the `gh` CLI.

## tmux

Ghostty opens a plain shell; tmux starts only when I run it. The prefix is the backtick
(`` ` ``).

```bash
tmux          # attach the most recent session, or start one named "default"
tmux <name>   # attach <name>, creating it if needed; inside tmux, switch to it instead
p             # project switcher: one session per git repo under ~/code
```

A single word that is a tmux command or the start of one (`ls`, `att`, `new`) still runs
that command; anything with more arguments goes straight to tmux.

| Keys | What it does |
| --- | --- |
| `` ` P `` | Project switcher (same as `p`) |
| `` ` s `` | Tree of all sessions and windows |
| `` ` ( `` / `` ` ) `` | Previous / next session |
| `` ` L `` | Last session |
| `` ` d `` | Detach (plain `tmux` reattaches) |

## Git status markers

The starship prompt and the Claude Code statusline's git pill show the same markers after
the branch, in this order (counts follow each symbol, e.g. `main !2+1?1⇡1`):

| Marker | Meaning |
| --- | --- |
| `⚡` | conflicted |
| `≡` | stashed |
| `✘` | deleted |
| `»` | renamed |
| `!` | modified, not staged |
| `+` | staged |
| `?` | untracked |
| `⇡` / `⇣` | ahead / behind upstream (`⇕⇡a⇣b` when diverged) |

Starship defines them in `[git_status]` (`starship/.config/starship.toml`); the statusline
(`claude/.claude/statusline-command.sh`) mirrors that config, so change both together.

## Claude Code workflow

What I'm steering lives in tmux; what I've delegated lives in agent view. One tmux
session per project (`prefix P`), Claude state on every tab, and background sessions
dispatched with `prefix N` and managed in agent view (`prefix C`).

- **[docs/claude-workflow.md](docs/claude-workflow.md)**: every command and key, what the
  markers mean, setup (the `settings.json` hooks and statusline entry), and troubleshooting.
- **[docs/copy-paste.md](docs/copy-paste.md)**: copy and paste across Ghostty, tmux,
  Claude Code, zsh and nvim.

## Bootstrap

On a fresh machine:

1. **Install `gh`** (GitHub CLI) — via brew or your package manager.

2. **Clone the dotfiles repo:**
   ```bash
   git clone https://github.com/charlief0x/dotfiles.git ~/.dotfiles
   cd ~/.dotfiles
   ```

3. **Run install** — it will prompt for `gh auth login` before cloning submodules:
   ```bash
   ./install.sh
   ```

All submodules use HTTPS remotes; `gh auth setup-git` configures the gh
credential helper so no SSH key is required. If `charlief0x` is logged in to
`gh`, install also gives this repo its own credential helper, so it pushes as
`charlief0x` whichever `gh` account is active.

After running `install.sh`, populate `~/.gitconfig.local` with your identity (the file is created automatically as an empty stub):

```ini
[user]
    name = Your Name
    email = you@example.com
```

`~/.config/curlrc.local` is also created as an empty stub for per-machine curl overrides.

## Secrets (system keychain)

Tokens are stored in the system keychain and injected at shell start via `~/.zshrc.local` (not tracked in this repo). This keeps plaintext secrets out of dotfiles entirely.

**Store a secret:**

macOS:
```bash
security add-generic-password -s <service-name> -a "$USER" -w
```

Linux (requires `libsecret-tools`):
```bash
secret-tool store --label='<service-name>' service <service-name> account "$USER"
```

**`~/.zshrc.local` pattern:**

```zsh
_get_secret() {
  case "$(uname -s)" in
    Darwin) security find-generic-password -s "$1" -a "$USER" -w 2>/dev/null ;;
    Linux)  secret-tool lookup service "$1" account "$USER" 2>/dev/null ;;
  esac
}

export GITHUB_PERSONAL_ACCESS_TOKEN="$(_get_secret GITHUB_PERSONAL_ACCESS_TOKEN)"
export SOURCEGRAPH_ACCESS_TOKEN="$(_get_secret SOURCEGRAPH_ACCESS_TOKEN)"
export SOURCEGRAPH_ENDPOINT="https://fetch.sourcegraphcloud.com"
```

The `2>/dev/null` suppresses errors on machines where a given entry doesn't exist — the variable is just empty on those hosts. On Linux, `secret-tool` requires a keyring daemon (standard on GNOME/KDE desktops; not available on headless servers).
