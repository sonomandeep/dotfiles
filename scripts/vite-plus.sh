# shellcheck shell=bash
# Keep warnings visible and show the full command output if a step fails.
run_vp() {
    local output status
    output=$(vp "$@") || {
        status=$?
        log_status Error "vp $* failed (exit $status)" >&2
        if [[ -n "$output" ]]; then printf '%s\n' "$output" >&2; fi
        return "$status"
    }
}

vite_tools() {
    local mode=$1 command package
    local -a missing=()
    while read -r command package; do
        [[ -x "$VITE_BIN/$command" ]] || missing+=("$package")
    done <<'TOOLS'
tsc                          typescript@7.1.2
oxlint                       oxlint@1.99.0
oxfmt                        oxfmt@0.84.0
vscode-html-language-server  vscode-langservers-extracted@4.10.0
tailwindcss-language-server  @tailwindcss/language-server@0.16.0
astro-ls                     @astrojs/language-server@2.17.5
yaml-language-server         yaml-language-server@2.0.0
docker-langserver            dockerfile-language-server-nodejs@0.15.0
bash-language-server         bash-language-server@5.8.1
TOOLS

    if (( ${#missing[@]} == 0 )); then
        log_status OK "All global tools are installed"
        return 0
    fi
    case "$mode" in
        preview)
            for package in "${missing[@]}"; do
                log_status Install "$package"
            done
            ;;
        install)
            log_status Install "Missing global tools (${#missing[@]})"
            run_vp install -g --ignore-scripts "${missing[@]}"
            ;;
    esac
}

setup_vite_plus() {
    export VP_SELF_SETUP_NO_MODIFY_PATH=1 VP_SETUP_NODE_VERSION=lts
    # Keep existing version preferences and project pins on later runs.
    if [[ ! -s "$HOME/.config/vite-plus/config.json" ]]; then
        log_status "Set up" "Node.js LTS and pnpm"
        run_vp env off bun
        run_vp env off yarn
        run_vp env on node
        run_vp env on npm
        run_vp env on pnpm
        run_vp env default lts pnpm@latest
    else
        log_status Keep "Existing Node.js and pnpm preferences"
    fi
    if [[ ! -r "$HOME/.config/vite-plus/env.fish" ||
          ! -x "$VITE_BIN/node" || ! -x "$VITE_BIN/pnpm" ]]; then
        log_status "Set up" "Vite+ commands and Fish environment"
        run_vp env setup
    fi
    export PATH="$VITE_BIN:$PATH"
    vite_tools install
}
