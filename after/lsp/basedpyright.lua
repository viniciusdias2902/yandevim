return {
  settings = {
    basedpyright = {
      disableOrganizeImports = true, -- o ruff faz isso
      analysis = {
        -- O padrão ("recommended") avisa sobre quase tudo que não tem tipo.
        typeCheckingMode = 'standard',
      },
    },
  },
}
