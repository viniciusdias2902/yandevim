return {
  -- Count positions like basedpyright. Without this, lines with accents can be edited in the wrong place.
  capabilities = { general = { positionEncodings = { 'utf-16' } } },
  on_attach = function(client)
    -- K shows the documentation from basedpyright, not the one of the lint rule.
    client.server_capabilities.hoverProvider = false
  end,
}
