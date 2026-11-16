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

logo() {
        cat << "EOF"
        
░▒▓████████▓▒░░▒▓██████▓▒░ ░▒▓███████▓▒░  ░▒▓██████▓▒░ ░▒▓████████▓▒░ 
░▒▓█▓▒░      ░▒▓█▓▒░░▒▓█▓▒░░▒▓█▓▒░░▒▓█▓▒░░▒▓█▓▒░░▒▓█▓▒░░▒▓█▓▒░        
░▒▓█▓▒░      ░▒▓█▓▒░░▒▓█▓▒░░▒▓█▓▒░░▒▓█▓▒░░▒▓█▓▒░       ░▒▓█▓▒░        
░▒▓██████▓▒░ ░▒▓█▓▒░░▒▓█▓▒░░▒▓███████▓▒░ ░▒▓█▓▒▒▓███▓▒░░▒▓██████▓▒░   
░▒▓█▓▒░      ░▒▓█▓▒░░▒▓█▓▒░░▒▓█▓▒░░▒▓█▓▒░░▒▓█▓▒░░▒▓█▓▒░░▒▓█▓▒░        
░▒▓█▓▒░      ░▒▓█▓▒░░▒▓█▓▒░░▒▓█▓▒░░▒▓█▓▒░░▒▓█▓▒░░▒▓█▓▒░░▒▓█▓▒░        
░▒▓█▓▒░       ░▒▓██████▓▒░ ░▒▓█▓▒░░▒▓█▓▒░ ░▒▓██████▓▒░ ░▒▓████████▓▒░ 
                                                                      
EOF
}

export LOG_FILE=$(mktemp /tmp/forge_XXXXXX.log)

log_message() {
    echo "$(date): $1" | tee -a "$LOG_FILE"
}

# Cleaning the terminal and showing the logo
clear
logo

# Updating Fedora
echo -e "${YELLOW}[INFO]${NC} Updating the system (your password will be required). \nPlease wait."
sudo dnf upgrade -y
sudo dnf autoremove -y

# Cleaning the cache of the DNF package system
sudo dnf clean all

check_dependencies() {
    local dependencies=(git stow dnf flatpak rpm)

    for dependencies in "${dependencies[@]}"; do
        if ! command -v "$dependencies" &> /dev/null; then
            log_message "[ERROR] Some dependencies are not installed. Aborting script."
            echo -e "${RED}[ERROR]${NC} '$dependencies' is required but not installed. Exiting the forge"
            exit 1
        fi
    done
}

# The array is "forged" (installed)?
is_forged(){
    rpm -q "$1" &> /dev/null
}

# Function for install all the packages for the pack.conf arrays
forging_packages() {
    local packages=("$@")
    local to_forge=()

    for f in "${packages[@]}"; do
        if ! is_forged "$f"; then
            to_forge+=("$f")
        fi
    done

    if [ ${#to_forge[@]} -ne 0 ]; then
        log_message "Installing process iniciated."
        echo -e "${BLUE}[INFO]${NC} Forge starting. ${YELLOW}${to_forge[*]}${NC}"
        if ! sudo dnf install -y --skip-unavailable "${to_forge[@]}"; then
            log_message "[WARNING] DNF reported errors installing: ${to_forge[*]}"
            echo -e "${YELLOW}[WARNING]${NC} DNF reported errors. Continuing..."
        fi
    fi
}

# Function for install all flatpak packages
forging_flatpaks() {
    local packages=("$@")

    # Installing flatpak if not exists in the system
    flatpak remote-add --if-not-exists flathub \
        https://dl.flathub.org/repo/flathub.flatpakrepo

    for f in "${packages[@]}";do
        if ! flatpak info --user "$f" &> /dev/null; then
            echo -e "${BLUE}[INFO]${NC} Flatpak ${YELLOW}${f}${NC} already installed. Skipping..."
        else
            echo -e "${BLUE}[INFO]${NC} Forging flatpaks: $f"
            if ! flatpak install --user -y --noninteractive flathub "$f"; then
                log_message "[WARNING] Failed to install flatpak '$f'."
                echo -e "${YELLOW}[WARNING]${NC} Could not install $f. Continuing..."
            fi
        fi
    done
}

# Installing the base tools for the forge BEFORE checking them
echo -e "${BLUE}[INFO]${NC} Installing base tools: git, stow flatpak, curl"
if ! sudo dnf install -y git stow flatpak curl; then
    log_message "[ERROR] Could not install the base tools."
    echo -e "${RED}[ERROR]${NC} Could not install the base tools. Exiting the forge."
    exit 1
fi

# Verifiying dependencies after the update
check_dependencies

PACK_CONF="$(dirname "$0")/pack.conf"

# Verifiying the pack.conf exists
if [ ! -f "$PACK_CONF" ]; then
    log_message "[ERROR] 'pack.conf' not found."
    echo -e "${RED}[ERROR]${NC} The forge can't start. The ${YELLOW}pack.conf${NC} not found."
    exit 1
fi

# Necessary arrays for the instalation
source "$(dirname "$0")/pack.conf"

# Installing the packages
echo -e "${MAGENTA}󰢛 Forging the system utilities${NC}"
forging_packages "${UTILS[@]}"
log_message "Utilities packages forged"

echo -e "${MAGENTA}󰢛 Forging the programming utilities${NC}"
forging_packages "${PROGRAMMING[@]}"
log_message "Programming packages forged"

echo -e "${MAGENTA}󰢛 Forging the media utilities${NC}"
forging_packages "${MEDIA_UTILS[@]}"
log_message "Media packages forged"

echo -e "${MAGENTA}󰢛 Forging the flatpaks${NC}"
forging_flatpaks "${FLATPAKS[@]}"
log_message "Flatpaks forged"

# Verifying the existence of folders ".icons", ".themes", ".fonts" for the dotfiles
for dir in "${DIRECTORIES[@]}"; do
    if [ ! -d "$dir" ]; then
        log_message "$dir was created."
        echo -e "${YELLOW}[WARNING]${NC} The directory $dir not existing. Creating..."
        mkdir -p "$dir"
    else
        log_message "$dir already exists. It wasn't created."
        echo -e "${BLUE}[INFO]${NC} The directory already exists. Skipping..."
    fi
done

FORGE_UTILITIES="$(dirname "$0")/forge-utilities.sh"
# Cloning the dotfiles repository and verifying the execution permissions
if [ -f "$FORGE_UTILITIES" ]; then
    chmod +x "$(dirname "$0")/forge-utilities.sh"
    "$FORGE_UTILITIES"
else
    log_message "'forge-utilities.sh' was not found. Dotfiles will not be installed."
    echo -e "${RED}[ERROR]${NC} forge-utilities.sh not found. Skipping the dotfiles configuration..."
fi

# Showing the logo again and a message for reboot the system
logo

echo -e "${GREEN}╔═══════════════════════════════════════════════════════╗${NC}"
echo -e "${GREEN}║               󰢛 The forge is closed 󰢛                 ║${NC}"
echo -e "${GREEN}║                 Reboot your system                    ║${NC}"
echo -e "${GREEN}╚═══════════════════════════════════════════════════════╝${NC}"
echo -e "${BLUE}[INFO]${NC} Log file at: ${LOG_FILE}"
