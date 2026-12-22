# shellcheck shell=bash
login_shell() {
    dscl . -read "/Users/$(id -un)" UserShell | awk '{print $2}'
}

setup_login_shell() {
    local fish_path
    fish_path=$(command -v fish) || die "Fish not found."

    if ! grep -Fxq "$fish_path" /etc/shells; then
        echo "Registering $fish_path in /etc/shells"
        printf '%s\n' "$fish_path" | sudo tee -a /etc/shells >/dev/null
    fi
    if [[ $(login_shell) != "$fish_path" ]]; then
        echo "Changing your login shell to Fish"
        chsh -s "$fish_path"
    fi

    path_exists "$HOME/.hushlogin" || touch "$HOME/.hushlogin"
}

# Git writes account details to local files. Include only the shared defaults.
git_included() {
    git config --file "$HOME/.config/git/config" --no-includes --get-all include.path |
        grep -Fxq "$ROOT/config/git/config"
}

setup_git() {
    local config="$HOME/.config/git/config"
    git_included && return 0
    if [[ -L "$config" ]]; then
        die "Review the existing symlink at $config before editing it."
    fi

    mkdir -p "$HOME/.config/git"
    if [[ -e "$config" ]]; then
        git config --no-includes --file "$config" --list >/dev/null || die "Cannot parse $config."
        mkdir -p "$BACKUP_DIR/.config/git"
        cp -p "$config" "$BACKUP_DIR/.config/git/config"
    fi
    git config --file "$config" --add include.path "$ROOT/config/git/config"
}
