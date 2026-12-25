export ZSH="$HOME/.oh-my-zsh"

ZSH_DISABLE_COMPFIX=true
CASE_SENSITIVE="false"
# HYPHEN_INSENSITIVE="true"
# DISABLE_MAGIC_FUNCTIONS="true"
# DISABLE_AUTO_TITLE="true"
# ENABLE_CORRECTION="true"

# zstyle ':omz:update' mode disabled  # disable automatic updates
# zstyle ':omz:update' mode auto      # update automatically without asking
zstyle ':omz:update' mode reminder  # just remind me to update when it's time
# zstyle ':omz:update' frequency 13

plugins=(
	git
	fzf
	colorize
	safe-paste
	zsh-autosuggestions
	zsh-syntax-highlighting
	colored-man-pages
	copyfile
	copypath
	copybuffer
)

source $ZSH/oh-my-zsh.sh

if [ -d "$HOME/.nvm" ]; then
    export NVM_DIR="$HOME/.nvm"
    [ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
    [ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"
fi

# The terminal theme's grey is too dark for suggestions
ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=#928374'

# Prompt: prompt.zsh, next to this file (follows the ~/.zshrc link)
source "${${(%):-%x}:A:h}/prompt.zsh"
