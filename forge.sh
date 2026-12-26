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

# Creating a log file
export LOG_FILE=$(mktemp /tmp/forge_XXXXXX.log)

log_message() {
    echo "$(date): $1" | tee -a "$LOG_FILE"
}

# Cleaning the terminal and showing the logo
clear
logo

# Updating the system before starting the forge
echo -e "${YELLOW}[WARN]${NC} Updating the system (your ${RED}password${NC} will be required).\nPlease wait..."
sudo dnf -y upgrade

# Checking the core dependencies before start anything
check_dependencies() {
    # Array of core dependencies
    local dependencies=(git flatpak stow)

    for dependencies in "${dependencies[@]}"; do
        if ! command -v "$dependencies" &> /dev/null; then
            log_message "[ERROR] The dependencies: $dependencies are missing."
            echo -e "${RED}[ERROR]${NC} The dependencies: $dependencies are missing."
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

    for pkg in "${packages[@]}"; do
        if ! is_forged "$pkg"; then
            to_forge+=("$pkg")
        fi
    done

    if [ ${#to_forge[@]} -ne 0 ]; then
        log_message "[INFO] The forge started."
        echo -e "${BLUE}[INFO]${NC} The forge started. ${YELLOW}${to_forge[*]}${NC}"
        # If one or more package are not available, will skip the installation of it and continue with other packages
        if ! sudo dnf install -y --skip-unavailable "${to_forge[@]}"; then
            log_message "[WARN] DNF reported errors installing: ${to_forge[*]}"
            echo -e "${YELLOW}[WARN]${NC} DNF reported errors."
        fi
    fi
}

# Function for install all flatpak packages
forging_flatpaks() {
    local packages=("$@")

    # Installing flatpak if not exists in the system
    flatpak remote-add --if-not-exists flathub \
        https://dl.flathub.org/repo/flathub.flatpakrepo

    # Verifiying if the flatpak are already installed
    for f in "${packages[@]}";do
        if ! flatpak info "$f" &> /dev/null; then
            echo -e "${BLUE}[INFO]${NC} Flatpak $f already installed. Skipping..."
        else
            echo -e "${BLUE}[INFO]${NC} Forging flatpaks: $f"
            if ! flatpak install --noninteractive "$f"; then
                log_message "[WARN] Failed to install flatpak '$f'."
                echo -e "${YELLOW}[WARN]${NC} Failed to install flatpak $f."
            fi
        fi
    done
}

# Verifiying if the core dependencies are installed
check_dependencies

# Installing the missing core dependencies for the forge after checking them
echo -e "${BLUE}[INFO]${NC} Installing base tools: git, stow, flatpak"
if ! sudo dnf install -y git stow flatpak; then
    log_message "[ERROR] Could not install the core tools. Exiting the forge."
    echo -e "${RED}[ERROR]${NC} Could not install the core tools. Exiting the forge."
    exit 1
fi

PACK_CONF="$(dirname "$0")/pack.conf"

# Verifiying the pack.conf file exists
if [[ ! -f "$PACK_CONF" ]]; then
    log_message "[ERROR] The forge cant't start. 'pack.conf' not found."
    echo -e "${RED}[ERROR]${NC} The forge can't start. The ${YELLOW}pack.conf${NC} not found."
    exit 1
fi

# Necessary config file for the instalation
source "$(dirname "$0")/pack.conf"

# Installing the Utilities packages
echo -e "${MAGENTA}󰢛 Forging the system utilities${NC}"
forging_packages "${UTILS[@]}"
log_message "Utilities packages forged"

# Installing the Programming packages
echo -e "${MAGENTA}󰢛 Forging the programming utilities${NC}"
forging_packages "${PROGRAMMING[@]}"
log_message "Programming packages forged"

# Installing the Media packages
echo -e "${MAGENTA}󰢛 Forging the media utilities${NC}"
forging_packages "${MEDIA_UTILS[@]}"
log_message "Media packages forged"

# Installing the Flatpak packages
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
