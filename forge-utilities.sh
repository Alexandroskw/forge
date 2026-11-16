#!/bin/bash

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
BLUE='\033[0;34m'
MAGENTA='\033[0;35m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m' # No Color

# Variables
DOTFILES_URL="https://github.com/alexandroskw/dotfiles"
DOTFILES_DIR="$HOME/.dotfiles"
ALACRITTY_THEMES_URL="https://github.com/alacritty/alacritty-theme"
ALACRITTY_THEMES_DIR="$HOME/.config/alacritty/themes/"
TPM_URL="https://github.com/tmux-plugins/tpm"
TPM_DIR="$HOME/.tmux/plugins/tpm/"

# Using the same log file
LOG_FILE="${LOG_FILE:-$(mktemp /tmp/forge_XXXXXX.log)}"

log_message() {
    echo "$(date): $1" | tee -a "$LOG_FILE"
}

# Changing to User home directory if you are in the Forge directory
cd "$HOME"

# Verifiying first if 'stow' is installed BEFORE cloning the repo.
for d in git stow curl; do
    if ! command -v "$d" &> /dev/null; then
        log_message "[ERROR] Stow not installed."
        echo -e "${RED}[ERROR]${NC} Stow is not installed. Exiting the forge..."
        exit 1
    fi
done

cloning_repos() {
    local repo_url="$1"
    local dir_target="$2"
    local repo_name="${3:-$dir_target}"

    if [ -d "$dir_target" ]; then
        log_message "[INFO] '$repo_name' already cloned."
        echo -e "${YELLOW}[INFO]${NC} The $repo_name already cloned. Skipping..."
        return 0
    fi

    log_message "[INFO] Cloned repo '$repo_name'."

    if git clone "$repo_url" "$dir_target"; then
        log_message "[OK] Cloned '$repo_name'."
        echo -e "${GREEN}[OK]${NC}Forge of $repo_name was sucessful"
    else
        log_message "[ERROR] Failed to cloned '$repo_name'."
        echo -e "${RED}[ERROR]${NC} Failed to clone the $repo_name."
        exit 1
    fi
}

# Verifying the existance of the repository
if [ -d "$DOTFILES_DIR" ]; then
    log_message "[INFO] Dotfiles repo already cloned."
    echo -e "${BLUE}[INFO]${NC} The dotfiles repository already cloned. Skipping..."
else
    if git clone "$DOTFILES_URL" "$DOTFILES_DIR"; then
        log_message "[INFO] Dotfiles cloned successfuly."
        echo -e "${GREEN}[INFO]${NC} Cloning the repo. Wait..."
    else
        log_message "[ERROR] Failed to clone the repo."
        echo -e "${RED}[ERROR]${NC} Failed to clone the dotfiles repo. Exiting the forge..."
        exit 1
    fi
fi

cloning_repos "$ALACRITTY_THEMES_URL" "$ALACRITTY_THEMES_URL" "themes" || exit 1
cloning_repos "$TPM_URL" "$TPM_DIR" "tpm" || exit 1

log_message "[INFO] Moving to the dotfiles directory for apply the symlinks."
if ! cd "$DOTFILES_DIR"; then
    log_message "[ERROR] Could not change to '$DOTFILES_DIR'."
    echo -e "${RED}[ERROR]${NC} Could not change to '$DOTFILES_DIR'. Exiting the forge..."
    exit 1
fi

stow alacritty || { log_message "[ERROR] Failed to stow 'alacritty'."; exit 1; }
stow nvim || { log_message "[ERROR] Failed to stow 'nvim'."; exit 1; }
stow tmux || { log_message "[ERROR] Failed to stow 'tmux'."; exit 1; }
stow Scripts || { log_message "[ERROR] Failed to stow 'Scripts'."; exit 1; }

log_message "[OK] All dotfiles adopted successfully."

# Installing Rust lang first
if command -v rustup &> /dev/null || [ -x "$HOME/.cargo/bin/rustup" ]; then
    echo -e "${BLUE}[INFO]${NC} Rust already installed. Skipping..."
else
    echo -e "${BLUE}[INFO]${NC} Installing Rust Lang"
    if curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh ; then
        log_message "[OK] Rust installed"
    else
        log_message "[ERROR] Failed to install Rust"
        echo -e "${RED}[ERROR]${NC} Failed to install Rust"
    fi
fi

# Installing Starship framework
if command -v starship &> /dev/null || [ -x "$HOME/.local/bin/starship" ]; then
    echo -e "${BLUE}[INFO]${NC} Starship already installed. Skipping..."
else
    echo -e "${BLUE}[INFO]${NC} Installing Starship prompt framework"
    if curl -sS https://starship.rs/install.sh | sh; then
        log_message "[OK] Starship installed"
    else
        log_message "[ERROR] Failed to install Starship"
        echo -e "${RED}[ERROR]${NC} Failed to install Starship"
    fi
fi
