-- Como a Yande se comporta.
return {
  nome = 'Yande',
  -- Quem fala por ela:
  --   'claude' usa o Claude Code instalado, com o seu login e os limites do seu plano
  --   'codex'  usa o Codex instalado, com o seu login
  --   'api'    usa créditos da API do Claude
  --   'auto'   usa o que você escolheu na homepage (tecla i) ou o que estiver instalado
  via = 'auto',
  -- O modelo do Claude que fala por ela. O claude-haiku-5-5 gasta bem menos.
  modelo = 'claude-opus-5-6',
  -- O modelo do Codex. Sem nada, vale o padrão dele.
  modelo_codex = nil,
  -- Com false, ela só usa a IA quando você puxa conversa. Ao abrir, valem as falas prontas.
  fala_ao_abrir = true,
  -- Nas perguntas feitas em um arquivo, enviar as 40 linhas antes e depois do cursor.
  -- Arquivos como .env e chaves nunca vão.
  ver_codigo = true,
  -- Piscar, respirar e mexer a boca.
  animar = true,
  -- Perceber quando outro editor está aberto. Ela olha a lista de programas a cada 4 segundos.
  vigiar = true,
}
