-- Debugging: https://codeberg.org/mfussenegger/nvim-dap
-- The window with variables, call stack etc.: https://github.com/igorlfs/nvim-dap-view

-- Answers from the last run. "Run again" (F4) uses them instead of asking.
local last, again = {}, false

local function remember(name, ask)
  return function()
    if not (again and last[name]) then
      last[name] = ask()
    end
    return last[name]
  end
end

-- Pick a program below the current folder, such as build/tests/test_foo. The one
-- built last comes first.
local pick_program = remember('program', function()
  local cwd = vim.fn.getcwd()
  local found = vim.fn.systemlist { 'fd', '--type=x', '--no-ignore', '--exclude=CMakeFiles', '--exclude=.venv', '--exclude=*.so*', '.', cwd }
  local programs, built = {}, {}
  for _, path in ipairs(found) do
    local file = io.open(path, 'rb')
    if file then
      if file:read(4) == '\127ELF' then -- leaves out scripts
        table.insert(programs, path)
        built[path] = vim.fn.getftime(path)
      end
      file:close()
    end
  end
  if #programs == 0 then
    vim.notify('No programs found in ' .. cwd .. '. Build the project first.', vim.log.levels.WARN)
    return require('dap').ABORT
  end
  if #programs == 1 then
    return programs[1]
  end
  table.sort(programs, function(x, y)
    return built[x] > built[y]
  end)
  return require('dap.ui').pick_one(programs, 'Program', function(path)
    return path:sub(#cwd + 2)
  end) or require('dap').ABORT
end)

local ask_args = remember('args', function()
  return require('dap.utils').splitstr(vim.fn.input 'Arguments: ')
end)

local this_file = remember('file', function()
  return vim.api.nvim_buf_get_name(0)
end)

-- The project's virtual environment if there is one
local function python()
  for _, venv in ipairs { vim.env.VIRTUAL_ENV or '', vim.fn.getcwd() .. '/.venv', vim.fn.getcwd() .. '/venv' } do
    if venv ~= '' and vim.fn.executable(venv .. '/bin/python') == 1 then
      return venv .. '/bin/python'
    end
  end
  return vim.fn.exepath 'python3'
end

local function dap(method)
  return function()
    require('dap')[method]()
  end
end

return {
  'mfussenegger/nvim-dap',
  dependencies = {
    {
      'igorlfs/nvim-dap-view',
      opts = {
        auto_toggle = 'open', -- stays open at the end, to read the output
        winbar = {
          sections = { 'scopes', 'watches', 'threads', 'breakpoints', 'exceptions', 'repl' },
          default_section = 'scopes',
          base_sections = {
            scopes = { label = 'Variables', keymap = 'S' },
            threads = { label = 'Call stack', keymap = 'T' },
            repl = { label = 'Output', keymap = 'R' },
          },
        },
        windows = { size = 0.3, terminal = { size = 0.35 } },
        virtual_text = { enabled = true, position = 'eol' }, -- values next to the code
      },
    },
  },
  keys = {
    {
      '<F4>',
      function()
        again = true
        require('dap').run_last()
      end,
      desc = 'Debug: run again',
    },
    {
      '<F5>',
      function()
        again = false
        require('dap').continue()
      end,
      desc = 'Debug: start or continue',
    },
    { '<F6>', dap 'terminate', desc = 'Debug: stop' },
    { '<F7>', '<cmd>DapViewToggle<cr>', desc = 'Debug: show or hide the window' },
    { '<F8>', dap 'run_to_cursor', desc = 'Debug: run to the cursor' },
    { '<F9>', dap 'toggle_breakpoint', desc = 'Debug: breakpoint' },
    { '<F10>', dap 'step_over', desc = 'Debug: step over' },
    { '<F11>', dap 'step_into', desc = 'Debug: step into' },
    { '<F12>', dap 'step_out', desc = 'Debug: step out' },
    {
      '<leader>b',
      function()
        local condition = vim.fn.input 'Stop only if: '
        if condition ~= '' then
          require('dap').set_breakpoint(condition)
        end
      end,
      desc = 'Debug: [B]reakpoint with a condition',
    },
    { '<leader>w', '<cmd>DapViewWatch<cr>', mode = { 'n', 'x' }, desc = 'Debug: [W]atch variable or selection' },
  },
  config = function()
    local dap = require 'dap'

    dap.adapters.gdb = function(callback, config)
      callback {
        type = 'executable',
        command = 'gdb',
        -- With the program loaded from the start, wrong breakpoints are reported right away
        args = { '--quiet', '--interpreter=dap', '--eval-command', 'set print pretty on', config.program },
      }
    end
    dap.adapters.python = {
      type = 'executable',
      command = vim.fn.stdpath 'data' .. '/mason/bin/debugpy-adapter',
    }

    dap.configurations.cpp = {
      { name = 'Run', type = 'gdb', request = 'launch', program = pick_program, cwd = '${workspaceFolder}' },
      setmetatable({ name = 'Run with arguments', type = 'gdb', request = 'launch', cwd = '${workspaceFolder}' }, {
        -- nvim-dap asks for separate fields in random order, so ask for both here
        __call = function(config)
          local run = vim.deepcopy(config)
          run.program = pick_program()
          run.args = run.program ~= require('dap').ABORT and ask_args() or nil
          return run
        end,
      }),
    }
    dap.configurations.c = dap.configurations.cpp

    dap.configurations.python = {
      { name = 'Run this file', type = 'python', request = 'launch', program = this_file, console = 'integratedTerminal', python = python },
      {
        name = 'Run this file with arguments',
        type = 'python',
        request = 'launch',
        program = this_file,
        args = ask_args,
        console = 'integratedTerminal',
        python = python,
      },
    }

    local signs = {
      DapBreakpoint = { '●', 'Red' },
      DapBreakpointCondition = { '◆', 'Yellow' },
      DapBreakpointRejected = { '○', 'Grey' }, -- no code there, or built without -g
      DapLogPoint = { '◆', 'Blue' },
    }
    for name, sign in pairs(signs) do
      vim.fn.sign_define(name, { text = sign[1], texthl = sign[2] })
    end
    vim.fn.sign_define('DapStopped', { text = '▶', texthl = 'Green', linehl = 'Visual' })
  end,
}
