# shellcheck shell=bash
login_shell() {
    dscl . -read "/Users/$(id -un)" UserShell | awk '{print $2}'
}

setup_login_shell() {
    local fish_path
    fish_path=$(command -v fish) || die "Fish not found."
    if ! grep -Fxq "$fish_path" /etc/shells; then
        info "Registering $fish_path in /etc/shells"
        printf '%s\n' "$fish_path" | sudo tee -a /etc/shells >/dev/null
    fi
    if [[ $(login_shell) != "$fish_path" ]]; then
        info "Changing your login shell to Fish"
        chsh -s "$fish_path"
    fi
    if [[ ! -e "$HOME/.hushlogin" && ! -L "$HOME/.hushlogin" ]]; then
        touch "$HOME/.hushlogin"
    fi
}

# Git writes account details to local files. Include only the shared defaults.
git_included() {
    git config --file "$HOME/.config/git/config" --no-includes --get-all include.path |
        grep -Fxq "$ROOT/config/git/config"
}

setup_git() {
    local cfg="$HOME/.config/git/config"
    if git_included; then return 0; fi
    mkdir -p "$HOME/.config/git"
    if [[ -L "$cfg" ]]; then die "Review the existing symlink at $cfg before editing it."; fi
    if [[ -e "$cfg" ]]; then
        git config --no-includes --file "$cfg" --list >/dev/null || die "Cannot parse $cfg."
        mkdir -p "$BACKUP/.config/git"
        cp -p "$cfg" "$BACKUP/.config/git/config"
    fi
    git config --file "$cfg" --add include.path "$ROOT/config/git/config"
}
