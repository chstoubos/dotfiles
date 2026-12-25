-- https://github.com/nvim-treesitter/nvim-treesitter

return {
  { -- Highlight, edit, and navigate code
    'nvim-treesitter/nvim-treesitter',
    lazy = false,
    build = ':TSUpdate',
    branch = 'main',
    -- [[ Configure Treesitter ]] See `:help nvim-treesitter-intro`
    config = function()
      local parsers = {
        'ada',
        'arduino',
        'asm',
        'awk',
        'bibtex',
        'bitbake',
        'angular',
        'c_sharp',
        'c3',
        'devicetree',
        'haskell',
        'haskell_persistent',
        'ini',
        'linkerscript',
        'bash',
        'c',
        'cpp',
        'css',
        'csv',
        'clojure',
        'cmake',
        'comment',
        'commonlisp',
        'd',
        'dart',
        'desktop',
        'disassembly',
        'dockerfile',
        'dot',
        'doxygen',
        'editorconfig',
        'elixir',
        'elm',
        'erlang',
        'fortran',
        'fsharp',
        'gitattributes',
        'gitignore',
        'gitcommit',
        'glsl',
        'gnuplot',
        'go',
        'goctl',
        'gomod',
        'gosum',
        'gotmpl',
        'gpg',
        'gstlaunch',
        'cuda',
        'diff',
        'html',
        'lua',
        'luadoc',
        'markdown',
        'markdown_inline',
        'query',
        'vim',
        'vimdoc',
        'python',
        'rust',
        'prisma',
        'udev',
        'json',
        'hjson',
        'hlsl',
        'julia',
        'kconfig',
        'kotlin',
        'llvm',
        'matlab',
        'toml',
        'yaml',
        'zsh',
        'xresources',
        'vue',
        'zig',
        'javascript',
        'git_config',
        'git_rebase',
        'latex',
        'make',
        'perl',
        'ssh_config',
        'terraform',
        'textproto',
        'proto',
        'tsx',
        'typescript',
        'xml',
      }
      require('nvim-treesitter').install(parsers)
      vim.api.nvim_create_autocmd('FileType', {
        group = vim.api.nvim_create_augroup('treesitter_start', { clear = true }),
        callback = function(args)
          local buf, filetype = args.buf, args.match

          local language = vim.treesitter.language.get_lang(filetype)
          if not language then
            return
          end

          -- check if parser exists and load it
          if not vim.treesitter.language.add(language) then
            return
          end
          -- no highlight rules (e.g. a leftover parser): keep Neovim's own syntax
          if not vim.treesitter.query.get(language, 'highlights') then
            return
          end
          -- enables syntax highlighting and other treesitter features
          vim.treesitter.start(buf, language)

          -- enables treesitter based folds
          -- for more info on folds see `:help folds`
          -- vim.wo.foldexpr = 'v:lua.vim.treesitter.foldexpr()'
          -- vim.wo.foldmethod = 'expr'

          -- enables treesitter based indentation. Languages without indent rules
          -- (make, dockerfile, vim, ...) keep Neovim's own, or they'd lose it.
          if vim.treesitter.query.get(language, 'indents') then
            vim.bo[buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
          end
        end,
      })
    end,
  },
}
