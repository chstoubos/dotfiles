-- https://github.com/sainnhe/gruvbox-material
-- Same palette as the rest of the desktop (Gruvbox Material, #282828 background)

return {
  'sainnhe/gruvbox-material',

  lazy = false,
  priority = 1000, -- Make sure to load this before all the other start plugins.

  config = function()
    vim.o.background = 'dark'
    vim.g.gruvbox_material_background = 'medium'
    vim.g.gruvbox_material_foreground = 'material'
    vim.g.gruvbox_material_disable_italic_comment = 1

    -- No background of its own: shows the terminal's, which is slightly see-through
    vim.g.gruvbox_material_transparent_background = 1

    -- Color the diagnostics next to the code by severity instead of grey
    vim.g.gruvbox_material_diagnostic_virtual_text = 'colored'

    -- Give the file tree the same background as the editor
    vim.api.nvim_create_autocmd('ColorScheme', {
      group = vim.api.nvim_create_augroup('gruvbox_material_custom', { clear = true }),
      pattern = 'gruvbox-material',
      callback = function()
        vim.api.nvim_set_hl(0, 'NeoTreeNormal', { link = 'Normal' })
        vim.api.nvim_set_hl(0, 'NeoTreeNormalNC', { link = 'Normal' })
        vim.api.nvim_set_hl(0, 'NeoTreeEndOfBuffer', { link = 'EndOfBuffer' })
      end,
    })

    vim.cmd.colorscheme 'gruvbox-material'
  end,
}
