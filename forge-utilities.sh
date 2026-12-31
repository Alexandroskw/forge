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
DOTFILES_URL="https://github.com/Alexandroskw/dotfiles.git"
DOTFILES_DIR="$HOME/.dotfiles"
ALACRITTY_THEMES_URL="https://github.com/alacritty/alacritty-theme.git"
ALACRITTY_THEMES_DIR="$HOME/.config/alacritty/themes/"
TPM_URL="https://github.com/tmux-plugins/tpm.git"
TPM_DIR="$HOME/.tmux/plugins/tpm/"
DRIFT_URL="https://github.com/drift-hq/drift.git"
DRIFT_DIR="$HOME/drift"

# Using the same log file
LOG_FILE="${LOG_FILE:-$(mktemp /tmp/forge_XXXXXX.log)}"

log_message() {
    echo "$(date): $1" | tee -a "$LOG_FILE"
}

# Changing to User home directory
cd "$HOME"

# Verifiying first if 'stow' is installed BEFORE cloning the repo.
for d in stow; do
    if ! command -v "$d" &> /dev/null; then
        log_message "[ERROR] Stow is not installed."
        echo -e "${RED}[ERROR]${NC} Stow is not installed. Exiting the forge..."
        return 1
    fi
done

cloning_repos() {
    local repo_url="$1"
    local dir_target="$2"
    local repo_name="${3:-$dir_target}"

    if [[ -d "$dir_target/.git" ]]; then
        log_message "[WARN] '$repo_name' already cloned."
        echo -e "${YELLOW}[WARN]${NC} $repo_name already cloned."
        return 0
    fi

    if git clone "$repo_url" "$dir_target"; then
        log_message "[OK] Cloned '$repo_name'."
        echo -e "${GREEN}[OK]${NC} Forge of $repo_name was successful"
    else
        log_message "[ERROR] failed to clone '$repo_name'."
        echo -e "${RED}[ERROR]${NC} Failed to clone the $repo_name."
        return 1
    fi
    log_message "[OK] Cloned repo '$repo_name'."
}

# Verifying the existance of the repository
if [[ -d "$DOTFILES_DIR" ]]; then
    log_message "[WARN] Dotfiles repository already cloned."
    echo -e "${YELLOW}[WARN]${NC} Dotfiles repository already cloned."
else
    if git clone "$DOTFILES_URL" "$DOTFILES_DIR"; then
        log_message "[OK] Dotfiles cloned successfully."
        echo -e "${GREEN}[OK]${NC} Dotfiles cloned successfully."
    else
        log_message "[ERROR] Failed to clone the Dotfiles repository."
        echo -e "${RED}[ERROR]${NC} Failed to clone the Dotfiles repository."
        exit 1
    fi
fi

cloning_repos "$ALACRITTY_THEMES_URL" "$ALACRITTY_THEMES_URL" "themes" || exit 1
cloning_repos "$TPM_URL" "$TPM_DIR" "tpm" || exit 1
cloning_repos "$DRIFT_URL" "$DRIFT_DIR" "drift" || exit 1

log_message "[INFO] Moving to the dotfiles directory for apply the stow."
echo -e "${MAGENTA}[INFO]${NC} Moving to the dotfiles directory for apply the stow."
if ! cd "$DOTFILES_DIR"; then
    log_message "[ERROR] Could not change to '$DOTFILES_DIR'."
    echo -e "${RED}[ERROR]${NC} Could not change to '$DOTFILES_DIR'. Exiting the forge..."
    exit 1
fi

# Stow the configs in the dotfiles
for pkg in alacritty nvim ff tmux;do
    if ! stow -d "$DOTFILES_DIR" -t "$HOME" "$pkg"; then
        log_message "[ERROR] Failed to stow: $pkg"
        echo -e "${RED}[ERROR]${NC} Failed to stow: $pkg"
        exit 1
    fi
done

# Special case of .bashrc on dotfiles
if ! stow -d bashrc; then
    BASHRC="$HOME/.bashrc"

    # Verifying if the .bashrc exists and isn't a symlink
    [[ -f "$BASHRC" && ! -L "$BASHRC" ]] || log_message "[ERROR] Failed to stow: bashrc"

    # Making a backup of the original .bashrc file
    BACKUP="$BASHRC.bk"
    mv "$BASHRC" "$BACKUP" || log_message "[ERROR] Can't backup .bashrc"

    # If fails the stow command, it will restore the original file
    if ! stow -d "$DOTFILES_DIR" -t "$HOME" bash; then
        mv "$BACKUP" "$BASHRC"
        log_message "[ERROR] Can't backup '.bashrc'. Restoring the original file."
        echo -e "${RED}[ERROR]${NC} Can't backup '.bashrc'. Restoring the original file."
    fi
fi

log_message "[OK] All dotfiles adopted successfully."
echo -e "${GREEN}[OK]${NC} All dotfiles adopted successfully."

# Installing Rust lang first
if command -v rustup &> /dev/null || [[ -x "$HOME/.cargo/bin/rustup" ]]; then
    log_message "[WARN] Rust already installed."
    echo -e "${YELLOW}[WARN]${NC} Rust already installed. Skipping..."
else
    log_message "[INFO] Installing Rust Lang."
    echo -e "${MAGENTA}[INFO]${NC} Installing Rust Lang."
    if curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh ; then
        log_message "[OK] Rust installed"
        echo -e "${GREEN}[OK]${NC} Rust installed"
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

# Installing Drift Music Player in the PATH
if [[ -z "${DRIFT_DIR:-}" || ! -d "$DRIFT_DIR" ]]; then
    log_message "[ERROR] drift music player not cloned."
    echo -e "${RED}[ERROR]${NC} drift music player not cloned."
    exit 1
fi

if cargo install --path "$DRIFT_DIR"; then
    log_message "[OK] Drift Music Player installed in the PATH successfully."
    echo -e "${GREEN}[OK]${NC} drift music player installed in the ${CYAN}PATH${NC} successfully."
else
    log_message "[ERROR] Drift Music Player can't be installed in the PATH successfully."
    echo -e "${RED}[ERROR]${NC} Drift Music Player can't be installed in the ${CYAN}PATH${NC} successfully."
    exit 1
fi
