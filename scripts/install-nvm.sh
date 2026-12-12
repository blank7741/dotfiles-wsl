#!/usr/bin/env bash

set -Eeuo pipefail

# Load shared functions.
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
source "$SCRIPT_DIR/common.sh"

require_command git curl

# Load version manifest.
VERSION_FILE="$DOTFILES_DIR/packages/versions.env"

[[ -f "$VERSION_FILE" ]] || die "Version manifest not found"

# shellcheck disable=SC1090
source "$VERSION_FILE"

: "${NVM_VERSION:?NVM_VERSION is not defined}"
: "${NODE_VERSION:?NODE_VERSION is not defined}"
: "${NPM_VERSION:?NPM_VERSION is not defined}"

# XDG locations.
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
NVM_DIR="$DATA_HOME/nvm"

ensure_dir "$DATA_HOME"

export NVM_DIR

log "Installing NVM $NVM_VERSION..."

# Install NVM if it doesn't exist.
if [[ ! -s "$NVM_DIR/nvm.sh" ]]; then
    if [[ -e "$NVM_DIR" ]]; then
        die "$NVM_DIR exists but nvm.sh is missing. Inspect it before proceeding."
    fi

    git clone \
        --depth 1 \
        --branch "v$NVM_VERSION" \
        https://github.com/nvm-sh/nvm.git \
        "$NVM_DIR"

    success "NVM installed."
else
    success "Existing NVM installation found."
fi

# Load NVM into this script.
# shellcheck disable=SC1091
source "$NVM_DIR/nvm.sh"

# Verify NVM version.
INSTALLED_NVM_VERSION="$(nvm --version)"

if [[ "$INSTALLED_NVM_VERSION" != "$NVM_VERSION" ]]; then
    die "NVM version mismatch. Expected $NVM_VERSION, found $INSTALLED_NVM_VERSION"
fi

success "NVM version: $INSTALLED_NVM_VERSION"

# Install Node.js.
log "Installing Node.js $NODE_VERSION..."

nvm install "$NODE_VERSION"

# Make this the default Node.js version.
nvm alias default "$NODE_VERSION"
nvm use "$NODE_VERSION"

# Verify and install the requested npm version.
CURRENT_NPM_VERSION="$(npm --version)"

if [[ "$CURRENT_NPM_VERSION" != "$NPM_VERSION" ]]; then
    log "Installing npm $NPM_VERSION..."
    npm install --global "npm@$NPM_VERSION"
else
    success "npm $NPM_VERSION is already installed."
fi

# Final verification.
INSTALLED_NODE_VERSION="$(node --version)"
INSTALLED_NPM_VERSION="$(npm --version)"

[[ "$INSTALLED_NODE_VERSION" == "v$NODE_VERSION" ]] ||
    die "Node.js version verification failed."

[[ "$INSTALLED_NPM_VERSION" == "$NPM_VERSION" ]] ||
    die "npm version verification failed."

success "Node.js environment restored successfully."

printf '\n'
printf 'NVM:  %s\n' "$(nvm --version)"
printf 'Node: %s\n' "$(node --version)"
printf 'npm:  %s\n' "$(npm --version)"
printf 'Path: %s\n' "$NVM_DIR"
