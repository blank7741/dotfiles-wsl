#!/usr/bin/env bash

set -Eeuo pipefail

# Load shared functions.
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
source "$SCRIPT_DIR/common.sh"

# Required commands.
require_command curl
require_command git
require_command zsh
require_command mktemp

# XDG locations.
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
ZSH_DIR="$CONFIG_HOME/zsh"
OMZ_DIR="$ZSH_DIR/ohmyzsh"
CUSTOM_DIR="$OMZ_DIR/custom"
PLUGIN_DIR="$CUSTOM_DIR/plugins"
THEME_DIR="$CUSTOM_DIR/themes"

# Dotfiles configuration.
DOTFILES_DIR="$(dirname "$SCRIPT_DIR")"
DOTFILES_ZSH_DIR="$DOTFILES_DIR/zsh/.config/zsh"
DOTFILES_ZSHRC="$DOTFILES_ZSH_DIR/.zshrc"
DOTFILES_P10K="$DOTFILES_ZSH_DIR/.p10k.zsh"

# Official Oh My Zsh installer.
OMZ_INSTALL_URL="https://install.ohmyz.sh/"

# Back up existing files or directories.
backup_existing() {
    local target="$1"
    local backup
    local timestamp

    if [[ ! -e "$target" && ! -L "$target" ]]; then
        return 0
    fi

    timestamp="$(date +%Y%m%d%H%M%S)"
    backup="${target}.backup.${timestamp}.$$"

    log "Backing up: $target"

    mv -- "$target" "$backup" ||
        die "Failed to back up $target"

    success "Backup created: $backup"
}

# Clone or replace an existing repository.
clone_or_replace() {
    local repo="$1"
    local target="$2"
    local backup=""

    ensure_dir "$(dirname "$target")"

    if [[ -e "$target" || -L "$target" ]]; then
        local timestamp
        timestamp="$(date +%Y%m%d%H%M%S)"
        backup="${target}.backup.${timestamp}.$$"

        log "Replacing existing installation: $target"

        mv -- "$target" "$backup" ||
            die "Failed to back up $target"
    fi

    log "Cloning $repo..."

    if ! git clone --depth 1 "$repo" "$target"; then
        log "Clone failed: $repo"

        rm -rf -- "$target"

        if [[ -n "$backup" && ( -e "$backup" || -L "$backup" ) ]]; then
            mv -- "$backup" "$target" ||
                die "Failed to restore backup: $backup"

            log "Previous installation restored."
        fi

        die "Failed to clone $repo"
    fi

    success "Installed: $target"

    if [[ -n "$backup" ]]; then
        success "Previous installation backed up: $backup"
    fi
}

log "Installing Zsh dependencies..."

# Verify Zsh.
if ! command -v zsh &>/dev/null; then
    die "Zsh is not installed. Install it using your system package manager."
fi

# Verify dotfiles configuration.
[[ -f "$DOTFILES_ZSHRC" ]] ||
    die "Zsh configuration not found: $DOTFILES_ZSHRC"

[[ -f "$DOTFILES_P10K" ]] ||
    die "Powerlevel10k configuration not found: $DOTFILES_P10K"

# Verify the XDG Zsh directory is an intentional symlink.
if [[ ! -L "$ZSH_DIR" ]]; then
    die "Expected $ZSH_DIR to be a symlink to your dotfiles Zsh configuration."
fi

# Verify the symlink points to the expected directory.
if [[ "$(readlink -f "$ZSH_DIR")" != "$(readlink -f "$DOTFILES_ZSH_DIR")" ]]; then
    die "Zsh configuration symlink points to an unexpected location."
fi

success "Zsh dotfiles symlink verified."

# Verify active configuration files.
[[ -f "$ZSH_DIR/.zshrc" ]] ||
    die "Missing .zshrc in $ZSH_DIR"

[[ -f "$ZSH_DIR/.p10k.zsh" ]] ||
    die "Missing .p10k.zsh in $ZSH_DIR"

success "Zsh configuration files verified."

# Download official Oh My Zsh installer.
log "Downloading official Oh My Zsh installer..."

INSTALLER="$(mktemp)"

trap 'rm -f -- "$INSTALLER"' EXIT

if ! curl -fsSL "$OMZ_INSTALL_URL" -o "$INSTALLER"; then
    die "Failed to download Oh My Zsh installer."
fi

# Back up existing Oh My Zsh installation.
backup_existing "$OMZ_DIR"

# Install Oh My Zsh.
log "Running official Oh My Zsh installer..."

if ! ZSH="$OMZ_DIR" \
     ZDOTDIR="$ZSH_DIR" \
     CHSH=no \
     RUNZSH=no \
     sh "$INSTALLER" --unattended; then
    die "Oh My Zsh installation failed. Previous backup was preserved."
fi

success "Oh My Zsh installed successfully."

# Create custom directories.
ensure_dir "$PLUGIN_DIR"
ensure_dir "$THEME_DIR"

# Install Powerlevel10k.
clone_or_replace \
    "https://github.com/romkatv/powerlevel10k.git" \
    "$THEME_DIR/powerlevel10k"

# Install zsh-vi-mode.
clone_or_replace \
    "https://github.com/jeffreytse/zsh-vi-mode.git" \
    "$PLUGIN_DIR/zsh-vi-mode"

# Verify installation.
[[ -f "$OMZ_DIR/oh-my-zsh.sh" ]] ||
    die "Oh My Zsh installation verification failed."

[[ -f "$THEME_DIR/powerlevel10k/powerlevel10k.zsh-theme" ]] ||
    die "Powerlevel10k installation verification failed."

[[ -d "$PLUGIN_DIR/zsh-vi-mode" ]] ||
    die "zsh-vi-mode installation verification failed."

# Installation complete.
success "Zsh dependencies installed successfully."

log "Installation locations:"
printf '  Zsh config: %s\n' "$ZSH_DIR"
printf '  Oh My Zsh:  %s\n' "$OMZ_DIR"
printf '  Plugins:    %s\n' "$PLUGIN_DIR"
printf '  Themes:     %s\n' "$THEME_DIR"

log "Configuration files:"
printf '  .zshrc:     %s/.zshrc\n' "$ZSH_DIR"
printf '  .p10k.zsh:  %s/.p10k.zsh\n' "$ZSH_DIR"

log "Dotfiles source:"
printf '  %s\n' "$DOTFILES_ZSH_DIR"

success "Zsh setup completed!"
