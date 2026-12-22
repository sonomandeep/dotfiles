# shellcheck shell=bash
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

    (( ${#missing[@]} )) || return 0
    case "$mode" in
        preview) printf 'Install %s\n' "${missing[@]}" ;;
        install) vp install -g --ignore-scripts "${missing[@]}" ;;
    esac
}

setup_vite_plus() {
    export VP_SELF_SETUP_NO_MODIFY_PATH=1 VP_SETUP_NODE_VERSION=lts
    # Keep existing version preferences and project pins on later runs.
    if [[ ! -s "$HOME/.config/vite-plus/config.json" ]]; then
        vp env off bun
        vp env off yarn
        vp env on node
        vp env on npm
        vp env on pnpm
        vp env default lts pnpm@latest
    fi
    if [[ ! -r "$HOME/.config/vite-plus/env.fish" ||
          ! -x "$VITE_BIN/node" || ! -x "$VITE_BIN/pnpm" ]]; then
        vp env setup
    fi
    export PATH="$VITE_BIN:$PATH"
    vite_tools install
}
