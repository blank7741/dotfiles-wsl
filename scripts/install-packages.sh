#!/usr/bin/env bash

set -Eeuo pipefail

# Load shared functions.
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
source "$SCRIPT_DIR/common.sh"

PACKAGE_FILE="$DOTFILES_DIR/packages/apt-packages.txt"

# Validate environment.
require_command apt-get dpkg

if [[ ! -f "$PACKAGE_FILE" ]]; then
    die "Package manifest not found: $PACKAGE_FILE"
fi

# APT requires root privileges.
if [[ "$EUID" -ne 0 ]]; then
    die "Run this script with sudo: sudo $0"
fi

log "Updating APT package indexes..."
apt-get update

# Read package manifest.
packages=()

while IFS= read -r package || [[ -n "$package" ]]; do
    # Remove leading/trailing whitespace.
    package="${package#"${package%%[![:space:]]*}"}"
    package="${package%"${package##*[![:space:]]}"}"

    # Skip empty lines and comments.
    [[ -z "$package" || "$package" == \#* ]] && continue

    packages+=("$package")
done < "$PACKAGE_FILE"

if [[ ${#packages[@]} -eq 0 ]]; then
    warn "No packages found in manifest."
    exit 0
fi

# Identify missing packages.
missing=()

for package in "${packages[@]}"; do
    if dpkg-query -W -f='${Status}' "$package" 2>/dev/null \
        | grep -q '^install ok installed$'; then
        success "$package is already installed"
    else
        missing+=("$package")
    fi
done

# Install missing packages.
if [[ ${#missing[@]} -gt 0 ]]; then
    log "Installing ${#missing[@]} missing packages..."

    apt-get install -y --no-install-recommends "${missing[@]}"
else
    success "All requested packages are already installed."
fi

success "APT package installation completed."
