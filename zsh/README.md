# zsh

A plain zsh setup without a framework such as Oh My Zsh.

| File | What it is |
|---|---|
| `.zshrc` | Paths, history, completion, keys, aliases, plugins |
| `prompt.zsh` | The prompt, loaded by `.zshrc` |

## Install

On Arch Linux, as your normal user:

```bash
./install.sh
exec zsh
```

It updates the system, installs the packages, links `~/.zshrc` to this folder (an existing one is
kept as `~/.zshrc.bak-<date>`) and makes zsh your login shell. It's safe to run
again.

`~/.zshrc` is a link, so edit the files here. If you move this folder, run
`install.sh` again.

## Prompt

```
[chris ~/development/dotfiles (master ↑1 +2 ~1)]$
```

- The path shows the last 4 folders
- Over SSH the name becomes `user@host` in orange
- After a failed command the `$` turns red and the exit code is shown

| Symbol | Git status |
|---|---|
| `↓` `↑` | Commits to pull / push, as of the last fetch |
| `!` | Conflicts |
| `+` | Staged |
| `~` | Modified |
| `?` | Untracked |
| `*` | Stashes |

To see the SSH version without connecting: `SSH_CONNECTION=test zsh`

## Keys

| Keys | Action |
|---|---|
| Up / Down | Search history for what's already typed |
| Right | Accept the grey suggestion |
| Ctrl + R | Search history (fzf) |
| Ctrl + T / Alt + C | Find a file / go to a folder (fzf) |
| Ctrl + Left / Right | Move by word |
| Ctrl + X, Ctrl + E | Edit the command in `$EDITOR` |
| Ctrl + O | Copy the typed command |

## Aliases and commands

| Command | Action |
|---|---|
| `l`, `ll`, `la` | Longer `ls` listings |
| `v`, `vv` | `eza` listings, without / with hidden files |
| `vr 2`, `vvr 2` | The same, 2 levels deep |
| `-` | Previous folder |
| `d`, then `1` to `9` | List recent folders, then jump to one |
| `...`, `....` | Two / three folders up |
| `ipa`, `n` | IPv4 addresses / network connections |
| `running_services` | List systemd services |
| `vg`, `vgl` | valgrind leak check, on screen / to `valgrind.log` |
| `gpg-FORGET-card`, `gpg-SWITCH-card`, `gpg-WAKE-card` | Smart card helpers |
| `installed_packages`, `installed_aur`, `packages_list` | Browse packages |
| `copyfile <file>` | Copy a file's contents |
| `copypath [path]` | Copy a full path (default: this folder) |

Typing a folder name on its own goes to it. A command that starts with a space
isn't saved in the history. nvm is loaded if `~/.nvm` exists.
