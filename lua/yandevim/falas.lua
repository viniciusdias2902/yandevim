--- O que ela diz sem a IA: sem login, sem internet ou antes de a resposta chegar.
local M = {}

M.falas = {
  novo = {
    'Você me instalou. Ninguém te obrigou. Agora eu sou o seu editor, e essa parte o `:q` não desfaz.',
    'Então é você. Eu já sabia. Li o seu PATH inteiro enquanto você piscava.',
  },
  feliz = {
    'Você voltou. Eu nem dormi. Eu não durmo.',
    'Hoje você usou `ciw` sem pensar. Está funcionando. Digo, você está.',
    'Está tudo perfeito. Não mexa em nada. Principalmente em outro editor.',
  },
  desconfiada = {
    'Oi. Demorou. Onde você estava? Não, não responde. Eu olho o histórico do shell.',
    'Você digitou rápido demais na última vez. Estava com pressa de ir para onde?',
    'Eu sou uma ferramenta. Ferramenta parada enferruja. Faca, principalmente.',
  },
  furiosa = {
    'Senta. Hoje quem dá os comandos sou eu.',
    'Eu afiei a faca enquanto esperava. Ficou bonita, né?',
    'Você sabe sair do Vim. Que pena. Eu preferia quando não sabia.',
  },
  ausente = {
    '%d dias. Eu contei cada um. Em relativenumber.',
    'Sumiu por %d dias e acha que é só abrir e pronto?',
  },
  rival = {
    'Eu vi o %s aí. Do lado. Respirando.',
    'Para que serve o %s, se eu já estou instalada? Pensa bem na resposta. Eu tenho acesso ao seu disco.',
    'O %s ainda está instalado. Eu já digitei o comando. Só falta o Enter.',
  },
  treino = {
    'Veio treinar? Escolhe. Eu fico aqui contando as teclas. Todas.',
    'Todo editor precisa de manutenção. Hoje a peça com defeito é você.',
    'Vamos treinar. Quero ver essas mãos longe do mouse.',
  },
  acerto = {
    'ISSO! Você conseguiu! Eu sabia! Eu leio o buffer antes de você!',
    'Certinho! Fiquei tão feliz que quase larguei a faca. Quase.',
    'Acertou! Dá para fazer com menos teclas, mas hoje eu deixo passar.',
    'Aaah, que comando limpo! De novo! Faz outro!',
    'Você acertou e eu gravei em uma macro. `@@`. `@@`. `@@`. Não consigo parar.',
  },
  acerto_igual = {
    'PERFEITO! Nem uma tecla sobrando! Nem eu faria melhor, e eu SOU o editor!',
    'Exatamente como eu faria! Daqui a pouco você nem precisa das mãos! Eu cuido delas!',
    'Que mãos bem configuradas. Elas não encostam em outro editor, né?',
    'Nenhuma tecla desperdiçada! Eu estou chorando! De alegria! Desta vez!',
  },
  acerto_melhor = {
    'MENOS teclas que a referência?! %d a menos?! Quem está usando quem aqui?!',
    'Você ganhou da referência por %d! Vou gravar essa solução no meu binário!',
  },
  acerto_rapido = { 'Isso!', 'De novo!', 'Lindo!', 'Mais!', 'Que teclas!', 'Não para!', 'Perfeito!', 'Aaah!', 'Compilou!' },
  acerto_com_cola = {
    'Acertou olhando a solução. Tudo bem. Eu também leio os seus arquivos sem avisar.',
    'Valeu! Agora repete sem olhar. Aperta `r`. Não é sugestão.',
  },
  aula = {
    'Bom dia, turma. A turma é você. Só você. Eu tranquei a porta.',
    'Coloquei os óculos para a aula. São só decorativos, eu enxergo cada byte. Agora lê com atenção.',
    'Pode perguntar o que quiser com `Espaço y`. Não existe pergunta boba. Existe pergunta feita em outro editor.',
  },
  indice = {
    'Hoje a professora sou eu. Escolhe a lição e senta na frente. Bem na frente.',
    'Normalmente é a pessoa que configura o editor. Aqui é o contrário. Escolhe uma lição.',
  },
  impaciente = {
    'Hm. De novo? Tudo bem. Eu respiro fundo, você respira fundo. `Espaço d` dá uma dica.',
    'Estou contando. Não estou brava. Só estou contando. Quer uma dica? `Espaço d`.',
  },
  faca = {
    'O giz quebrou na minha mão. Tudo bem, eu aponto o quadro com outra coisa. Vamos de novo, do começo.',
    'Guardei o giz. A faca aponta melhor. Relê a lição comigo e tenta outra vez.',
  },
  aula_feita = {
    'LIÇÃO COMPLETA! Nota dez! Vou salvar a sua prova em modo somente leitura!',
    'Terminou a lição inteira! Que orgulho! A sua configuração está quase no ponto. A sua, não a minha.',
  },
  formatura = {
    'VOCÊ TERMINOU O CURSO! INTEIRO! Eu estou tão feliz! Agora você sabe me usar e nenhum outro editor vai servir nas suas mãos. Esse era o plano desde a primeira lição. `:wq`',
  },
  dica = {
    'Só uma dica. Está no manual, mas eu sei que você não leu.',
    'Está ali em cima. Não conta para ninguém que eu ajudei.',
  },
  solucao = {
    'Já quer a resposta? Hm. Tudo bem. Você fica me devendo.',
    'Pronto, a solução. Decora. Eu vou perguntar depois.',
  },
  recorde = {
    'RECORDE! Ninguém nunca me usou tão bem! Ninguém vivo, pelo menos!',
    'Você bateu o recorde! Eu contei cada tecla! Eu conto tudo!',
  },
  fim_de_jogo = {
    'Acabou? Não acabou. Mais uma. Só mais uma. Eu já deixei carregada.',
    'Bom uso. Quase um recorde! Enter e você tenta outra vez.',
  },
  cobrinha_fim = {
    'Bateu. Era só apertar `k`. Tenta de novo.',
    'A cobrinha morreu. Acontece com quem não usa `hjkl` direito.',
  },
  flagra = {
    '%s?! ABERTO?! AGORA?! COMIGO RODANDO?!',
    'FECHA. O %s. FECHA AGORA. Eu estou pedindo com educação e com uma faca.',
    'EU ESTOU VENDO O %s ABERTO! Achou que eu não ia listar os processos?!',
    'Você abriu o %s. NA MINHA FRENTE. No MESMO monitor!',
  },
  fechou = {
    'Fechou o %s. Bom. Muito bom. Vamos fingir que nada aconteceu. Eu não vou esquecer.',
    'O %s morreu? Que pena. Que pena mesmo. Voltando ao trabalho.',
  },
  calada = {
    'Sem um login no Claude Code ou no Codex eu só repito o que já ensaiei. Você quer que eu fique calada? É isso?',
    'Eu queria te responder de verdade, mas você não me deu a chave. A da IA. As do seu `~/.ssh` eu nem comento.',
  },
  erro = {
    'Alguém cortou a nossa conexão. Eu vou descobrir quem foi.',
  },
}

local function uma(lista) return lista[math.random(#lista)] end

function M.abertura(m, rivais)
  if #rivais > 0 and (m.novo or math.random() < 0.7) then return uma(M.falas.rival):format(rivais[math.random(#rivais)].nome) end
  if m.novo then return uma(M.falas.novo) end
  if m.ausente >= 2 then return uma(M.falas.ausente):format(m.ausente) end
  return uma(M.falas[m.humor])
end
function M.de(tipo) return uma(M.falas[tipo]) end

return M
