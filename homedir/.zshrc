# Path to your oh-my-zsh configuration.
export ZSH=$HOME/.dotfiles/oh-my-zsh
# The prompt is starship (see the end of this file), so no oh-my-zsh theme.
export ZSH_THEME=""

# Set to this to use case-sensitive completion
export CASE_SENSITIVE="true"

# oh-my-zsh is a pinned submodule; ./update.sh moves it.
zstyle ':omz:update' mode disabled

# disable autosetting terminal title.
export DISABLE_AUTO_TITLE="true"

# plugins can be found in ~/.dotfiles/oh-my-zsh/plugins/*
# aws: `asp <profile>` switches profile, `acp <profile>` exports its credentials
plugins=(aws colorize cp docker docker-compose git helm history history-substring-search kubectl sudo terraform)

source $ZSH/oh-my-zsh.sh

unsetopt correct

export PATH="$HOME/.local/bin:$PATH"

# Runtime versions (node, python, go, terraform) come from configs/mise.toml,
# or from a project's own mise.toml, .nvmrc, .python-version or .terraform-version.
(( $+commands[mise] )) && eval "$(mise activate zsh)"
(( $+commands[fzf] )) && source <(fzf --zsh)
# `z <part of a path>` jumps to a directory; replaces z-zsh and autojump
(( $+commands[zoxide] )) && eval "$(zoxide init zsh)"

# Fork-specific functions and aliases, after oh-my-zsh so they take precedence.
[ -f ~/.shellfn_additional ] && source ~/.shellfn_additional
[ -f ~/.shellaliases_additional ] && source ~/.shellaliases_additional

# Machine-local shell settings — NOT tracked, NOT synced to other machines.
# Put private/proprietary or per-machine config in ~/.zshrc.local (created by
# install.sh). Keeps this committed .zshrc clean across machines.
[ -f ~/.zshrc.local ] && source ~/.zshrc.local

# Prompt and line-editor extras. Syntax highlighting has to load last.
(( $+commands[starship] )) && eval "$(starship init zsh)"
for _plugin in zsh-autosuggestions zsh-syntax-highlighting; do
  _file="${HOMEBREW_PREFIX:-/opt/homebrew}/share/$_plugin/$_plugin.zsh"
  [ -r "$_file" ] && source "$_file"
done
unset _plugin _file
