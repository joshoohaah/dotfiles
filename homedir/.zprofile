##############################################################################
# Homebrew first: everything below can rely on its PATH and HOMEBREW_PREFIX
##############################################################################
[ -x /opt/homebrew/bin/brew ] && eval "$(/opt/homebrew/bin/brew shellenv)"

##############################################################################
#Import the shell-agnostic (Bash or Zsh) environment config
##############################################################################
source ~/.profile

##############################################################################
# History Configuration
##############################################################################
HISTSIZE=50000              #How many lines of history to keep in memory
HISTFILE=~/.zsh_history     #Where to save history to disk
SAVEHIST=50000              #Number of history entries to save to disk
setopt    hist_ignore_all_dups  #Erase duplicates in the history file
setopt    sharehistory      #Share history across terminals, appending as you go

# Add Visual Studio Code (code)
export PATH="$PATH:/Applications/Visual Studio Code.app/Contents/Resources/app/bin"
