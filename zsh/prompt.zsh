# Gruvbox prompt in plain zsh, no extra programs needed.
#
#   [user path branch git-status]$
#
# Git: (branch ↓behind ↑ahead !conflicts +staged ~modified ?untracked *stashes)
# Without a branch, as in most submodules, it's (HEAD commit).
# Over SSH the user becomes user@host in bold orange.
# After a failed command the $ turns red and the exit code is shown.

# Use the closest colors where the terminal can't show exact ones
[[ $COLORTERM == (truecolor|24bit) || $TERM == *-direct ]] || zmodload zsh/nearcolor 2>/dev/null

setopt prompt_subst
autoload -Uz add-zsh-hook

# Some SSH clients ask for a language this machine doesn't have, which leaves
# zsh without UTF-8 and breaks symbols like ↑. Switch to one that always exists.
zmodload zsh/langinfo
if [[ $langinfo[CODESET] != UTF-8 ]]; then
  [[ -n $LC_ALL ]] && unset LC_ALL
  export LC_CTYPE=C.UTF-8
fi

_prompt_git() {
  _prompt_git_info=
  local out line xy branch oid
  local -i ahead behind staged modified untracked conflicts stash
  out=$(GIT_OPTIONAL_LOCKS=0 command git status --porcelain=v2 --branch --show-stash 2>/dev/null) || return 0

  for line in ${(f)out}; do
    case $line in
      '# branch.oid '*)  oid=${line#\# branch.oid } ;;
      '# branch.head '*) branch=${line#\# branch.head } ;;
      '# branch.ab '*)   ahead=${${line#*+}%% *} behind=${line##*-} ;;
      '# stash '*)       stash=${line#\# stash } ;;
      [12]' '*)          xy=${line[3,4]}
                         [[ $xy[1] != . ]] && (( ++staged ))
                         [[ $xy[2] != . ]] && (( ++modified )) ;;
      'u '*)             (( ++conflicts )) ;;
      '? '*)             (( ++untracked )) ;;
    esac
  done
  [[ $branch == '(detached)' ]] && branch="HEAD ${oid[1,7]}"

  local info=" %F{#928374}(%F{#d3869b}${branch//\%/%%}%f"
  (( behind ))    && info+=" %F{#7daea3}↓$behind%f"
  (( ahead ))     && info+=" %F{#7daea3}↑$ahead%f"
  (( conflicts )) && info+=" %F{#ea6962}!$conflicts%f"
  (( staged ))    && info+=" %F{#a9b665}+$staged%f"
  (( modified ))  && info+=" %F{#d8a657}~$modified%f"
  (( untracked )) && info+=" %F{#928374}?$untracked%f"
  (( stash ))     && info+=" %F{#89b482}*$stash%f"
  _prompt_git_info="$info%F{#928374})%f"
}
add-zsh-hook precmd _prompt_git

# User: red for root, orange user@host over SSH
if [[ -n $SSH_CONNECTION || -n $SSH_TTY ]]; then
  _prompt_user='%B%F{#e78a4e}%n@%m%f%b'
else
  _prompt_user='%B%(!.%F{#ea6962}.%F{#d4be98})%n%f%b'
fi

# Path: the last 4 folders, with …/ in front when it's longer
PROMPT='%F{#928374}[%f'"$_prompt_user"' %F{#7daea3}%(5~|…/%4~|%~)%f${_prompt_git_info}%(?.. %F{#ea6962}%?%f)%F{#928374}]%f%(?.%F{#d4be98}.%F{#ea6962})%(!.#.$)%f '
PROMPT2='%F{#928374}>%f '
unset _prompt_user
