-- Waits for the parsers and tools to install, then checks that the config works.
-- Exits with an error if something is missing. Used by install.sh, or run it with:
--   nvim --headless -i NONE -c 'luafile ~/.config/nvim/check.lua'
-- With --cmd 'let g:install_only = 1' it only installs. New parsers and plugins
-- work fully after a restart, so install.sh runs that first.

local failed = false

local function say(text)
  io.stdout:write((text:gsub('\n', '\n           ')) .. '\n')
  io.stdout:flush()
end

local function report(ok, name, problem)
  failed = failed or not ok
  say(('   %-8s%s%s'):format(ok and 'ok' or 'FAILED', name, ok and '' or ': ' .. problem))
end

local function check_version()
  report(vim.fn.has 'nvim-0.13' == 1, 'Neovim ' .. tostring(vim.version()), 'this config needs 0.13 or newer')
end

local function check_plugins()
  local plugins, problems = require('lazy').plugins(), {}
  for _, plugin in ipairs(plugins) do
    if not plugin._.installed or require('lazy.core.plugin').has_errors(plugin) then
      table.insert(problems, plugin.name)
    end
  end
  report(#problems == 0, #plugins .. ' plugins', table.concat(problems, ', '))
end

local function check_parsers()
  local wanted = require 'config.parsers'
  local missing = wanted
  for _ = 1, 2 do -- try again once: a download can fail
    pcall(function()
      require('nvim-treesitter').install(missing):wait(15 * 60 * 1000)
    end)
    local installed = require('nvim-treesitter').get_installed 'parsers'
    missing = vim.tbl_filter(function(name)
      return not vim.list_contains(installed, name)
    end, wanted)
    if #missing == 0 then
      break
    end
  end
  -- The highlight rules update with the plugin, but installed parsers don't, and
  -- an old parser gives errors with new rules
  pcall(function()
    require('nvim-treesitter').update(wanted):wait(15 * 60 * 1000)
  end)
  report(#missing == 0, #wanted .. ' parsers', 'missing ' .. table.concat(missing, ', '))
end

local function check_tools()
  -- This normally happens once Neovim has opened, which is after this script
  vim.cmd 'MasonToolsInstall'

  local names = require('mason-lspconfig').get_mappings().lspconfig_to_package
  local registry = require 'mason-registry'
  local wanted = vim.tbl_map(function(name)
    return names[name] or name
  end, require('config.lsp_servers').ensure_installed())

  local missing = {}
  local idle_since = vim.uv.now()
  vim.wait(15 * 60 * 1000, function()
    missing = {}
    for _, name in ipairs(wanted) do
      local found, package = pcall(registry.get_package, name)
      local installing = found and package:is_installing()
      if installing then
        idle_since = vim.uv.now()
      end
      if not found or installing or not package:is_installed() then
        table.insert(missing, name)
      end
    end
    -- Done, or nothing has been installing for a while: those have failed
    return #missing == 0 or vim.uv.now() - idle_since > 30000
  end, 500)
  report(#missing == 0, 'tools: ' .. table.concat(wanted, ', '), 'missing ' .. table.concat(missing, ', ') .. ' (see :MasonLog)')
end

local function check_programs()
  -- program = package
  local programs = { rg = 'ripgrep', fd = 'fd', gdb = 'gdb', git = 'git', ['clang-format'] = 'clang', ['tree-sitter'] = 'tree-sitter-cli' }
  for program, package in vim.spairs(programs) do
    report(vim.fn.executable(program) == 1, program, 'install ' .. package)
  end
end

local function check_clipboard()
  if vim.env.WAYLAND_DISPLAY or vim.env.DISPLAY then
    local tool = vim.fn['provider#clipboard#Executable']()
    report(tool ~= '', 'clipboard ' .. tool, 'no clipboard tool works, install wl-clipboard')
  else -- on a console there is no clipboard to test
    report(vim.fn.executable 'wl-copy' == 1, 'clipboard wl-copy', 'install wl-clipboard')
  end
end

-- Open a small file of each type: is it highlighted, and do its servers start?
local function check_languages()
  local dir = vim.fn.tempname()
  vim.fn.mkdir(dir, 'p')
  local files = {
    { 'test.c', 'int main(void) { return 0; }', { 'clangd' } },
    { 'test.cpp', 'int main() { return 0; }', { 'clangd' } },
    { 'test.py', 'print("hi")', { 'basedpyright', 'ruff' } },
    { 'test.sh', 'echo hi', { 'bashls' } },
    { 'test.lua', 'print "hi"', { 'lua_ls' } },
  }
  for _, file in ipairs(files) do
    local name, text, servers = unpack(file)
    vim.fn.writefile({ text }, dir .. '/' .. name)
    vim.cmd.edit(dir .. '/' .. name)
    local buf = vim.api.nvim_get_current_buf()
    local waiting = {}
    vim.wait(30000, function()
      waiting = vim.tbl_filter(function(server)
        local client = vim.lsp.get_clients({ bufnr = buf, name = server })[1]
        return not (client and client.initialized)
      end, servers)
      return #waiting == 0
    end, 100)

    local problems = {}
    if not vim.treesitter.highlighter.active[buf] then
      table.insert(problems, 'no highlighting')
    end
    if #waiting > 0 then
      table.insert(problems, table.concat(waiting, ', ') .. " didn't start")
    end
    report(#problems == 0, name .. ' with ' .. table.concat(servers, ', '), table.concat(problems, ', '))
  end
  vim.cmd 'silent! %bwipeout!'
  vim.fn.delete(dir, 'rf')
end

-- Neovim's own health check. Errors fail; warnings are only listed, since many
-- are about optional things.
local function check_health()
  -- Not used here: languages Mason could install tools for, and a note from blink
  local ignored = { '^cargo: ', '^luarocks: ', '^Composer: ', '^PHP: ', '^julia: ', '^Some providers may show up as "disabled"' }
  require 'dap' -- loads on first use, and has no health check before that
  -- One at a time: each report is written in the background, with no signal at the end
  for _, name in ipairs { 'lazy', 'mason', 'nvim-treesitter', 'telescope', 'blink.cmp', 'dap', 'vim.provider' } do
    vim.cmd('silent checkhealth ' .. name)
    local buf, last, still = vim.api.nvim_get_current_buf(), '', 0
    local finished = vim.wait(60000, function()
      local text = table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), '\n')
      local started = text:find 'OK' or text:find 'WARNING' or text:find 'ERROR'
      still = (text == last and started) and still + 1 or 0
      last = text
      return still >= 20
    end, 100)

    local errors, warnings = {}, {}
    for line in vim.gsplit(last, '\n') do
      local message = line:match 'ERROR (.*)'
      if message then
        table.insert(errors, message)
      end
      message = line:match 'WARNING (.*)'
      if message and not vim.iter(ignored):any(function(pattern)
        return message:find(pattern)
      end) then
        table.insert(warnings, message)
      end
    end
    if not finished then
      table.insert(errors, "didn't finish")
    end
    report(#errors == 0, 'health of ' .. name, table.concat(errors, '; '))
    for _, warning in ipairs(warnings) do
      say('           warning: ' .. warning)
    end
  end
end

local checks = {
  check_version,
  check_plugins,
  check_parsers,
  check_tools,
  check_programs,
  check_clipboard,
  check_languages,
  check_health,
}
if vim.g.install_only then
  checks = { check_version, check_plugins, check_parsers, check_tools }
end
for _, check in ipairs(checks) do
  local ok, problem = pcall(check)
  if not ok then
    report(false, 'check', problem)
  end
end

-- Errors shown while starting or testing, such as a broken setting
if vim.v.errmsg ~= '' then
  report(false, 'messages', vim.v.errmsg)
end

vim.cmd(failed and 'cquit 1' or 'qall!')
