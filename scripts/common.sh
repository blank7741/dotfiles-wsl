#!/usr/bin/env bash

# Shared functions for dotfiles installation scripts.

# Resolve repository location regardless of the current directory.
COMMON_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
DOTFILES_DIR="$(cd -- "$COMMON_DIR/.." && pwd -P)"
HOME_DIR="$HOME"

# Logging
log() {
    printf '[INFO] %s\n' "$*"
}

success() {
    printf '[ OK ] %s\n' "$*"
}

warn() {
    printf '[WARN] %s\n' "$*" >&2
}

error() {
    printf '[ERROR] %s\n' "$*" >&2
}

die() {
    error "$*"
    exit 1
}

# Check whether a command exists.
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Ensure required commands are installed.
require_command() {
    local cmd

    for cmd in "$@"; do
        command_exists "$cmd" || die "Required command not found: $cmd"
    done
}

# Create a directory if it doesn't exist.
ensure_dir() {
    local dir="$1"

    mkdir -p -- "$dir"
}

# Back up an existing file or directory before replacing it.
backup_existing() {
    local target="$1"

    if [[ -e "$target" || -L "$target" ]]; then
        local backup="${target}.backup.$(date +%Y%m%d_%H%M%S)"

        mv -- "$target" "$backup" ||
            die "Failed to back up: $target"

        log "Backed up $target to $backup"
    fi
}

# Run a command with a descriptive log message.
run() {
    log "Running: $*"
    "$@" || die "Command failed: $*"
}
