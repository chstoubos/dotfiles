return {
  on_attach = function(client)
    -- basedpyright's hover shows types and docs; ruff's only explains `noqa` codes
    client.server_capabilities.hoverProvider = false
  end,
}
