# Packages: eza zsh-autosuggestions zsh-syntax-highlighting zsh-completions fzf wl-clipboard

# --- Environment -----------------------------------------------------------
typeset -U path                 # no duplicates in PATH
for dir in /opt/cuda/bin ~/.local/bin ~/.opencode/bin; do
  [[ -d $dir ]] && path+=($dir)
done; unset dir
if [[ -d /opt/cuda/lib64 && :$LD_LIBRARY_PATH: != *:/opt/cuda/lib64:* ]]; then
  export LD_LIBRARY_PATH=/opt/cuda/lib64${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}
fi
export DOTNET_CLI_TELEMETRY_OPTOUT=1

# --- History ---------------------------------------------------------------
HISTFILE=~/.zsh_history
HISTSIZE=50000
SAVEHIST=50000
setopt inc_append_history       # save right away, but don't share between open shells
setopt extended_history         # save the time of each command
setopt hist_ignore_dups hist_expire_dups_first
setopt hist_ignore_space        # a leading space keeps a command out of history
setopt hist_verify              # show !! and friends before running them

# --- Behaviour ---------------------------------------------------------------
setopt auto_cd                  # type a folder name to go there
setopt auto_pushd pushd_ignore_dups pushd_minus
setopt interactive_comments long_list_jobs
setopt extended_glob            # more patterns, such as ^ for "not"
setopt rm_star_silent           # rm * doesn't ask first
setopt hash_executables_only    # only complete commands that can be run
setopt no_flow_control          # frees Ctrl+S and Ctrl+Q
WORDCHARS=                      # Ctrl+W and Ctrl+arrows stop at / . - and so on

export PAGER=less LESS=-R
eval "$(dircolors -b)"

# --- Completion ----------------------------------------------------------------
[[ -d ~/.cache/zsh ]] || mkdir -p ~/.cache/zsh
autoload -Uz compinit && compinit -d ~/.cache/zsh/zcompdump
setopt always_to_end complete_in_word
zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}' 'r:|=*' 'l:|=* r:|=*'
zstyle ':completion:*' list-colors ${(s.:.)LS_COLORS}
zstyle ':completion:*' use-cache yes
zstyle ':completion:*' cache-path ~/.cache/zsh

# --- Keys ------------------------------------------------------------------------
bindkey -e
autoload -Uz up-line-or-beginning-search down-line-or-beginning-search edit-command-line
zle -N up-line-or-beginning-search
zle -N down-line-or-beginning-search
zle -N edit-command-line
# Up/Down search history for what's already typed
bindkey '^[[A' up-line-or-beginning-search   '^[OA' up-line-or-beginning-search
bindkey '^[[B' down-line-or-beginning-search '^[OB' down-line-or-beginning-search
bindkey '^[[H' beginning-of-line  '^[OH' beginning-of-line  '^[[1~' beginning-of-line
bindkey '^[[F' end-of-line        '^[OF' end-of-line        '^[[4~' end-of-line
bindkey '^[[3~' delete-char       '^[[3;5~' kill-word
bindkey '^[[1;5C' forward-word    '^[[1;5D' backward-word
bindkey '^[[Z' reverse-menu-complete          # Shift+Tab
bindkey '^X^E' edit-command-line              # edit the command in $EDITOR
bindkey ' ' magic-space                       # expand !! as you type

# Ctrl+R history, Ctrl+T files, Alt+C folders
if (( $+commands[fzf] )); then
  if _fzf=$(fzf --zsh 2>/dev/null); then
    eval "$_fzf"
  else   # before 0.48, as on Ubuntu 24.04
    for file in /usr/share/doc/fzf/examples/{key-bindings,completion}.zsh; do
      [[ -r $file ]] && source $file
    done
  fi
  unset _fzf file
fi

# --- Aliases and small helpers -----------------------------------------------------
alias ls='ls --color=auto'
alias l='ls -lah'
alias ll='ls -lh'
alias la='ls -lAh'
alias grep='grep --color=auto --exclude-dir={.git,.svn,.hg,.idea,.tox,.venv,venv}'
alias v='eza -l'
alias vv='eza -la'
alias vr='eza -lRL'             # followed by how many levels deep, e.g. vr 2
alias vvr='eza -laRL'
alias df='df -Th'
alias ip='ip --color'
alias ipa='ip --color -4 a'
alias n='grc netstat -naepout'
alias ifconfig='grc ifconfig'

# dev helpers
alias vg='valgrind --leak-check=full --track-origins=yes --show-leak-kinds=all -v'
alias vgl='valgrind --leak-check=full --track-origins=yes -v --log-file=valgrind.log'

# pacman helpers
alias pacman_installed="pacman -Qq | fzf --preview 'pacman -Qil {}' --layout=reverse --bind 'enter:execute(pacman -Qil {} | less)'"
alias pacman_list="pacman -Slq | fzf --preview 'pacman -Si {}' --layout=reverse"

# systemd helpers
alias systemd_running='systemctl list-units --type=service'
alias systemd_reload='systemctl daemon-reload'

# journal helpers

# GPG helpers
alias gpg-FORGET-card='gpgconf --kill gpg-agent'
alias gpg-SWITCH-card='gpg-connect-agent "scd serialno" "learn --force" /bye'
alias gpg-WAKE-card='systemctl restart pcscd'

alias -g ...='../..'
alias -g ....='../../..'
alias -- -='cd -'
alias d='dirs -v | head'        # recent folders; 1 to 9 jumps to one
for i in {1..9}; do alias "$i"="cd -$i"; done; unset i

# Copy a file's contents, a path (default: this folder), or the typed command (Ctrl+O)
copyfile() { wl-copy < "$1" }
copypath() { print -rn -- "${${1:-.}:a}" | wl-copy }
copy-buffer() { print -rn -- "$BUFFER" | wl-copy }
zle -N copy-buffer
bindkey '^O' copy-buffer

# Man pages in color
man() {
  GROFF_NO_SGR=1 \
  LESS_TERMCAP_md=$'\e[1;34m' LESS_TERMCAP_me=$'\e[0m' \
  LESS_TERMCAP_us=$'\e[4;32m' LESS_TERMCAP_ue=$'\e[0m' \
  LESS_TERMCAP_so=$'\e[30;43m' LESS_TERMCAP_se=$'\e[0m' \
  command man "$@"
}

# Window title: the folder, or the running command
autoload -Uz add-zsh-hook
if [[ $TERM != (linux|dumb) ]]; then
  _title_idle()    { print -Pn '\e]2;%n@%m:%~\a' }
  _title_running() { print -n '\e]2;'; print -rn -- "${(V)1[1,80]}"; print -n '\a' }
  add-zsh-hook precmd _title_idle
  add-zsh-hook preexec _title_running
fi

# --- nvm -------------------------------------------------------------------------------
if [[ -d ~/.nvm ]]; then
  export NVM_DIR="$HOME/.nvm"
  [[ -s $NVM_DIR/nvm.sh ]] && source "$NVM_DIR/nvm.sh"
  [[ -s $NVM_DIR/bash_completion ]] && source "$NVM_DIR/bash_completion"
fi

# --- Prompt ----------------------------------------------------------------------------
# prompt.zsh, next to this file (follows the ~/.zshrc link)
source "${${(%):-%x}:A:h}/prompt.zsh"

# --- Machine-specific settings (not tracked in dotfiles) -------------------------------
[[ -r ~/.zshrc.local ]] && source ~/.zshrc.local

# --- Plugins (highlighting has to come last) ---------------------------------------------
ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=#928374'   # the terminal's own grey is too dark
for plugin in zsh-autosuggestions zsh-syntax-highlighting; do
  for dir in /usr/share/zsh/plugins /usr/share; do   # Arch, then Ubuntu
    [[ -r $dir/$plugin/$plugin.zsh ]] && { source $dir/$plugin/$plugin.zsh; break }
  done
done; unset plugin dir
