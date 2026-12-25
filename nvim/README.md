# Neovim

Neovim 0.13+ set up for C, C++, Python and Bash, in Gruvbox Material like the
rest of the desktop.

| Path | What it is |
|---|---|
| `lua/config/` | Options, keys, autocommands, language servers, parser list |
| `lua/plugins/` | One file per plugin, loaded by lazy.nvim |
| `after/lsp/` | Settings for single language servers |
| `install.sh` | Installs everything on Arch Linux |
| `check.lua` | Checks that everything is installed and works |

## Install

On Arch Linux, as your normal user:

```bash
./install.sh
```

It:

1. updates the system and installs the packages below with pacman
2. links `~/.config/nvim` to this folder (an existing one is kept as
   `nvim.bak-<date>`)
3. installs the plugins, parsers and language servers
4. runs `check.lua`, and exits with an error if something doesn't work

It needs internet and is safe to run again. The first time takes a few minutes.

| Packages | Needed for |
|---|---|
| `git` `curl` `unzip` | Downloading plugins and tools |
| `base-devel` `tree-sitter-cli` | Compiling parsers |
| `npm` | bash-language-server and prettier |
| `python` | basedpyright |
| `clang` | clang-format |
| `ripgrep` `fd` | Searching |
| `wl-clipboard` | Copying to and from other apps on Wayland |
| `ttf-jetbrains-mono-nerd` | Icons |

## Check

To only run the checks, for example after an update:

```bash
nvim --headless -i NONE -c 'luafile ~/.config/nvim/check.lua'
```

It looks at the plugins, parsers, tools and clipboard, opens a small C, C++,
Python, shell and Lua file to see if highlighting and the language servers
start, and runs Neovim's own `:checkhealth`. Missing parsers and tools are
installed first.

## Languages

| Language | Server | Formatter |
|---|---|---|
| C, C++ | clangd | clang-format |
| Python | basedpyright, ruff | ruff |
| Bash | bashls, with shellcheck | shfmt |
| Lua | lua_ls | stylua |
| JSON, YAML, Markdown, web | none | prettier |

- Add or remove servers and tools in `lua/config/lsp_servers.lua`, then run
  `:MasonToolsClean` to uninstall the ones you removed
- Add parsers in `lua/config/parsers.lua`

## Updating

| Command | Updates |
|---|---|
| `:Lazy update` | Plugins, and the parsers with them |
| `:MasonToolsUpdate` | Language servers, formatters and linters |

`<leader>` is Space. Press it and wait to see the keys, or `<leader>sk` to
search all of them.
