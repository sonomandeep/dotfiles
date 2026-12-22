# shellcheck shell=bash
# Link each config/... file to the matching ~/.config/... path.
CONFIG_FILES=(
    config/fish/config.fish
    config/fish/conf.d/{editor,go,homebrew,starship,vite-plus,zoxide}.fish
    config/ghostty/config.ghostty
    config/helix/config.toml
    config/helix/themes/ayu_transparent.toml
    config/tmux/tmux.conf
)

check_sources() {
    local file
    for file in "${CONFIG_FILES[@]}" Brewfile config/git/config config/helix/languages.toml.in \
                lib/helix/typescript/{js-dap,messages,ts-lsp,web-format}.mjs; do
        [[ -f "$file" && ! -L "$file" ]] || die "Expected a regular file at $ROOT/$file."
    done
}

# A dangling symlink still occupies its path.
path_exists() {
    [[ -e "$1" || -L "$1" ]]
}

backup_existing() {
    local target=$1 backup
    [[ "$target" == "$HOME/"* ]] || die "Unexpected backup path."
    path_exists "$target" || return 0
    backup="$BACKUP_DIR/${target#"$HOME"/}"
    if path_exists "$backup"; then
        die "Backup path already exists: $backup"
    fi
    mkdir -p "$(dirname "$backup")"
    mv "$target" "$backup"
    log_status "Backed up" "$target"
}

config_links() {
    local mode=$1 file source target unchanged=0
    for file in "${CONFIG_FILES[@]}"; do
        source="$ROOT/$file"
        target="$HOME/.$file"
        if [[ -L "$target" && $(readlink "$target") == "$source" ]]; then
            unchanged=$((unchanged + 1))
            continue
        fi

        case "$mode" in
            preview)
                if path_exists "$target"; then
                    log_status "Back up" "$target"
                fi
                log_status Link "$target"
                ;;
            install)
                mkdir -p "$(dirname "$target")"
                backup_existing "$target"
                ln -s "$source" "$target"
                ;;
            check) problem "Missing or incorrect link ~/.$file" ;;
        esac
    done
    if [[ "$mode" == install ]]; then
        log_status OK "Configuration links ($((${#CONFIG_FILES[@]} - unchanged)) created, $unchanged unchanged)"
    elif [[ "$mode" == preview && $unchanged -gt 0 ]]; then
        log_status OK "$unchanged of ${#CONFIG_FILES[@]} configuration links already in place"
    fi
}
