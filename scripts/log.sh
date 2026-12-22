# shellcheck shell=bash
# Test the destination after redirection so errors and normal output can differ.
use_color() {
    [[ -t 1 && ${TERM:-} != dumb && -z ${NO_COLOR+x} ]]
}

log_section() {
    if use_color; then
        printf '\n\033[1m%s\033[0m\n' "$1"
    else
        printf '\n%s\n' "$1"
    fi
}

log_status() {
    local label=$1 message=$2 color='' reset=''
    if use_color; then
        case "$label" in
            OK) color=$'\033[32m' ;;
            Error|FAIL) color=$'\033[1;31m' ;;
            'Back up'|'Backed up'|Backups) color=$'\033[33m' ;;
            *) color=$'\033[36m' ;;
        esac
        reset=$'\033[0m'
    fi
    if [[ "$message" == "$HOME/"* ]]; then
        message="~${message#"$HOME"}"
    fi
    printf '  %s%-10s%s %s\n' "$color" "$label" "$reset" "$message"
}

die() {
    log_status Error "$*" >&2
    exit 1
}
