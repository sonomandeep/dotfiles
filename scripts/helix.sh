# shellcheck shell=bash
# Official Microsoft standalone DAP archive. Keep the two checksums in sync.
JS_DEBUG_VERSION=1.151.0
JS_DEBUG_ARCHIVE=e106f4b93e28240a6d02587709c9b243b866f0fa4a2db3fc44d6e7f69bef27d4
JS_DEBUG_SERVER=b0135c9aed7e8628777fe445720abd6172a1fd96f0833a884d2e72c270d6e217

sha_matches() {
    local file=$1 expected=$2
    [[ -f "$file" ]] || return 1
    printf '%s  %s\n' "$expected" "$file" | shasum -a 256 --check --status --strict
}

debugger_ok() {
    local src="$1/src"
    [[ -f "$src/bootloader.js" && -f "$src/watchdog.js" ]] &&
        sha_matches "$src/dapDebugServer.js" "$JS_DEBUG_SERVER"
}

setup_debugger() {
    local archive="$WORK_DIR/dap.tar.gz"
    local release="https://github.com/microsoft/vscode-js-debug/releases/download/v$JS_DEBUG_VERSION"
    if debugger_ok "$DEBUGGER_DIR"; then
        log_status OK "Microsoft js-debug $JS_DEBUG_VERSION"
        return 0
    fi

    log_status Download "Microsoft js-debug $JS_DEBUG_VERSION"
    curl -fsSL --proto '=https' --retry 2 "$release/js-debug-dap-v$JS_DEBUG_VERSION.tar.gz" -o "$archive"
    sha_matches "$archive" "$JS_DEBUG_ARCHIVE" || die "Debugger archive checksum mismatch."
    tar -xzf "$archive" -C "$WORK_DIR"
    debugger_ok "$WORK_DIR/js-debug" || die "Debugger executable checksum mismatch."

    chmod -R go-w "$WORK_DIR/js-debug"
    mkdir -p "$(dirname "$DEBUGGER_DIR")"
    backup_existing "$DEBUGGER_DIR"
    mv "$WORK_DIR/js-debug" "$DEBUGGER_DIR"
    log_status Installed "Verified Microsoft js-debug $JS_DEBUG_VERSION"
}

# Point Helix directly at the checkout. Escape quotes and backslashes for TOML.
render_languages() {
    local line helpers
    helpers=$(printf '%s' "$ROOT/lib/helix/typescript" | sed 's/[\\"]/\\&/g')
    while IFS= read -r line || [[ -n "$line" ]]; do
        printf '%s\n' "${line//@HELPERS@/$helpers}"
    done < "$ROOT/config/helix/languages.toml.in"
}

setup_languages() {
    local target="$HOME/.config/helix/languages.toml"
    local rendered="$WORK_DIR/languages.toml"
    render_languages > "$rendered"
    if [[ -f "$target" && ! -L "$target" ]] && cmp -s "$target" "$rendered"; then
        log_status OK "$target"
        return 0
    fi
    backup_existing "$target"
    mv "$rendered" "$target"
    log_status Updated "$target"
}
