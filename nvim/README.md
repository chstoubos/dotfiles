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
| [`KEYBINDINGS.md`](KEYBINDINGS.md) | All the keys |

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
| `python` | basedpyright and debugpy |
| `clang` | clang-format |
| `ripgrep` `fd` | Searching |
| `gdb` | Debugging C and C++ |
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

## Debugging

C and C++ use `gdb`, Python uses `debugpy`. The settings are in
`lua/plugins/dap.lua` and the keys in [`KEYBINDINGS.md`](KEYBINDINGS.md#debugging).

1. Build with debug information. With CMake:
   ```bash
   cmake -B build -DCMAKE_BUILD_TYPE=Debug -DCMAKE_EXPORT_COMPILE_COMMANDS=ON
   cmake --build build
   ```
2. Open Neovim in the project folder and a source file in it
3. Put the cursor on a line and press F9 to set a breakpoint
4. Press F5, choose "Run", and pick the program (skipped if there is only one)

- A breakpoint shown as `○` can't be reached: there's no code on that line, the
  program was built without debug information, or it's from another source file
- C and C++ programs can't read typed input while debugging. Python ones can
- Python uses the project's `.venv` or `venv` if there is one

## Updating

| Command | Updates |
|---|---|
| `:Lazy update` | Plugins, and the parsers with them |
| `:MasonToolsUpdate` | Language servers, formatters and linters |
