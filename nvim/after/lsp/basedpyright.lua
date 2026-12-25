return {
  settings = {
    basedpyright = {
      disableOrganizeImports = true, -- ruff does this
      analysis = {
        -- Real type errors only; the default also complains about missing
        -- annotations. A project's own pyproject.toml settings take priority.
        typeCheckingMode = 'standard',
      },
    },
  },
}
