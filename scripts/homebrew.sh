# shellcheck shell=bash
setup_homebrew() {
    if ! xcode-select -p >/dev/null 2>&1 || ! xcrun --find clang >/dev/null 2>&1; then
        log_status Install "Apple Command Line Tools"
        xcode-select --install || true
        die "Finish the Apple Command Line Tools installation and rerun ./install.sh."
    fi
    log_status OK "Apple Command Line Tools"

    # Search both standard prefixes before the user's login shell is configured.
    export PATH="$PATH:/opt/homebrew/bin:/usr/local/bin"
    if ! command -v brew >/dev/null; then
        local installer="$WORK_DIR/homebrew-install.sh"
        log_status Install "Homebrew using the official macOS installer"
        curl -fsSL --proto '=https' --retry 2 \
            https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh -o "$installer"
        /bin/bash "$installer"
        command -v brew >/dev/null || die "Homebrew was not found after installation."
    fi

    eval "$(brew shellenv bash)"
    log_status Install "Any missing Brewfile packages"
    HOMEBREW_NO_INSTALL_CLEANUP=1 brew bundle install --quiet --no-upgrade --file="$ROOT/Brewfile"
}
