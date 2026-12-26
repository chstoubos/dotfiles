# Neovim keybindings

`<leader>` is **Space**. Press it, `g`, `[`, `]` or `z` and wait a moment to see
what can follow, or press `<leader>sk` to search all keys.

Keys marked with ° are Neovim's own defaults. The rest are set in this config.

## Code (LSP)

These work in files with a language server: C, C++, Python, Bash and Lua.

| Key | Action |
|---|---|
| `gd` | Go to definition |
| `gD` | Go to declaration (in C and C++, usually the header) |
| `gri` | Go to implementation |
| `grt` | Go to the type's definition |
| `grr` | List every mention |
| `grc` | List the places that call this function |
| `gO` | Search the symbols in this file |
| `<leader>ss` | Search the symbols in the whole project |
| `K` ° | Show documentation |
| `grn` ° | Rename |
| `gra` ° | Code actions, such as quick fixes (also for a selection) |
| `<leader>o` | Switch between source and header (C and C++) |
| `<leader>th` | Turn inlay hints on or off |
| `<leader>ff` | Format the file, or the selection |
| `Ctrl+T` ° | Go back after `gd`, `gD`, `gri` or `grt` |
| `Ctrl+O` ° / `Ctrl+I` ° | Older / newer cursor position |

The "go to" keys jump straight to a single result, and list several.

## Problems

| Key | Action |
|---|---|
| `]d` ° / `[d` ° | Next / previous problem |
| `]D` ° / `[D` ° | Last / first problem |
| `Ctrl+W` `d` ° | Show the full text of the problem |
| `<leader>q` | List all problems |
| `<leader>sd` | Search the problems |

## Debugging

For C, C++ and Python. See the [README](README.md#debugging) for how to start.

| Key | Action |
|---|---|
| F9 | Add or remove a breakpoint |
| `<leader>b` | Breakpoint with a condition, such as `i == 3` |
| F5 | Start, or continue to the next breakpoint |
| F4 | Run the same program again |
| F6 | Stop |
| F10 | Next line, without going into functions |
| F11 | Go into the function |
| F12 | Run until this function returns |
| F8 | Run to the cursor |
| `<leader>w` | Watch the variable under the cursor, or the selection |
| F7 | Show or hide the debug window |

In the debug window (Ctrl+J to get there):

| Key | Action |
|---|---|
| `S` `W` `T` `B` `E` `R` | Variables, watches, call stack, breakpoints, exceptions, output |
| Enter | Open or close a variable, or go to that place in the call stack |
| `s` | Change a variable's value |
| `g?` | All keys |

## Search

| Key | Action |
|---|---|
| `<leader>sf` | Files |
| `<leader>sg` | Text in all files |
| `<leader>s/` | Text in open files |
| `<leader>/` | Text in this file |
| `<leader>sw` | The word under the cursor, in all files |
| `<leader><leader>` | Open files |
| `<leader>sh` | Neovim's help |
| `<leader>sk` | Keys |
| `<leader>sr` | Reopen the last search |

Inside a search: `Ctrl+N` / `Ctrl+P` to move, Enter to open, `Ctrl+X` / `Ctrl+V`
to open in a split, `Ctrl+Q` to send the results to a list, Esc twice to close.

## Completion

| Key | Action |
|---|---|
| Enter | Accept |
| `Ctrl+N` / `Ctrl+P`, or Down / Up | Next / previous suggestion |
| `Ctrl+Space` | Open the menu, or show and hide the documentation |
| `Ctrl+F` / `Ctrl+B` | Scroll the documentation |
| `Ctrl+E` | Close the menu |
| `Ctrl+K` | Show or hide the function's parameters |
| `Ctrl+L` / `Ctrl+H` | Next / previous field of a snippet |

## Lists

For the list window at the bottom, opened by `grr`, `grc` and `<leader>q`.

| Key | Action |
|---|---|
| Enter | Open |
| `o` | Open and close the list |
| `Ctrl+X` / `Ctrl+V` | Open in a split below / beside |
| `<` / `>` | Previous / next list, for example from Callers to References |
| `zp` | Make the preview full size or small |
| `]q` ° / `[q` ° | Next / previous item, from any window |

## Moving around

| Key | Action |
|---|---|
| `H` / `L` | Start / end of the line |
| `Ctrl+D` / `Ctrl+U` | Half a page down / up, keeping the cursor centered |
| `n` / `N` | Next / previous match, centered |
| `]m` / `[m` | Next / previous function |
| `]M` / `[M` | Next / previous end of a function |
| `]]` / `[[` | Next / previous class |
| `][` / `[]` | Next / previous end of a class |
| Right / Left | Next / previous open file |
| `Ctrl+H` `J` `K` `L` | Move between splits and tmux panes |
| `Ctrl+\` | Previous split or tmux pane |
| `\` | Open the file tree at this file, or close it |

## Editing

| Key | Action |
|---|---|
| `J` / `K` (selection) | Move the selected lines down / up |
| `J` | Join the next line, keeping the cursor in place |
| `<leader>p` (selection) | Paste over it, keeping what you copied |
| `<leader>d` | Delete without copying |
| `gcc` ° / `gc` ° | Comment a line / a selection |
| `]` Space ° / `[` Space ° | Add an empty line below / above |
| `am` / `im` | A whole function / its body, as in `dam` or `vim` |
| `ac` / `ic` | A whole class / its body |
| `an` ° / `in` ° (selection) | Grow / shrink the selection by code block |
| `Q` ° | Add or remove an extra cursor here. On a selection: one on each line |
| `zq*` ° | Add a cursor at every match of the word under the cursor |
| Esc | Clear the search highlight and the extra cursors |
| Esc Esc (terminal) | Leave terminal mode |

## Commands

| Command | Action |
|---|---|
| `:Neogen` | Write a documentation comment for the function or class |
| `:Fidget history` | Past notifications |
| `:messages` | Past messages from the bottom line |
| `:ConformInfo` | Which formatters are used for this file |

## Changing them

| Keys | File |
|---|---|
| General | `lua/config/keymaps.lua` |
| Code | `lua/config/lsp.lua` |
| Search, completion, lists, functions and classes | the plugin's file in `lua/plugins/` |
