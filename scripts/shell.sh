# shellcheck shell=bash
login_shell() {
    dscl . -read "/Users/$(id -un)" UserShell | awk '{print $2}'
}

setup_login_shell() {
    local fish_path current
    fish_path=$(command -v fish) || die "Fish not found."

    if ! grep -Fxq "$fish_path" /etc/shells; then
        log_status Register "$fish_path in /etc/shells"
        printf '%s\n' "$fish_path" | sudo tee -a /etc/shells >/dev/null
    fi
    current=$(login_shell) || die "Could not read the current login shell."
    if [[ "$current" != "$fish_path" ]]; then
        log_status Change "Login shell to $fish_path"
        chsh -s "$fish_path"
    else
        log_status OK "Fish is already the login shell"
    fi

    if ! path_exists "$HOME/.hushlogin"; then
        touch "$HOME/.hushlogin"
        log_status Created "$HOME/.hushlogin to hide login notices"
    fi
}

# Git writes account details to local files. Include only the shared defaults.
git_included() {
    git config --file "$HOME/.config/git/config" --no-includes --get-all include.path |
        grep -Fxq "$ROOT/config/git/config"
}

setup_git() {
    local config="$HOME/.config/git/config"
    if git_included; then
        log_status OK "Shared Git defaults"
        return 0
    fi
    if [[ -L "$config" ]]; then
        die "Review the existing symlink at $config before editing it."
    fi

    mkdir -p "$HOME/.config/git"
    if [[ -e "$config" ]]; then
        git config --no-includes --file "$config" --list >/dev/null || die "Cannot parse $config."
        mkdir -p "$BACKUP_DIR/.config/git"
        cp -p "$config" "$BACKUP_DIR/.config/git/config"
        log_status "Backed up" "$config"
    fi
    git config --file "$config" --add include.path "$ROOT/config/git/config"
    log_status Included "Shared Git defaults in ~/.config/git/config"
}
