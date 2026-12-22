# macOS dotfiles

Fish, Ghostty, tmux and Helix for Go and TypeScript.
[Homebrew](Brewfile) installs the tools. [Vite+](scripts/vite-plus.sh) manages Node.js and pnpm.

## Setup

If Git is missing, run `xcode-select --install` first.

```sh
git clone https://github.com/sonomandeep/dotfiles.git ~/.dotfiles
cd ~/.dotfiles
./install.sh --dry-run   # Preview changes
```

Run `./install.sh` to apply the changes, then open a new terminal.
To verify the setup later, run `~/.dotfiles/install.sh --check`.

The preview lists individual links. Installation summarizes them and shows
each backup. Set `NO_COLOR=1` for plain terminal output.

The installer sets Fish as your login shell and backs up conflicts under
`~/.local/state/dotfiles/backups/`. Keep `~/.dotfiles` in place so the symlinks work.
