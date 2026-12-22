# shellcheck shell=bash
# Official Microsoft standalone DAP archive. Keep the two checksums in sync.
JS_DEBUG_VERSION=1.151.0
JS_DEBUG_ARCHIVE=e106f4b93e28240a6d02587709c9b243b866f0fa4a2db3fc44d6e7f69bef27d4
JS_DEBUG_SERVER=b0135c9aed7e8628777fe445720abd6172a1fd96f0833a884d2e72c270d6e217

sha_matches() {
    local actual
    [[ -f "$1" ]] || return 1
    actual=$(shasum -a 256 "$1") || return 1
    [[ ${actual%% *} == "$2" ]]
}

debugger_ok() {
    [[ -f "$1/src/bootloader.js" && -f "$1/src/watchdog.js" ]] &&
        sha_matches "$1/src/dapDebugServer.js" "$JS_DEBUG_SERVER"
}

setup_debugger() {
    local target="$HX_DATA/js-debug"
    local url="https://github.com/microsoft/vscode-js-debug/releases/download/v$JS_DEBUG_VERSION"
    if debugger_ok "$target"; then return 0; fi
    info "Downloading Microsoft js-debug $JS_DEBUG_VERSION"
    curl -fsSL --proto '=https' --retry 2 "$url/js-debug-dap-v$JS_DEBUG_VERSION.tar.gz" -o "$WORK/dap.tar.gz"
    sha_matches "$WORK/dap.tar.gz" "$JS_DEBUG_ARCHIVE" || die "Debugger archive checksum mismatch."
    tar -xzf "$WORK/dap.tar.gz" -C "$WORK"
    debugger_ok "$WORK/js-debug" || die "Debugger executable checksum mismatch."
    chmod -R go-w "$WORK/js-debug"
    mkdir -p "$HX_DATA"
    backup_existing "$target"
    mv "$WORK/js-debug" "$target"
}

# TOML double-quoted paths must escape quotes and backslashes, including in HOME.
render_languages() {
    local line escaped
    escaped=$(printf '%s' "$HOME" | sed 's/[\\"]/\\&/g')
    while IFS= read -r line || [[ -n "$line" ]]; do
        printf '%s\n' "${line//@HOME@/$escaped}"
    done < "$ROOT/config/helix/languages.toml.in"
}

setup_languages() {
    local target="$HOME/.config/helix/languages.toml"
    render_languages > "$WORK/languages.toml"
    if [[ -f "$target" && ! -L "$target" ]] && cmp -s "$target" "$WORK/languages.toml"; then
        return 0
    fi
    mkdir -p "$HOME/.config/helix"
    backup_existing "$target"
    mv "$WORK/languages.toml" "$target"
}
