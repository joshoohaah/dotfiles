#!/usr/bin/env bash

###########################
# v7.0.0
# This script installs the dotfiles and runs all other system configuration scripts
# @author Adam Eivy
###########################

cd "$(dirname "${BASH_SOURCE[0]}")" || exit 1

# include my library helpers for colorized echo and require_brew, etc
source ./lib_sh/echos.sh
source ./lib_sh/requirers.sh

if [[ "$(uname -s)" != "Darwin" || "$(uname -m)" != "arm64" ]]; then
  error "this fork supports Apple Silicon Macs only (run it from a native, non-Rosetta terminal)."
  exit 1
fi
if [[ "$(pwd -P)" != "$(cd "$HOME/.dotfiles" 2>/dev/null && pwd -P)" ]]; then
  error "this repo must live at ~/.dotfiles, because the shell config refers to that path."
  exit 1
fi

bot "Hi! I'm going to install tooling and tweak your system settings. Here I go..."

sudo -v
# Keep-alive: update existing sudo time stamp until the script has finished
while true; do sudo -n true; sleep 60; kill -0 "$$" || exit; done 2>/dev/null &

# sudo_local survives macOS updates, unlike edits to /etc/pam.d/sudo
if ! grep -qs '^auth.*pam_tid.so' /etc/pam.d/sudo_local; then
  read -r -p "Use Touch ID for sudo? [y|N] " response
  if [[ $response =~ (yes|y|Y) ]]; then
    echo "auth       sufficient     pam_tid.so" | sudo tee -a /etc/pam.d/sudo_local > /dev/null
    ok "Touch ID enabled for sudo"
  fi
fi

# ###########################################################
# /etc/hosts -- spyware/ad blocking
# ###########################################################
read -r -p "Overwrite /etc/hosts using the StevenBlack hosts project? (optional local entries from ./configs/hosts.local) [y|N] " response
if [[ $response =~ (yes|y|Y) ]];then
    action "cp /etc/hosts /etc/hosts.backup"
    sudo cp /etc/hosts /etc/hosts.backup
    ok
    action "update stevenblack-hosts repo"
    git submodule update --init stevenblack-hosts
    (cd stevenblack-hosts && git pull origin master)
    ok
    if [ -f ./configs/hosts.local ]; then
        action "copy ./configs/hosts.local to stevenblack-hosts/myhosts"
        cp ./configs/hosts.local stevenblack-hosts/myhosts
        ok
    fi
    action "checking python3 and pip3"
    if ! command -v python3 >/dev/null 2>&1; then
        require_brew python
    fi
    if ! command -v pip3 >/dev/null 2>&1; then
        curl -fsSL https://bootstrap.pypa.io/get-pip.py -o get-pip.py
        sudo python3 get-pip.py
        rm get-pip.py
    fi
    action "installing python dependencies from stevenblack-hosts requirements.txt"
    # Create a virtual environment for stevenblack-hosts
    python3 -m venv stevenblack-hosts/venv
    source stevenblack-hosts/venv/bin/activate
    pip install -r stevenblack-hosts/requirements.txt
    deactivate
    action "python3 stevenblack-hosts/updateHostsFile.py --auto --replace"
    source stevenblack-hosts/venv/bin/activate
    python3 stevenblack-hosts/updateHostsFile.py --auto --replace
    deactivate
    ok
    bot "Your /etc/hosts file has been updated. Last version is saved in /etc/hosts.backup"
else
    ok "skipped";
fi

# ###########################################################
# Git Config
# ###########################################################
gitconfig_local="$HOME/.gitconfig.local"
bot "OK, now I am going to set up your git identity in ~/.gitconfig.local:"
read -r -p "Do you want to configure your git identity? [y|N] " update_gitconfig_response
if [[ $update_gitconfig_response =~ (yes|y|Y) ]]; then
  if [[ -f "$gitconfig_local" ]] && grep -q '^\[user\]' "$gitconfig_local"; then
    ok "~/.gitconfig.local already defines your git identity; leaving it untouched."
  else
      read -r -p "What is your git username? " githubuser

    fullname=`osascript -e "long user name of (system info)"`

    if [[ -n "$fullname" ]];then
      lastname=$(echo $fullname | awk '{print $2}');
      firstname=$(echo $fullname | awk '{print $1}');
    fi

    if [[ -z $lastname ]]; then
      lastname=`dscl . -read /Users/$(whoami) | grep LastName | sed "s/LastName: //"`
    fi
    if [[ -z $firstname ]]; then
      firstname=`dscl . -read /Users/$(whoami) | grep FirstName | sed "s/FirstName: //"`
    fi
    email=`dscl . -read /Users/$(whoami)  | grep EMailAddress | sed "s/EMailAddress: //"`

    if [[ ! "$firstname" ]]; then
      response='n'
    else
      echo -e "I see that your full name is $COL_YELLOW$firstname $lastname$COL_RESET"
      read -r -p "Is this correct? [Y|n] " response
    fi

    if [[ $response =~ ^(no|n|N) ]]; then
      read -r -p "What is your first name? " firstname
      read -r -p "What is your last name? " lastname
    fi
    fullname="$firstname $lastname"

    bot "Great $fullname, "

    if [[ ! $email ]]; then
      response='n'
    else
      echo -e "The best I can make out, your email address is $COL_YELLOW$email$COL_RESET"
      read -r -p "Is this correct? [Y|n] " response
    fi

    if [[ $response =~ ^(no|n|N) ]]; then
      read -r -p "What is your email? " email
      if [[ ! $email ]];then
        error "you must provide an email to configure .gitconfig"
        exit 1
      fi
    fi


    running "writing your git identity to $gitconfig_local ($COL_YELLOW$fullname, $email, $githubuser$COL_RESET)"

    cat > "$gitconfig_local" <<EOF
# Local git identity — NOT tracked by the dotfiles repo.
# Generated by install.sh; edit freely. Pulled in via [include] in ~/.gitconfig.
[user]
	name = $fullname
	email = $email
[github]
	user = $githubuser
EOF
    ok
  fi
else
  ok "skipped git identity setup.";
fi

# ###########################################################
# Install non-brew various tools (PRE-BREW Installs)
# ###########################################################

bot "ensuring build/install tools are available"
if ! xcode-select --print-path &> /dev/null; then

    # Prompt user to install the XCode Command Line Tools
    xcode-select --install &> /dev/null

    # - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

    # Wait until the XCode Command Line Tools are installed
    until xcode-select --print-path &> /dev/null; do
        sleep 5
    done

    print_result $? ' XCode Command Line Tools Installed'

fi

# ###########################################################
# install homebrew (CLI Packages)
# ###########################################################
running "checking homebrew..."
if [ -x "/opt/homebrew/bin/brew" ]; then
  export PATH="/opt/homebrew/bin:$PATH"
fi

if ! command -v brew >/dev/null 2>&1; then
  action "installing homebrew"
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  if [[ $? != 0 ]]; then
    error "unable to install homebrew, script $0 abort!"
    exit 2
  fi
  eval "$(/opt/homebrew/bin/brew shellenv)"
  $BREW_CMD analytics off
else
  ok
  bot "Homebrew"
  read -r -p "run brew update && upgrade? [y|N] " response
  if [[ $response =~ (y|yes|Y) ]]; then
    action "updating homebrew..."
    $BREW_CMD update
    ok "homebrew updated"
    action "upgrading brew packages..."
    $BREW_CMD upgrade
    ok "brews upgraded"
  else
    ok "skipped brew package upgrades."
  fi
fi

# Just to avoid a potential bug
mkdir -p ~/Library/Caches/Homebrew/Formula
$BREW_CMD doctor

# Needed by .zshrc and .vimrc; missing after a clone without --recurse-submodules
running "oh-my-zsh and Vundle submodules"
if ! git submodule update --init oh-my-zsh homedir/.vim/bundle/Vundle.vim; then
  error "could not fetch the submodules .zshrc and .vimrc need"
  exit 1
fi
ok

bot "Dotfiles Setup"
read -r -p "symlink ./homedir/* files in ~/ (these are the dotfiles)? [y|N] " response
if [[ $response =~ (y|yes|Y) ]]; then
  bot "creating symlinks for project dotfiles..."
  pushd homedir > /dev/null 2>&1
  now=$(date +"%Y.%m.%d.%H.%M.%S")

  for file in .*; do
    if [[ $file == "." || $file == ".." ]]; then
      continue
    fi
    # .gitignore is NOT symlinked into ~/: it is the shared baseline that seeds
    # the machine-local ~/.gitignore.local (git's core.excludesfile). See the
    # "Machine-local override files" step below.
    if [[ $file == ".gitignore" ]]; then
      continue
    fi
    running "~/$file"
    # if the file exists:
    if [[ -e ~/$file ]]; then
        mkdir -p ~/.dotfiles_backup/$now
        mv ~/$file ~/.dotfiles_backup/$now/$file
        echo "backup saved as ~/.dotfiles_backup/$now/$file"
    fi
    # symlink might still exist
    unlink ~/$file > /dev/null 2>&1
    # create the link
    ln -s ~/.dotfiles/homedir/$file ~/$file
    echo -en '\tlinked';ok
  done

  popd > /dev/null 2>&1
fi

# ###########################################################
# Machine-local override files
# ###########################################################
# These untracked files let each machine add private/proprietary settings that
# must not be committed or synced to other machines. They are seeded once and
# then owned by you (install.sh never overwrites them).
bot "Setting up machine-local override files (~/.zshrc.local, ~/.gitignore.local)"

# ~/.gitignore.local is git's core.excludesfile (see homedir/.gitconfig). Seed it
# from the shared baseline so the defaults still apply, then you can append your
# own machine-local ignores below the marker.
gitignore_local="$HOME/.gitignore.local"
if [ ! -f "$gitignore_local" ]; then
  running "seeding ~/.gitignore.local from the shared baseline (homedir/.gitignore)"
  {
    cat ./homedir/.gitignore
    echo ""
    echo "# ----------------------------------------------------------------------"
    echo "# Machine-local ignores below — NOT tracked, NOT synced to other machines."
    echo "# Add private/proprietary entries here (e.g. internal tool directories)."
    echo "# ----------------------------------------------------------------------"
  } >"$gitignore_local"
  ok
else
  ok "~/.gitignore.local already exists; leaving it untouched"
fi

# ~/.zshrc.local is sourced at the end of ~/.zshrc.
zshrc_local="$HOME/.zshrc.local"
if [ ! -f "$zshrc_local" ]; then
  running "creating ~/.zshrc.local for machine-local shell settings"
  {
    echo "# Machine-local zsh settings — NOT tracked, NOT synced to other machines."
    echo "# Sourced at the end of ~/.zshrc. Add private/proprietary settings here."
  } >"$zshrc_local"
  ok
else
  ok "~/.zshrc.local already exists; leaving it untouched"
fi

bot "VIM Setup"
read -r -p "Do you want to install vim plugins now? [y|N] " response
if [[ $response =~ (y|yes|Y) ]];then
  bot "Installing vim plugins"
  # cmake is required to compile vim bundle YouCompleteMe
  # require_brew cmake
  vim +PluginInstall +qall > /dev/null 2>&1
  ok
else
  ok "skipped. Install by running :PluginInstall within vim"
fi


read -r -p "Install fonts? [y|N] " response
if [[ $response =~ (y|yes|Y) ]];then
  bot "installing fonts"
  # Nerd Font: has the icons starship uses. Select "Hack Nerd Font" in your terminal.
  require_cask font-hack-nerd-font
  ok
fi


#####################################
# Install packages from simple list files
# with built-in bash prompts
#####################################

bot "installing packages from software configuration files..."

# Function to install packages from list files
install_packages() {
    local list_file=$1
    local install_cmd=$2
    local name=$3
    
    if [[ ! -f "software/$list_file" ]]; then
        action "skipping $name (software/$list_file not found)"
        return
    fi
    
    # Check if file has any non-comment, non-empty lines
    if ! grep -v '^[[:space:]]*#' "software/$list_file" | grep -v '^[[:space:]]*$' > /dev/null 2>&1; then
        action "skipping $name (no packages defined)"
        return
    fi
    
    read -r -p "Do you want to install $name? [y|N] " response
    if [[ $response =~ (y|yes|Y) ]]; then
        action "installing $name"
        # The list is on fd 3 so an installer that reads stdin cannot swallow it
        while IFS= read -r package <&3 || [[ -n "$package" ]]; do
            # Skip comments and empty lines
            [[ $package =~ ^[[:space:]]*# ]] && continue
            [[ -z "${package// }" ]] && continue
            
            $install_cmd "$package"
        done 3< "software/$list_file"
    else
        action "skipping $name installation"
    fi
}

# Install each package type
install_packages "brew.list" "require_brew" "Homebrew utilities"
install_packages "cask.list" "require_cask" "Homebrew desktop apps" 

# Language runtimes and Terraform, at the versions in configs/mise.toml
read -r -p "Do you want to install language runtimes and Terraform with mise? [y|N] " response
if [[ $response =~ (y|yes|Y) ]]; then
  require_brew mise
  export MISE_GLOBAL_CONFIG_FILE="$PWD/configs/mise.toml"
  mise install || FAILED_PACKAGES+=("mise tools")
fi

install_packages "npm.list" "require_npm" "NPM global packages"
install_packages "mas.list" "require_mas" "Mac App Store apps"
install_packages "gem.list" "require_gem" "Ruby gems"

# Containers run inside a small Linux VM on macOS. kind works best with a rootful one.
if command -v podman >/dev/null 2>&1 && ! podman machine inspect >/dev/null 2>&1; then
  read -r -p "Create and start the Podman machine (downloads a Linux VM)? [y|N] " response
  if [[ $response =~ (y|yes|Y) ]]; then
    podman machine init --rootful --now || FAILED_PACKAGES+=("podman machine")
  fi
fi

if [[ ${#FAILED_PACKAGES[@]} -gt 0 ]]; then
  warn "these did not install; fix and re-run: ${FAILED_PACKAGES[*]}"
fi

running "cleanup homebrew"
$BREW_CMD cleanup > /dev/null 2>&1
ok

bot "Mouse and Spotlight"
configure_app_switching=0
read -r -p "Enable Alt+Tab app switching with free Karabiner-Elements (requires macOS permissions)? [y|N] " response
if [[ $response =~ (y|yes|Y) ]]; then
  if require_cask karabiner-elements; then
    configure_app_switching=1
  fi
fi
read -r -p "Use Windows-style scrolling, Alt+Space for Spotlight and Alt+Shift+S for clippings? [y|N] " response
if [[ $response =~ (y|yes|Y) ]]; then
  ./scripts/setup-input.sh || warn "could not apply the input settings; run ./scripts/setup-input.sh to retry"
fi

read -r -p "Swap Control and Command on an external keyboard, so Ctrl+C and Ctrl+F work like Windows? [y|N] " response
if [[ $response =~ (y|yes|Y) ]]; then
  ./scripts/swap-ctrl-command.py || warn "keyboard not changed; run ./scripts/swap-ctrl-command.py to retry"
fi

if [[ $configure_app_switching -eq 1 ]]; then
  /usr/bin/python3 ./scripts/setup-app-switching.py --sync-control-command || warn "could not configure keyboard shortcuts; run python3 ./scripts/setup-app-switching.py --sync-control-command to retry"
fi

bot "OS Configuration"
read -r -p "Do you want to update the system configurations? [y|N] " response
if [[ -z $response || $response =~ ^(n|N) ]]; then
  bot "All done"
  exit
fi

###############################################################################
bot "Configuring General System UI/UX..."
###############################################################################
# Close any open System Preferences panes, to prevent them from overriding
# settings we're about to change
running "closing System Settings to prevent issues with automated changes"
osascript -e 'tell application "System Settings" to quit'
ok

##############################################################################
# Security                                                                   #
##############################################################################
# Based on:
# https://github.com/drduh/macOS-Security-and-Privacy-Guide
# https://benchmarks.cisecurity.org/tools2/osx/CIS_Apple_OSX_10.12_Benchmark_v1.0.0.pdf

# macOS 15+ ignores the old com.apple.alf defaults, so use Apple's CLI.
firewall=/usr/libexec/ApplicationFirewall/socketfilterfw
sudo "$firewall" --setglobalstate on
# No response to ICMP / ping requests
sudo "$firewall" --setstealthmode on

# Disable IR remote control
#sudo defaults write /Library/Preferences/com.apple.driver.AppleIRController DeviceEnabled -bool false

# Turn Bluetooth off completely
#sudo defaults write /Library/Preferences/com.apple.Bluetooth ControllerPowerState -int 0
#sudo launchctl unload /System/Library/LaunchDaemons/com.apple.blued.plist
#sudo launchctl load /System/Library/LaunchDaemons/com.apple.blued.plist

# Disable wifi captive portal
#sudo defaults write /Library/Preferences/SystemConfiguration/com.apple.captive.control Active -bool false

# Disable remote apple events
sudo systemsetup -setremoteappleevents off || warn "needs Full Disk Access for your terminal"

# Disable remote login
sudo systemsetup -f -setremotelogin off || warn "needs Full Disk Access for your terminal"

# Disable wake-on LAN
sudo pmset -a womp 0

# Disable file-sharing via AFP or SMB
# sudo launchctl unload -w /System/Library/LaunchDaemons/com.apple.AppleFileServer.plist
# sudo launchctl unload -w /System/Library/LaunchDaemons/com.apple.smbd.plist

# Display login window as name and password
#sudo defaults write /Library/Preferences/com.apple.loginwindow SHOWFULLNAME -bool true

# Do not show password hints
#sudo defaults write /Library/Preferences/com.apple.loginwindow RetriesUntilHint -int 0

# Disable guest account login
sudo defaults write /Library/Preferences/com.apple.loginwindow GuestEnabled -bool false

# Automatically lock the login keychain for inactivity after 6 hours
#security set-keychain-settings -t 21600 -l ~/Library/Keychains/login.keychain

# Destroy FileVault key when going into standby mode, forcing a re-auth.
# Source: https://web.archive.org/web/20160114141929/http://training.apple.com/pdf/WP_FileVault2.pdf
#sudo pmset destroyfvkeyonstandby 1

# Disable Bonjour multicast advertisements
#sudo defaults write /Library/Preferences/com.apple.mDNSResponder.plist NoMulticastAdvertisements -bool true

# Disable diagnostic reports
#sudo launchctl unload -w /System/Library/LaunchDaemons/com.apple.SubmitDiagInfo.plist

# Log authentication events for 90 days
#sudo perl -p -i -e 's/rotate=seq file_max=5M all_max=20M/rotate=utc file_max=5M ttl=90/g' "/etc/asl/com.apple.authd"

# Log installation events for a year
#sudo perl -p -i -e 's/format=bsd/format=bsd mode=0640 rotate=utc compress file_max=5M ttl=365/g' "/etc/asl/com.apple.install"

# Increase the retention time for system.log and secure.log
#sudo perl -p -i -e 's/\/var\/log\/wtmp.*$/\/var\/log\/wtmp   \t\t\t640\ \ 31\    *\t\@hh24\ \J/g' "/etc/newsyslog.conf"

# Keep a log of kernel events for 30 days
#sudo perl -p -i -e 's|flags:lo,aa|flags:lo,aa,ad,fd,fm,-all,^-fa,^-fc,^-cl|g' /private/etc/security/audit_control
#sudo perl -p -i -e 's|filesz:2M|filesz:10M|g' /private/etc/security/audit_control
#sudo perl -p -i -e 's|expire-after:10M|expire-after: 30d |g' /private/etc/security/audit_control

# Disable the “Are you sure you want to open this application?” dialog
# defaults write com.apple.LaunchServices LSQuarantine -bool false

###############################################################################
# SSD-specific tweaks                                                         #
###############################################################################

# disablelocal is no longer used, check man tmutil for more info
# running "Disable local Time Machine snapshots"
# sudo tmutil disablelocal;ok

# running "Disable hibernation (speeds up entering sleep mode)"
# sudo pmset -a hibernatemode 0;ok

# running "Remove the sleep image file to save disk space"
# sudo rm -rf /Private/var/vm/sleepimage;ok
# running "Create a zero-byte file instead"
# sudo touch /Private/var/vm/sleepimage;ok
# running "…and make sure it can't be rewritten"
# sudo chflags uchg /Private/var/vm/sleepimage;ok

#running "Disable the sudden motion sensor as it's not useful for SSDs"
# sudo pmset -a sms 0;ok

################################################
# Optional / Experimental                      #
################################################

# running "Set computer name (as done via System Preferences → Sharing)"
# sudo scutil --set ComputerName "antic"
# sudo scutil --set HostName "antic"
# sudo scutil --set LocalHostName "antic"
# sudo defaults write /Library/Preferences/SystemConfiguration/com.apple.smb.server NetBIOSName -string "antic"

#setting up the computer label & name
read -r -p "Computer label, e.g. Paul's MacBook Pro (blank keeps the current one): " mac_os_label
if [[ -n "$mac_os_label" ]]; then
  sudo scutil --set ComputerName "$mac_os_label"
fi
read -r -p "Host name, e.g. paul-macbook-pro (blank keeps the current one): " mac_os_name
if [[ -n "$mac_os_name" ]]; then
  sudo scutil --set HostName "$mac_os_name"
  sudo scutil --set LocalHostName "$mac_os_name"
  sudo defaults write /Library/Preferences/SystemConfiguration/com.apple.smb.server NetBIOSName -string "$mac_os_name"
fi

# running "Disable smooth scrolling"
# (Uncomment if you're on an older Mac that messes up the animation)
# defaults write NSGlobalDomain NSScrollAnimationEnabled -bool false;ok

# running "Disable Resume system-wide"
# defaults write NSGlobalDomain NSQuitAlwaysKeepsWindows -bool false;ok
# TODO: might want to enable this again and set specific apps that this works great for
# e.g. defaults write com.microsoft.word NSQuitAlwaysKeepsWindows -bool true

# running "Fix for the ancient UTF-8 bug in QuickLook (http://mths.be/bbo)""
# # Commented out, as this is known to cause problems in various Adobe apps :(
# # See https://github.com/mathiasbynens/dotfiles/issues/237
# echo "0x08000100:0" > ~/.CFUserTextEncoding;ok

# running "Stop iTunes from responding to the keyboard media keys"
# launchctl unload -w /System/Library/LaunchAgents/com.apple.rcd.plist 2> /dev/null;ok

# running "Show icons for hard drives, servers, and removable media on the desktop"
# defaults write com.apple.finder ShowExternalHardDrivesOnDesktop -bool true
# defaults write com.apple.finder ShowHardDrivesOnDesktop -bool true
# defaults write com.apple.finder ShowMountedServersOnDesktop -bool true
# defaults write com.apple.finder ShowRemovableMediaOnDesktop -bool true;ok

# running "Enable the MacBook Air SuperDrive on any Mac"
# sudo nvram boot-args="mbasd=1";ok

# running "Remove Dropbox's green checkmark icons in Finder"
# file=/Applications/Dropbox.app/Contents/Resources/emblem-dropbox-uptodate.icns
# [ -e "${file}" ] && mv -f "${file}" "${file}.bak";ok

# running "Wipe all (default) app icons from the Dock"
# # This is only really useful when setting up a new Mac, or if you don't use
# # the Dock to launch apps.
# defaults write com.apple.dock persistent-apps -array "";ok

#running "Enable the 2D Dock"
#defaults write com.apple.dock no-glass -bool true;ok

#running "Disable the Launchpad gesture (pinch with thumb and three fingers)"
#defaults write com.apple.dock showLaunchpadGestureEnabled -int 0;ok

#running "Add a spacer to the left side of the Dock (where the applications are)"
#defaults write com.apple.dock persistent-apps -array-add '{tile-data={}; tile-type="spacer-tile";}';ok
#running "Add a spacer to the right side of the Dock (where the Trash is)"
#defaults write com.apple.dock persistent-others -array-add '{tile-data={}; tile-type="spacer-tile";}';ok


################################################
bot "Standard System Changes"
################################################
running "allow 'locate' command"
sudo launchctl load -w /System/Library/LaunchDaemons/com.apple.locate.plist > /dev/null 2>&1;ok

# running "Set standby delay to 24 hours (default is 1 hour)"
# sudo pmset -a standbydelayhigh 86400
# sudo pmset -a standbydelaylow 86400;ok

running "Disable the sound effects on boot"
sudo nvram StartupMute=%01;ok

# running "Set highlight color to green"
# defaults write NSGlobalDomain AppleHighlightColor -string "0.764700 0.976500 0.568600";ok

# running "Always show scrollbars"
# defaults write NSGlobalDomain AppleShowScrollBars -string "Always";ok
# Possible values: `WhenScrolling`, `Automatic` and `Always`

running "Expand save panel by default"
defaults write NSGlobalDomain NSNavPanelExpandedStateForSaveMode -bool true
defaults write NSGlobalDomain NSNavPanelExpandedStateForSaveMode2 -bool true;ok

running "Expand print panel by default"
defaults write NSGlobalDomain PMPrintingExpandedStateForPrint -bool true
defaults write NSGlobalDomain PMPrintingExpandedStateForPrint2 -bool true;ok

running "Save to disk (not to iCloud) by default"
defaults write NSGlobalDomain NSDocumentSaveNewDocumentsToCloud -bool false;ok

running "Automatically quit printer app once the print jobs complete"
defaults write com.apple.print.PrintingPrefs "Quit When Finished" -bool true;ok

running "Display ASCII control characters using caret notation in standard text views"
# Try e.g. `cd /tmp; unidecode "\x{0000}" > cc.txt; open -e cc.txt`
defaults write NSGlobalDomain NSTextShowsControlCharacters -bool true;ok

running "Disable the crash reporter"
defaults write com.apple.CrashReporter DialogType -string "none";ok

#running "Reveal IP, hostname, OS, etc. when clicking clock in login window"
#sudo defaults write /Library/Preferences/com.apple.loginwindow AdminHostInfo HostName;ok

# running "Disable Notification Center and remove the menu bar icon"
# launchctl unload -w /System/Library/LaunchAgents/com.apple.notificationcenterui.plist > /dev/null 2>&1;ok

running "Disable smart quotes as they're annoying when typing code"
defaults write NSGlobalDomain NSAutomaticQuoteSubstitutionEnabled -bool false;ok

running "Disable smart dashes as they're annoying when typing code"
defaults write NSGlobalDomain NSAutomaticDashSubstitutionEnabled -bool false;ok


###############################################################################
bot "Trackpad, mouse, keyboard, Bluetooth accessories, and input"
###############################################################################

# running "Trackpad: enable tap to click for this user and for the login screen"
# defaults write com.apple.driver.AppleBluetoothMultitouch.trackpad Clicking -bool true
# defaults write com.apple.AppleMultitouchTrackpad Clicking -bool true
# defaults -currentHost write NSGlobalDomain com.apple.mouse.tapBehavior -int 1
# defaults write NSGlobalDomain com.apple.mouse.tapBehavior -int 1;ok

# running "Trackpad: map bottom right corner to right-click"
# defaults write com.apple.driver.AppleBluetoothMultitouch.trackpad TrackpadCornerSecondaryClick -int 2
# defaults write com.apple.driver.AppleBluetoothMultitouch.trackpad TrackpadRightClick -bool true
# defaults -currentHost write NSGlobalDomain com.apple.trackpad.trackpadCornerClickBehavior -int 1
# defaults -currentHost write NSGlobalDomain com.apple.trackpad.enableSecondaryClick -bool true
# defaults write com.apple.AppleMultitouchTrackpad TrackpadCornerSecondaryClick -int 2
# defaults write com.apple.AppleMultitouchTrackpad TrackpadRightClick -bool true;ok

# running "Disable 'natural' (Lion-style) scrolling"
# defaults write NSGlobalDomain com.apple.swipescrolldirection -bool false;ok

# running "Increase sound quality for Bluetooth headphones/headsets"
# defaults write com.apple.BluetoothAudioAgent "Apple Bitpool Max (editable)" 80
# defaults write com.apple.BluetoothAudioAgent "Apple Bitpool Min (editable)" 80
# defaults write com.apple.BluetoothAudioAgent "Apple Initial Bitpool (editable)" 80
# defaults write com.apple.BluetoothAudioAgent "Apple Initial Bitpool Min (editable)" 80
# defaults write com.apple.BluetoothAudioAgent "Negotiated Bitpool" 80
# defaults write com.apple.BluetoothAudioAgent "Negotiated Bitpool Max" 80
# defaults write com.apple.BluetoothAudioAgent "Negotiated Bitpool Min" 80;ok

# running "Enable full keyboard access for all controls (e.g. enable Tab in modal dialogs)"
# defaults write NSGlobalDomain AppleKeyboardUIMode -int 3;ok

# running "Use scroll gesture with the Ctrl (^) modifier key to zoom"
# defaults write com.apple.universalaccess closeViewScrollWheelToggle -bool true
# defaults write com.apple.universalaccess HIDScrollZoomModifierMask -int 262144;ok
# running "Follow the keyboard focus while zoomed in"
# defaults write com.apple.universalaccess closeViewZoomFollowsFocus -bool true;ok

# running "Disable press-and-hold for keys in favor of key repeat"
# defaults write NSGlobalDomain ApplePressAndHoldEnabled -bool false;ok

# running "Set a blazingly fast keyboard repeat rate"
# defaults write NSGlobalDomain KeyRepeat -int 2
# defaults write NSGlobalDomain InitialKeyRepeat -int 10;ok

# running "Disable auto-correct"
# defaults write NSGlobalDomain NSAutomaticSpellingCorrectionEnabled -bool false;ok

###############################################################################
bot "Configuring the Screen"
###############################################################################

# running "Require password immediately after sleep or screen saver begins"
# sysadminctl -screenLock immediate -password -;ok

running "Save screenshots to ~/Pictures/Screenshots"
mkdir -p "${HOME}/Pictures/Screenshots"
defaults write com.apple.screencapture location -string "${HOME}/Pictures/Screenshots";ok

# running "Save screenshots in PNG format (other options: BMP, GIF, JPG, PDF, TIFF)"
# defaults write com.apple.screencapture type -string "png";ok

# running "Disable shadow in screenshots"
# defaults write com.apple.screencapture disable-shadow -bool true;ok

# running "Enable subpixel font rendering on non-Apple LCDs"
# defaults write NSGlobalDomain AppleFontSmoothing -int 2;ok

# running "Enable HiDPI display modes (requires restart)"
# sudo defaults write /Library/Preferences/com.apple.windowserver DisplayResolutionEnabled -bool true;ok

###############################################################################
bot "Finder Configs"
###############################################################################

# running "Keep folders on top when sorting by name (version 10.12 and later)"
# defaults write com.apple.finder _FXSortFoldersFirst -bool true

running "Allow quitting via ⌘ + Q; doing so will also hide desktop icons"
defaults write com.apple.finder QuitMenuItem -bool true;ok

# running "Disable window animations and Get Info animations"
# defaults write com.apple.finder DisableAllAnimations -bool true;ok

# running "Set Desktop as the default location for new Finder windows"
# # For other paths, use 'PfLo' and 'file:///full/path/here/'
# defaults write com.apple.finder NewWindowTarget -string "PfDe"
# defaults write com.apple.finder NewWindowTargetPath -string "file://${HOME}/Desktop/";ok

running "Show hidden files by default"
defaults write com.apple.finder AppleShowAllFiles -bool true;ok

running "Show all filename extensions"
defaults write NSGlobalDomain AppleShowAllExtensions -bool true;ok

running "Show status bar"
defaults write com.apple.finder ShowStatusBar -bool true;ok

running "Show path bar"
defaults write com.apple.finder ShowPathbar -bool true;ok

#running "Allow text selection in Quick Look"
#defaults write com.apple.finder QLEnableTextSelection -bool true;ok

running "Display full POSIX path as Finder window title"
defaults write com.apple.finder _FXShowPosixPathInTitle -bool true;ok

running "When performing a search, search the current folder by default"
defaults write com.apple.finder FXDefaultSearchScope -string "SCcf";ok

running "Disable the warning when changing a file extension"
defaults write com.apple.finder FXEnableExtensionChangeWarning -bool false;ok

running "Enable spring loading for directories"
defaults write NSGlobalDomain com.apple.springing.enabled -bool true;ok

running "Remove the spring loading delay for directories"
defaults write NSGlobalDomain com.apple.springing.delay -float 0;ok

running "Avoid creating .DS_Store files on network volumes"
defaults write com.apple.desktopservices DSDontWriteNetworkStores -bool true;ok

#running "Disable disk image verification"
#defaults write com.apple.frameworks.diskimages skip-verify -bool true
#defaults write com.apple.frameworks.diskimages skip-verify-locked -bool true
#defaults write com.apple.frameworks.diskimages skip-verify-remote -bool true;ok

running "Automatically open a new Finder window when a volume is mounted"
defaults write com.apple.frameworks.diskimages auto-open-ro-root -bool true
defaults write com.apple.frameworks.diskimages auto-open-rw-root -bool true
defaults write com.apple.finder OpenWindowForNewRemovableDisk -bool true;ok

running "Use list view in all Finder windows by default"
# Four-letter codes for the other view modes: `icnv`, `clmv`, `Flwv`
defaults write com.apple.finder FXPreferredViewStyle -string "Nlsv";ok

running "Disable the warning before emptying the Trash"
defaults write com.apple.finder WarnOnEmptyTrash -bool false;ok



#running "Enable AirDrop over Ethernet and on unsupported Macs running Lion"
#defaults write com.apple.NetworkBrowser BrowseAllInterfaces -bool true;ok

# Issue on macOS Mojave, for more info
# check https://github.com/mathiasbynens/dotfiles/issues/865
# running "Show the ~/Library folder"
# chflags nohidden ~/Library;ok

running "Expand the following File Info panes: “General”, “Open with”, and “Sharing & Permissions”"
defaults write com.apple.finder FXInfoPanesExpanded -dict \
  General -bool true \
  OpenWith -bool true \
  Privileges -bool true;ok

###############################################################################
bot "Dock & Dashboard"
###############################################################################

running "Enable highlight hover effect for the grid view of a stack (Dock)"
defaults write com.apple.dock mouse-over-hilite-stack -bool true;ok

running "Set the icon size of Dock items to 36 pixels"
defaults write com.apple.dock tilesize -int 36;ok

running "Change minimize/maximize window effect to scale"
defaults write com.apple.dock mineffect -string "scale";ok

running "Minimize windows into their application's icon"
defaults write com.apple.dock minimize-to-application -bool true;ok

running "Enable spring loading for all Dock items"
defaults write com.apple.dock enable-spring-load-actions-on-all-items -bool true;ok

running "Show indicator lights for open applications in the Dock"
defaults write com.apple.dock show-process-indicators -bool true;ok

running "Don't animate opening applications from the Dock"
defaults write com.apple.dock launchanim -bool false;ok

running "Speed up Mission Control animations"
defaults write com.apple.dock expose-animation-duration -float 0.1;ok

# Dashboard is disabled by default on macOS Mojave,
# Moreover as of macOS 10.15 Catalina, Dashboard is removed macOS.

# running "Disable Dashboard"
# defaults write com.apple.dashboard mcx-disabled -bool true;ok

# running "Don't show Dashboard as a Space"
# defaults write com.apple.dock dashboard-in-overlay -bool true;ok

running "Don't automatically rearrange Spaces based on most recent use"
defaults write com.apple.dock mru-spaces -bool false;ok

running "Remove the auto-hiding Dock delay"
defaults write com.apple.dock autohide-delay -float 0;ok
running "Remove the animation when hiding/showing the Dock"
defaults write com.apple.dock autohide-time-modifier -float 0;ok

running "Keep the Dock visible at the bottom of the screen"
defaults write com.apple.dock orientation -string bottom
defaults write com.apple.dock autohide -bool false;ok

running "Make Dock icons of hidden applications translucent"
defaults write com.apple.dock showhidden -bool true;ok

running "Make Dock more transparent"
defaults write com.apple.dock hide-mirror -bool true;ok

# You can change the layout of your Launchpad
# Use the following command in Terminal to change the layout of Launchpad.
# Change ‘X' into the number of icons to be showed in a single row (e.g 9).
#defaults write com.apple.dock springboard-columns -int 9

# Change ‘X' to the number of rows (e.g 3).
#defaults write com.apple.dock springboard-rows -int 3

# Force a restart of Launchpad with the following command to apply the changes:
#defaults write com.apple.dock ResetLaunchPad -bool TRUE;killall Dock

bot "Configuring Hot Corners"
# Possible values:
#  0: no-op
#  2: Mission Control
#  3: Show application windows
#  4: Desktop
#  5: Start screen saver
#  6: Disable screen saver
#  7: Dashboard
# 10: Put display to sleep
# 11: Launchpad
# 12: Notification Center

running "Top left screen corner → Mission Control"
defaults write com.apple.dock wvous-tl-corner -int 2
defaults write com.apple.dock wvous-tl-modifier -int 0;ok
running "Top right screen corner → Desktop"
defaults write com.apple.dock wvous-tr-corner -int 4
defaults write com.apple.dock wvous-tr-modifier -int 0;ok
running "Bottom right screen corner → Start screen saver"
defaults write com.apple.dock wvous-br-corner -int 5
defaults write com.apple.dock wvous-br-modifier -int 0;ok

###############################################################################
bot "Configuring Safari & WebKit"
###############################################################################

# running "Set Safari's home page to ‘about:blank' for faster loading"
# defaults write com.apple.Safari HomePage -string "about:blank";ok

# running "Prevent Safari from opening ‘safe' files automatically after downloading"
# defaults write com.apple.Safari AutoOpenSafeDownloads -bool false;ok

# # TODO : doesn't work on macOS Mojave,
# # check for more info : https://apple.stackexchange.com/questions/338313/how-can-i-enable-backspace-to-go-back-in-safari-on-mojave
# running "Allow hitting the Backspace key to go to the previous page in history"
# defaults write com.apple.Safari com.apple.Safari.ContentPageGroupIdentifier.WebKit2BackspaceKeyNavigationEnabled -bool true;ok

# running "Hide Safari's bookmarks bar by default"
# defaults write com.apple.Safari ShowFavoritesBar -bool false;ok

# running "Hide Safari's sidebar in Top Sites"
# defaults write com.apple.Safari ShowSidebarInTopSites -bool false;ok

# running "Disable Safari's thumbnail cache for History and Top Sites"
# defaults write com.apple.Safari DebugSnapshotsUpdatePolicy -int 2;ok

# running "Enable Safari's debug menu"
# defaults write com.apple.Safari IncludeInternalDebugMenu -bool true;ok

# running "Make Safari's search banners default to Contains instead of Starts With"
# defaults write com.apple.Safari FindOnPageMatchesWordStartsOnly -bool false;ok

#running "Remove useless icons from Safari's bookmarks bar"
#defaults write com.apple.Safari ProxiesInBookmarksBar "()";ok

# running "Enable the Develop menu and the Web Inspector in Safari"
# defaults write com.apple.Safari IncludeDevelopMenu -bool true
# defaults write com.apple.Safari WebKitDeveloperExtrasEnabledPreferenceKey -bool true
# defaults write com.apple.Safari com.apple.Safari.ContentPageGroupIdentifier.WebKit2DeveloperExtrasEnabled -bool true;ok

# running "Add a context menu item for showing the Web Inspector in web views"
# defaults write NSGlobalDomain WebKitDeveloperExtras -bool true;ok

###############################################################################
bot "Configuring Mail"
###############################################################################


# running "Disable send and reply animations in Mail.app"
# defaults write com.apple.mail DisableReplyAnimations -bool true
# defaults write com.apple.mail DisableSendAnimations -bool true;ok

# running "Copy email addresses as 'foo@example.com' instead of 'Foo Bar <foo@example.com>' in Mail.app"
# defaults write com.apple.mail AddressesIncludeNameOnPasteboard -bool false;ok

# #running "Add the keyboard shortcut ⌘ + Enter to send an email in Mail.app"#defaults write com.apple.mail NSUserKeyEquivalents -dict-add "Send" -string "@\U21a9";ok

# running "Display emails in threaded mode, sorted by date (oldest at the top)"
# defaults write com.apple.mail DraftsViewerAttributes -dict-add "DisplayInThreadedMode" -string "yes"
# defaults write com.apple.mail DraftsViewerAttributes -dict-add "SortedDescending" -string "yes"
# defaults write com.apple.mail DraftsViewerAttributes -dict-add "SortOrder" -string "received-date";ok

# running "Disable inline attachments (just show the icons)"
# defaults write com.apple.mail DisableInlineAttachmentViewing -bool true;ok

# running "Disable automatic spell checking"
# defaults write com.apple.mail SpellCheckingBehavior -string "NoSpellCheckingEnabled";ok

###############################################################################
bot "Spotlight"
###############################################################################

# running "Hide Spotlight tray-icon (and subsequent helper)"
# sudo chmod 600 /System/Library/CoreServices/Search.bundle/Contents/MacOS/Search;ok


# Issue on macOS Mojave :
# Rich Trouton covers the move of /Volumes to no longer being world writable as of Sierra (10.12)
# https://derflounder.wordpress.com/2016/09/21/macos-sierras-volumes-folder-is-no-longer-world-writable

# running "Disable Spotlight indexing for any volume that gets mounted and has not yet been indexed"
# Use `sudo mdutil -i off "/Volumes/foo"` to stop indexing any volume.
# sudo defaults write /.Spotlight-V100/VolumeConfiguration Exclusions -array "/Volumes";ok

#running "Change indexing order and disable some file types from being indexed"
#defaults write com.apple.spotlight orderedItems -array \
#  '{"enabled" = 1;"name" = "APPLICATIONS";}' \
#  '{"enabled" = 1;"name" = "SYSTEM_PREFS";}' \
#  '{"enabled" = 1;"name" = "DIRECTORIES";}' \
#  '{"enabled" = 1;"name" = "PDF";}' \
#  '{"enabled" = 1;"name" = "FONTS";}' \
#  '{"enabled" = 0;"name" = "DOCUMENTS";}' \
#  '{"enabled" = 0;"name" = "MESSAGES";}' \
#  '{"enabled" = 0;"name" = "CONTACT";}' \
#  '{"enabled" = 0;"name" = "EVENT_TODO";}' \
#  '{"enabled" = 0;"name" = "IMAGES";}' \
#  '{"enabled" = 0;"name" = "BOOKMARKS";}' \
#  '{"enabled" = 0;"name" = "MUSIC";}' \
#  '{"enabled" = 0;"name" = "MOVIES";}' \
#  '{"enabled" = 0;"name" = "PRESENTATIONS";}' \
#  '{"enabled" = 0;"name" = "SPREADSHEETS";}' \
#  '{"enabled" = 0;"name" = "SOURCE";}';ok
running "Load new settings before rebuilding the index"
killall mds > /dev/null 2>&1;ok
running "Make sure indexing is enabled for the main volume"
sudo mdutil -i on / > /dev/null;ok
#running "Rebuild the index from scratch"
#sudo mdutil -E / > /dev/null;ok

###############################################################################
bot "Terminal & iTerm2"
###############################################################################

# Import iTerm2 profile — only enable "load from custom folder" when the
# prefs plist actually exists there, otherwise iTerm2 errors on launch with
# "Failed to load settings from custom directory."
if [ -f "$HOME/.dotfiles/configs/com.googlecode.iterm2.plist" ]; then
  running "Importing iTerm2 profile from com.googlecode.iterm2.plist"
  defaults write com.googlecode.iterm2 PrefsCustomFolder -string "$HOME/.dotfiles/configs"
  defaults write com.googlecode.iterm2 LoadPrefsFromCustomFolder -bool true
  ok
  bot "iTerm2 profile imported. Please restart iTerm2 to apply all settings."
else
  running "Skipping iTerm2 custom-folder prefs (configs/com.googlecode.iterm2.plist not found)"
  ok
fi

###############################################################################
bot "Time Machine"
###############################################################################

running "Prevent Time Machine from prompting to use new hard drives as backup volume"
defaults write com.apple.TimeMachine DoNotOfferNewDisksForBackup -bool true;ok

# running "Disable local Time Machine backups"
# hash tmutil &> /dev/null && sudo tmutil disablelocal;ok

read -r -p "Audit Time Machine exclusions for regenerable caches and build products? [y|N] " response
if [[ $response =~ ^[Yy]([Ee][Ss])?$ ]];then
    action "./scripts/setup-timemachine-exclusions.sh"
    if ./scripts/setup-timemachine-exclusions.sh; then
        ok
        read -r -p "Apply the missing fixed-path exclusions listed above? (requires Full Disk Access) [y|N] " response
        if [[ $response =~ ^[Yy]([Ee][Ss])?$ ]];then
            action "./scripts/setup-timemachine-exclusions.sh --apply"
            if ./scripts/setup-timemachine-exclusions.sh --apply; then
                ok
            else
                warn "some exclusions could not be applied; grant Terminal Full Disk Access and re-run ./scripts/setup-timemachine-exclusions.sh --apply"
            fi
        else
            ok "skipped";
        fi
    else
        warn "the Time Machine exclusion audit failed; skipping"
    fi
else
    ok "skipped";
fi

###############################################################################
bot "Activity Monitor"
###############################################################################

running "Show the main window when launching Activity Monitor"
defaults write com.apple.ActivityMonitor OpenMainWindow -bool true;ok

running "Visualize CPU usage in the Activity Monitor Dock icon"
defaults write com.apple.ActivityMonitor IconType -int 5;ok

# Show processes in Activity Monitor
# 100: All Processes
# 101: All Processes, Hierarchally
# 102: My Processes
# 103: System Processes
# 104: Other User Processes
# 105: Active Processes
# 106: Inactive Processes
# 106: Inactive Processes
# 107: Windowed Processes
running "Show all processes in Activity Monitor"
defaults write com.apple.ActivityMonitor ShowCategory -int 100;ok

running "Sort Activity Monitor results by CPU usage"
defaults write com.apple.ActivityMonitor SortColumn -string "CPUUsage"
defaults write com.apple.ActivityMonitor SortDirection -int 0;ok

running "Set columns for each tab"
defaults write com.apple.ActivityMonitor "UserColumnsPerTab v5.0" -dict \
    '0' '( Command, CPUUsage, CPUTime, Threads, PID, UID, Ports )' \
    '1' '( Command, ResidentSize, Threads, Ports, PID, UID,  )' \
    '2' '( Command, PowerScore, 12HRPower, AppSleep, UID, powerAssertion )' \
    '3' '( Command, bytesWritten, bytesRead, Architecture, PID, UID, CPUUsage )' \
    '4' '( Command, txBytes, rxBytes, PID, UID, txPackets, rxPackets, CPUUsage )';ok

running "Sort columns in each tab"
defaults write com.apple.ActivityMonitor UserColumnSortPerTab -dict \
    '0' '{ direction = 0; sort = CPUUsage; }' \
    '1' '{ direction = 0; sort = ResidentSize; }' \
    '2' '{ direction = 0; sort = 12HRPower; }' \
    '3' '{ direction = 0; sort = bytesWritten; }' \
    '4' '{ direction = 0; sort = txBytes; }';ok

running "Update refresh frequency (in seconds)"
# 1: Very often (1 sec)
# 2: Often (2 sec)
# 5: Normally (5 sec)
defaults write com.apple.ActivityMonitor UpdatePeriod -int 2;ok

running "Show Data in the Disk graph (instead of IO)"
defaults write com.apple.ActivityMonitor DiskGraphType -int 1;ok

running "Show Data in the Network graph (instead of packets)"
defaults write com.apple.ActivityMonitor NetworkGraphType -int 1;ok

running "Change Dock Icon"
# 0: Application Icon
# 2: Network Usage
# 3: Disk Activity
# 5: CPU Usage
# 6: CPU History
defaults write com.apple.ActivityMonitor IconType -int 3;ok

###############################################################################
bot "Address Book, iCal, TextEdit, and Disk Utility"
###############################################################################

running "Use plain text mode for new TextEdit documents"
defaults write com.apple.TextEdit RichText -int 0;ok

running "Open and save files as UTF-8 in TextEdit"
defaults write com.apple.TextEdit PlainTextEncoding -int 4
defaults write com.apple.TextEdit PlainTextEncodingForWrite -int 4;ok

running "Enable the debug menu in Disk Utility"
defaults write com.apple.DiskUtility DUDebugMenuEnabled -bool true
defaults write com.apple.DiskUtility advanced-image-options -bool true;ok

###############################################################################
bot "Mac App Store"
###############################################################################

running "Enable the WebKit Developer Tools in the Mac App Store"
defaults write com.apple.appstore WebKitDeveloperExtras -bool true;ok

running "Enable Debug Menu in the Mac App Store"
defaults write com.apple.appstore ShowDebugMenu -bool true;ok

###############################################################################
bot "Messages"
###############################################################################

running "Disable automatic emoji substitution (i.e. use plain text smileys)"
defaults write com.apple.messageshelper.MessageController SOInputLineSettings -dict-add "automaticEmojiSubstitutionEnablediMessage" -bool false;ok

running "Disable smart quotes as it's annoying for messages that contain code"
defaults write com.apple.messageshelper.MessageController SOInputLineSettings -dict-add "automaticQuoteSubstitutionEnabled" -bool false;ok

# running "Disable continuous spell checking"
# defaults write com.apple.messageshelper.MessageController SOInputLineSettings -dict-add "continuousSpellCheckingEnabled" -bool false;ok

# ###############################################################################
# bot "SizeUp.app"
# ###############################################################################

# running "Start SizeUp at login"
# defaults write com.irradiatedsoftware.SizeUp StartAtLogin -bool true;ok

# running "Don't show the preferences window on next start"
# defaults write com.irradiatedsoftware.SizeUp ShowPrefsOnNextStart -bool false;ok

killall cfprefsd


###############################################################################
# Kill affected applications                                                  #
###############################################################################
bot "OK. Note that some of these changes require a logout/restart to take effect. Killing affected applications (so they can reboot)...."
for app in "Activity Monitor" "Address Book" "Calendar" "Contacts" "cfprefsd" \
  "Dock" "Finder" "Messages" "Safari" "SystemUIServer"; do
  killall "${app}" > /dev/null 2>&1
done

$BREW_CMD update && $BREW_CMD upgrade && $BREW_CMD cleanup

bot "Woot! All done"
