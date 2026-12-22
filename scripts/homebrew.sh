# shellcheck shell=bash
setup_homebrew() {
    if ! xcode-select -p >/dev/null 2>&1 || ! xcrun --find clang >/dev/null 2>&1; then
        xcode-select --install || true
        die "Finish the Apple Command Line Tools installation and rerun ./install.sh."
    fi

    # Search both standard prefixes before the user's login shell is configured.
    export PATH="$PATH:/opt/homebrew/bin:/usr/local/bin"
    if ! command -v brew >/dev/null; then
        local installer="$WORK_DIR/homebrew-install.sh"
        echo "Installing Homebrew using the official macOS installer"
        curl -fsSL --proto '=https' --retry 2 \
            https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh -o "$installer"
        /bin/bash "$installer"
        command -v brew >/dev/null || die "Homebrew was not found after installation."
    fi

    eval "$(brew shellenv bash)"
    HOMEBREW_NO_INSTALL_CLEANUP=1 brew bundle install --no-upgrade --file="$ROOT/Brewfile"
}
