-- Como a Yande se comporta.
return {
  nome = 'Yande',
  -- Por onde ela fala com o Claude:
  --   'plano' usa o Claude Code instalado, com o seu login e os limites do seu plano
  --   'api'   usa créditos de API
  --   'auto'  usa o plano se o Claude Code estiver instalado e a API se não estiver
  via = 'auto',
  -- O modelo do Claude que fala por ela. O claude-haiku-5-5 gasta bem menos.
  modelo = 'claude-opus-5-6',
  -- Com false, ela só usa o Claude quando você puxa conversa. Ao abrir, valem as falas prontas.
  fala_ao_abrir = true,
  -- Nas perguntas feitas em um arquivo, enviar as 40 linhas antes e depois do cursor.
  -- Arquivos como .env e chaves nunca vão.
  ver_codigo = true,
  -- Piscar, respirar e mexer a boca.
  animar = true,
  -- Perceber quando outro editor está aberto. Ela olha a lista de programas a cada 4 segundos.
  vigiar = true,
}
