# shellcheck shell=bash
find_brew() {
    if command -v brew >/dev/null; then
        command -v brew
    elif [[ -x /opt/homebrew/bin/brew ]]; then
        echo /opt/homebrew/bin/brew
    elif [[ -x /usr/local/bin/brew ]]; then
        echo /usr/local/bin/brew
    else
        return 1
    fi
}

prepare_homebrew() {
    local brew_path
    if ! xcode-select -p >/dev/null 2>&1 || ! xcrun --find clang >/dev/null 2>&1; then
        xcode-select --install || true
        die "Finish the Apple Command Line Tools installation and rerun ./install.sh."
    fi
    if ! brew_path=$(find_brew); then
        info "Installing Homebrew using the official macOS installer"
        curl -fsSL --proto '=https' --retry 2 https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh \
            -o "$WORK/homebrew-install.sh"
        /bin/bash "$WORK/homebrew-install.sh"
        brew_path=$(find_brew) || die "Homebrew was not found after installation."
    fi
    eval "$("$brew_path" shellenv bash)"
    export HOMEBREW_NO_INSTALL_CLEANUP=1
    "$brew_path" bundle install --no-upgrade --file="$ROOT/Brewfile"
}
