return {
  -- Conta posições como o basedpyright. Sem isso, linhas com acento podem ser editadas no lugar errado.
  capabilities = { general = { positionEncodings = { 'utf-16' } } },
  on_attach = function(client)
    -- K mostra a documentação do basedpyright, não a da regra de lint.
    client.server_capabilities.hoverProvider = false
  end,
}
