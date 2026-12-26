local esp = (vim.env.IDF_TOOLS_PATH or vim.env.HOME .. '/.espressif') .. '/tools'

return {
  cmd = {
    'clangd',
    '--background-index',
    '--clang-tidy',
    '--completion-style=detailed',
    '--header-insertion=iwyu',
    '--function-arg-placeholders',
    '--pch-storage=memory',
    '-j=' .. math.max(1, math.floor(#vim.uv.cpu_info() / 2)),
    -- Cross compilers clangd may run to find their system headers. Native ones
    -- don't need this.
    '--query-driver=' .. esp .. '/**/bin/*-elf-gcc,' .. esp .. '/**/bin/*-elf-g++',
  },
}
