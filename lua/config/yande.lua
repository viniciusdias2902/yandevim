-- Como a Yande se comporta.
return {
  nome = 'Yande',
  -- O modelo do Claude que fala por ela. O claude-haiku-5-5 custa bem menos.
  modelo = 'claude-opus-5-6',
  -- Com false, ela só usa a API quando você puxa conversa. Ao abrir, valem as falas prontas.
  fala_ao_abrir = true,
  -- Piscar, respirar e mexer a boca.
  animar = true,
}
