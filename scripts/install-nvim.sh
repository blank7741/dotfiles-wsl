#!/usr/bin/env bash

set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
source "$SCRIPT_DIR/common.sh"

require_command curl tar sudo

# Load version manifest.
VERSION_FILE="$DOTFILES_DIR/packages/versions.env"
[[ -f "$VERSION_FILE" ]] || die "Version manifest not found"

# shellcheck disable=SC1090
source "$VERSION_FILE"

: "${NEOVIM_VERSION:?NEOVIM_VERSION is not defined}"

# This installer currently targets Ubuntu x86_64.
ARCH="$(uname -m)"

[[ "$ARCH" == "x86_64" ]] ||
    die "Unsupported architecture: $ARCH"

INSTALL_DIR="/opt/nvim-$NEOVIM_VERSION"
LINK_PATH="/usr/local/bin/nvim"

DOWNLOAD_URL="https://github.com/neovim/neovim/releases/download/v${NEOVIM_VERSION}/nvim-linux-x86_64.tar.gz"

TEMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TEMP_DIR"' EXIT

log "Installing Neovim $NEOVIM_VERSION..."

# Check whether the requested version is already installed.
if [[ -x "$INSTALL_DIR/bin/nvim" ]]; then
    INSTALLED_VERSION="$("$INSTALL_DIR/bin/nvim" --version | head -n 1)"

    if [[ "$INSTALLED_VERSION" == "NVIM v$NEOVIM_VERSION" ]]; then
        success "Neovim $NEOVIM_VERSION is already installed."
    else
        die "An unexpected Neovim installation exists at $INSTALL_DIR"
    fi
else
    if [[ -e "$INSTALL_DIR" ]]; then
        die "Installation directory exists but Neovim is missing: $INSTALL_DIR"
    fi

    log "Downloading Neovim..."

    curl -fL --retry 3 "$DOWNLOAD_URL" \
        -o "$TEMP_DIR/nvim.tar.gz"

    log "Extracting Neovim..."

    tar -xzf "$TEMP_DIR/nvim.tar.gz" -C "$TEMP_DIR"

    EXTRACTED_DIR="$TEMP_DIR/nvim-linux-x86_64"

    [[ -x "$EXTRACTED_DIR/bin/nvim" ]] ||
        die "Neovim executable not found in release archive"

    EXTRACTED_VERSION="$("$EXTRACTED_DIR/bin/nvim" --version | head -n 1)"

    [[ "$EXTRACTED_VERSION" == "NVIM v$NEOVIM_VERSION" ]] ||
        die "Downloaded Neovim version mismatch: $EXTRACTED_VERSION"

    sudo install -d /opt

    sudo cp -a "$EXTRACTED_DIR" "$INSTALL_DIR"

    success "Neovim installed in $INSTALL_DIR"
fi

# Create or update the executable symlink.
if [[ -L "$LINK_PATH" ]] &&
   [[ "$(readlink -f "$LINK_PATH")" == "$INSTALL_DIR/bin/nvim" ]]; then
    success "Neovim symlink is already correct."
else
    if [[ -e "$LINK_PATH" || -L "$LINK_PATH" ]]; then
        BACKUP_PATH="${LINK_PATH}.backup.$(date +%Y%m%d_%H%M%S)"

        log "Backing up existing executable: $LINK_PATH"
        sudo mv "$LINK_PATH" "$BACKUP_PATH"
    fi

    sudo ln -s "$INSTALL_DIR/bin/nvim" "$LINK_PATH"
fi

# Final verification.
INSTALLED_VERSION="$(nvim --version | head -n 1)"

[[ "$INSTALLED_VERSION" == "NVIM v$NEOVIM_VERSION" ]] ||
    die "Neovim verification failed: $INSTALLED_VERSION"

success "Neovim $NEOVIM_VERSION installed successfully."

nvim --version | head -n 1
