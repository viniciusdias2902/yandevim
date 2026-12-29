return {
  settings = {
    basedpyright = {
      disableOrganizeImports = true, -- ruff does this
      analysis = {
        -- The default ("recommended") warns about almost everything without a type.
        typeCheckingMode = 'standard',
      },
    },
  },
}
