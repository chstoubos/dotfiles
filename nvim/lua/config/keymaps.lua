local M = {}

function M.setup()
  -- Move block of code in visual mode
  vim.keymap.set('v', 'J', ":m '>+1<CR>gv=gv")
  vim.keymap.set('v', 'K', ":m '<-2<CR>gv=gv")

  -- Move next line in the current line
  vim.keymap.set('n', 'J', 'mzJ`z')

  -- Keep the cursor in the middle of the screen while going up and down
  vim.keymap.set('n', '<C-d>', '<C-d>zz')
  vim.keymap.set('n', '<C-u>', '<C-u>zz')

  -- Keep the cursor in the middle of the screen while searching
  vim.keymap.set('n', 'n', 'nzzzv')
  vim.keymap.set('n', 'N', 'Nzzzv')

  -- Jump to start and end of line using the home row keys
  vim.keymap.set('', 'H', '^')
  vim.keymap.set('', 'L', '$')

  -- Paste without adding the contents to your buffer
  vim.keymap.set('x', '<leader>p', [["_dP]])

  -- Delete without adding the contents to the buffer
  vim.keymap.set({ 'n', 'v' }, '<leader>d', [["_d]])

  -- Remap for dealing with word wrap
  vim.keymap.set('n', 'k', "v:count == 0 ? 'gk' : 'k'", { expr = true, silent = true })
  vim.keymap.set('n', 'j', "v:count == 0 ? 'gj' : 'j'", { expr = true, silent = true })

  vim.keymap.set({ 'n', 'v' }, '<Space>', '<Nop>', { silent = true })

  -- Drop the default insert-mode signature help; blink.cmp's <C-k> covers it
  vim.keymap.del('i', '<C-s>')

  -- Clear search highlights and multicursors (Q, zq) when pressing <Esc> in
  -- normal mode. The default <C-l> does both, but vim-tmux-navigator takes it.
  vim.keymap.set('n', '<Esc>', '<cmd>nohlsearch<Bar>call nvim_buf_clear_namespace(0, nvim_create_namespace("nvim.multicursor"), 0, -1)<CR>')

  -- Diagnostics (all open buffers) in the quickfix list rather than the location
  -- list, so they share one window with grr's references instead of stacking.
  -- Switch between the two lists with < and > (bqf) inside the quickfix window.
  vim.keymap.set('n', '<leader>q', vim.diagnostic.setqflist, { desc = 'Open diagnostic [Q]uickfix list' })

  -- Exit terminal mode in the builtin terminal
  vim.keymap.set('t', '<Esc><Esc>', '<C-\\><C-n>', { desc = 'Exit terminal mode' })

  -- Disable arrow keys in normal mode
  -- left and right arrows can switch buffers
  vim.keymap.set('n', '<left>', ':bp<cr>')
  vim.keymap.set('n', '<right>', ':bn<cr>')
  vim.keymap.set('n', '<up>', '<nop>')
  vim.keymap.set('n', '<down>', '<nop>')
end

return M
