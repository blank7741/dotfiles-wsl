#!/usr/bin/env bash

set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
source "$SCRIPT_DIR/common.sh"

require_command stow

PACKAGES=(npm nvim tmux zsh)

log "Checking dotfiles packages..."

# Verify all packages exist.
for package in "${PACKAGES[@]}"; do
    [[ -d "$DOTFILES_DIR/$package" ]] ||
        die "Missing Stow package: $package"
done

# Back up existing configurations that conflict with Stow.
BACKUP_DIR="$HOME/dotfiles-backup-$(date +%Y%m%d-%H%M%S)"
BACKED_UP=0

backup_path() {
    local path="$1"

    # Handle existing symlinks.
    if [[ -L "$path" ]]; then
        local resolved
        resolved="$(readlink -f "$path")"

        case "$resolved" in
            "$DOTFILES_DIR"/*)
                success "Already linked: $path"
                return 0
                ;;
            *)
                die "Conflicting symlink: $path -> $resolved"
                ;;
        esac
    fi

    # Back up existing files/directories.
    if [[ -e "$path" ]]; then
        if [[ "$BACKED_UP" -eq 0 ]]; then
            ensure_dir "$BACKUP_DIR"
            BACKED_UP=1
        fi

        local destination="$BACKUP_DIR${path#"$HOME"}"

        ensure_dir "$(dirname "$destination")"

        log "Backing up $path"

        mv "$path" "$destination"
    fi
}

# Check paths managed by these Stow packages.
backup_path "$HOME/.zprofile"
backup_path "$HOME/.config/npm"
backup_path "$HOME/.config/nvim"
backup_path "$HOME/.config/tmux"
backup_path "$HOME/.config/zsh"

log "Linking dotfiles with GNU Stow..."

stow \
    --dir="$DOTFILES_DIR" \
    --target="$HOME" \
    npm nvim tmux zsh

success "Dotfiles linked successfully."

if [[ "$BACKED_UP" -eq 1 ]]; then
    printf '\n'
    success "Previous configurations backed up to:"
    printf '  %s\n' "$BACKUP_DIR"
fi

printf '\nLinked configurations:\n'

for path in \
    "$HOME/.zprofile" \
    "$HOME/.config/npm" \
    "$HOME/.config/nvim" \
    "$HOME/.config/tmux" \
    "$HOME/.config/zsh"; do

    if [[ -L "$path" ]]; then
        printf '  %-25s -> %s\n' \
            "$path" "$(readlink "$path")"
    fi
done
