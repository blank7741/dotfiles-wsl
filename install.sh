#!/usr/bin/env bash

set -Eeuo pipefail

DOTFILES_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"

export DOTFILES_DIR

# Colors and output.
GREEN='\033[0;32m'
BLUE='\033[0;34m'
RED='\033[0;31m'
NC='\033[0m'

log() {
    printf "${BLUE}[INFO]${NC} %s\n" "$*"
}

success() {
    printf "${GREEN}[SUCCESS]${NC} %s\n" "$*"
}

die() {
    printf "${RED}[ERROR]${NC} %s\n" "$*" >&2
    exit 1
}

# Ensure scripts exist.
SCRIPTS=(
    common.sh
    install-apt.sh
    install-zsh.sh
    install-nvm.sh
    install-nvim.sh
    install-tmux.sh
    link-configs.sh
)

for script in "${SCRIPTS[@]}"; do
    [[ -f "$DOTFILES_DIR/scripts/$script" ]] ||
        die "Missing script: scripts/$script"
done

run_step() {
    local script="$1"
    local description="$2"

    printf '\n'
    log "=========================================="
    log "$description"
    log "=========================================="

    bash "$DOTFILES_DIR/scripts/$script"

    success "$description completed."
}

log "Starting dotfiles installation..."
log "Dotfiles directory: $DOTFILES_DIR"

# 1. System packages.
run_step "install-apt.sh" "Installing system packages"

# 2. Zsh and shell plugins.
run_step "install-zsh.sh" "Installing Zsh environment"

# 3. NVM and Node.js.
run_step "install-nvm.sh" "Installing NVM and Node.js"

# 4. Neovim.
run_step "install-nvim.sh" "Installing Neovim"

# 5. Tmux and TPM.
run_step "install-tmux.sh" "Installing Tmux and TPM"

# 6. Link configurations.
run_step "link-configs.sh" "Linking dotfiles with GNU Stow"

# 7. Restore Neovim plugins.
log "Restoring Neovim plugins..."

if command -v nvim >/dev/null 2>&1; then
    nvim --headless "+Lazy! sync" +qa ||
        die "Neovim plugin restoration failed."

    success "Neovim plugins restored."
fi

# 8. Restore Tmux plugins.
TPM_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/tmux/plugins/tpm"

if [[ -x "$TPM_DIR/bin/install_plugins" ]]; then
    log "Installing Tmux plugins..."

    "$TPM_DIR/bin/install_plugins" ||
        die "Tmux plugin installation failed."

    success "Tmux plugins restored."
fi

# 9. Load NVM into this Bash process for verification.
export NVM_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/nvm"

if [[ -s "$NVM_DIR/nvm.sh" ]]; then
    # shellcheck disable=SC1091
    source "$NVM_DIR/nvm.sh"

    nvm use default >/dev/null
fi

# Final verification.
printf '\n'

success "=========================================="
success "Dotfiles installation completed!"
success "=========================================="

printf '\n'
printf 'Installed environment:\n'
printf '  Zsh:  %s\n' "$(zsh --version)"
printf '  NVM:  %s\n' "$(nvm --version)"
printf '  Node: %s\n' "$(node --version)"
printf '  npm:  %s\n' "$(npm --version)"
printf '  nvim: %s\n' "$(nvim --version | head -n 1)"
printf '  tmux: %s\n' "$(tmux -V)"

printf '\n'
log "You can now start your environment."
