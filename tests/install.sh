#!/bin/bash
# Local, offline installer checks with a temporary home. No package or shell changes.
set -euo pipefail
cd "$(dirname "$0")/.."
temp=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-test.XXXXXXXX")
trap 'rm -rf -- "$temp"' EXIT
export HOME="$temp/Home With Spaces"
export XDG_CONFIG_HOME="$HOME/.config" XDG_DATA_HOME="$HOME/.local/share"
unset GIT_CONFIG_GLOBAL
mkdir -p "$HOME"
./install.sh --dry-run >/dev/null
[[ -z $(ls -A "$HOME") ]]
if ./install.sh --invalid >/dev/null 2>&1; then exit 1; fi
# Source the same functions, without running the system bootstrap.
source ./install.sh
WORK="$temp/render"
BACKUP="$temp/backups"
mkdir -p "$WORK" "$HOME/.config/fish/conf.d" "$HOME/.config/git" "$HOME/.config/helix"
printf 'private shell\n' > "$HOME/.config/fish/config.fish"
printf 'private editor\n' > "$HOME/.config/helix/languages.toml"
printf 'private login\n' > "$HOME/.config/fish/local.fish"
ln -s ./missing.fish "$HOME/.config/fish/conf.d/go.fish"
git config --file "$HOME/.config/git/config" user.name 'Local fixture'
for pass in 1 2; do
    echo "Link pass $pass"
    each_link install_link
    setup_git
    setup_languages
    each_link check_link
    [[ $PROBLEMS == 0 ]]
    [[ $(git config --global --includes --get core.editor) == hx ]]
    [[ $(git config --file "$HOME/.config/git/config" --get user.name) == 'Local fixture' ]]
    [[ $(git config --file "$HOME/.config/git/config" --get-all include.path | wc -l) -eq 1 ]]
    [[ $(cat "$HOME/.config/fish/local.fish") == 'private login' ]]
    [[ $(readlink "$BACKUP/.config/fish/conf.d/go.fish") == ./missing.fish ]]
    [[ $(cat "$BACKUP/.config/fish/config.fish") == 'private shell' ]]
    [[ $(cat "$BACKUP/.config/helix/languages.toml") == 'private editor' ]]
    [[ $(git config --file "$BACKUP/.config/git/config" --get user.name) == 'Local fixture' ]]
    render_languages | cmp - "$HOME/.config/helix/languages.toml"
    grep -Fq "$HX_DATA/web-format.mjs" "$HOME/.config/helix/languages.toml"
done
for file in config/fish/config.fish config/fish/conf.d/*.fish; do fish -n "$file"; done
if sha_matches "$HOME/.config/fish/local.fish" "$JS_DEBUG_ARCHIVE"; then exit 1; fi
printf 'PASS: preview, backups, Git identity, paths with spaces, checksum rejection and repeat install.\n'
