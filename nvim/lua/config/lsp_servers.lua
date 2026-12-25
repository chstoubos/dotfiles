local M = {}

-- LSP
M.servers = {
  'lua_ls',
  'clangd',
  'bashls',
  'basedpyright', -- Python: types, completion, go to definition
  'ruff', -- Python: linting and formatting
}

-- Non-LSP tools (formatters/linters)
M.tools = {
  'stylua',
  'shfmt',
  'shellcheck',
  'prettier',
}

function M.ensure_installed()
  local ensure = vim.deepcopy(M.servers)
  vim.list_extend(ensure, M.tools)
  return ensure
end

return M
