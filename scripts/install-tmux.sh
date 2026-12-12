#!/usr/bin/env bash

set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
source "$SCRIPT_DIR/common.sh"

require_command sudo apt-get

VERSION_FILE="$DOTFILES_DIR/packages/versions.env"
[[ -f "$VERSION_FILE" ]] || die "Version manifest not found"

# shellcheck disable=SC1090
source "$VERSION_FILE"

: "${TMUX_VERSION:?TMUX_VERSION is not defined}"

CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
TPM_DIR="$CONFIG_HOME/tmux/plugins/tpm"

log "Installing Tmux $TMUX_VERSION..."

# Install from Ubuntu repositories.
sudo apt-get update
sudo apt-get install -y tmux

# Verify version.
INSTALLED_VERSION="$(tmux -V | awk '{print $2}')"

[[ "$INSTALLED_VERSION" == "$TMUX_VERSION" ]] ||
    die "Expected Tmux $TMUX_VERSION, found $INSTALLED_VERSION"

success "Tmux $INSTALLED_VERSION installed."

# Install TPM.
log "Installing Tmux Plugin Manager..."

if [[ -d "$TPM_DIR/.git" ]]; then
    success "TPM is already installed."
elif [[ -e "$TPM_DIR" ]]; then
    die "TPM directory exists but is not a Git repository: $TPM_DIR"
else
    ensure_dir "$(dirname "$TPM_DIR")"

    git clone --depth 1 \
        https://github.com/tmux-plugins/tpm.git \
        "$TPM_DIR"
fi

[[ -x "$TPM_DIR/tpm" ]] || die "TPM installation failed."

success "Tmux setup completed."

printf '\nTmux: %s\n' "$(tmux -V)"
printf 'TPM: %s\n' "$TPM_DIR"
