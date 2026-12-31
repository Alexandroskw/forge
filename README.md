# FORGE
Welcome to the **Forge** installing script for Fedora systems. All automatically and a minimal user intervention.

## The "problem"
Every time I install Fedora in a new computer, I always open the terminal and start typing `sudo dnf install ...`. \
It's so annoying typing every time the same and try to remember what packages I need to install and what I missed, and set all the aliases in the `.bashrc` config.

## The "solution"
Inspired in a YouTube video, I saw what I can automatize the installing of the all my configurations (dotfiles) and packages, running only a one bash script. \
So I decided to try it myself and I made my own bash script to automatize the installation of my [dotfiles](https://www.github.com/Alexandroskw/dotfiles) and packages what I usually use.

## Usage
Clone the repository:

```sh
git clone https://github.com/Alexandroskw/forge.git
```

After cloning the repository, go to the directory: `cd ~/forge` and make `forge.sh` file executable with:

```sh
# Making the 'forge.sh' executable
chmod +x forge.sh
# Executing the script
./forge.sh
```

or

```sh
chmod +x forge.sh && ./forge.sh
```

### Prerequisites
- A fresh Fedora installation
- Internet connection (obviously)
- Your password for **sudo** privileges

---

The script will automatically install all the packages and clone the necessary repositories for the correct function of the configurations.

> [!IMPORTANT]
> The `.bashrc` will be replaced and automatically backedup by the script.

Once the script has finished installing all the packages and cloning the repositories, it will prompt you to reboot the system so that the changes take effect and to avoid any technical issues.
At the same time, the script generates a log file for debugging or in case of an error; it is strongly recommended that you review it before rebooting the system.

### Core packages installed

|   Name    |          What is it          |
| :-------: | ---------------------------- |
| Alacritty | Terminal emulator            |
| TMUX      | Terminal multiplexor         |
| Neovim    | Code editor                  |
| Fastfetch | Fetching system information  |
| Stow      | Manager of farms of symlinks |
