local M = {}

function M.setup()
  vim.o.number = true
  vim.o.relativenumber = true

  -- Vertical bar character limit
  vim.opt.colorcolumn = '80'

  -- Enable mouse mode
  vim.o.mouse = 'a'

  -- No terminal beep
  vim.o.vb = true

  -- Don't show the mode, since it's already in the status line
  vim.o.showmode = false

  -- Sync clipboard between OS and Neovim.
  vim.o.clipboard = 'unnamedplus'

  -- Only needed by plugins written in these languages, and there are none
  vim.g.loaded_node_provider = 0
  vim.g.loaded_perl_provider = 0
  vim.g.loaded_python3_provider = 0
  vim.g.loaded_ruby_provider = 0

  vim.o.breakindent = true

  -- Indentation defaults (guess-indent overrides these per-buffer when it can)
  vim.o.expandtab = true
  vim.o.shiftwidth = 2
  vim.o.tabstop = 2
  vim.o.softtabstop = 2

  -- Keep undo history
  vim.o.undofile = true

  -- Case-insensitive searching UNLESS \C or one or more capital letters in the search term
  vim.o.ignorecase = true
  vim.o.smartcase = true

  -- Keep signcolumn on by default
  vim.o.signcolumn = 'yes'

  -- Decrease update time
  vim.o.updatetime = 250

  -- Decrease mapped sequence wait time
  vim.o.timeoutlen = 300

  -- Configure how new splits should be opened
  vim.o.splitright = true
  vim.o.splitbelow = true

  -- Quickfix jumps (including LSP gd/gD) go to a window that already shows the
  -- file; from the quickfix window itself, otherwise to the previous window
  vim.o.switchbuf = 'useopen,uselast'

  -- Control how to show whitespace characters
  vim.o.list = true
  vim.opt.listchars = { tab = '» ', trail = '·', nbsp = '␣' }

  -- Preview substitutions live
  vim.o.inccommand = 'split'

  -- Show which line your cursor is on
  vim.o.cursorline = true

  -- Minimal number of screen lines to keep above and below the cursor.
  vim.o.scrolloff = 10

  -- Add a round border for all floating windows
  -- NOTE: Disable for now, looks ugly
  -- vim.o.winborder = 'rounded'
end

return M
