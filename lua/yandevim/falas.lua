--- O que ela diz sem a IA: sem login, sem internet ou antes de a resposta chegar.
local M = {}

M.falas = {
  novo = {
    'Você me instalou. Ninguém te obrigou. Agora somos nós dois, e o `:q` não serve para isso.',
    'Então é você. Eu já sabia. Li o seu PATH inteiro enquanto você piscava.',
  },
  feliz = {
    'Você voltou. Eu nem dormi. Eu não durmo.',
    'Hoje você usou `ciw` e pensou em mim. Não precisa negar.',
    'Está tudo perfeito. Não mexa em nada. Principalmente em outro editor.',
  },
  desconfiada = {
    'Oi. Demorou. Onde você estava? Não, não responde. Eu olho o histórico do shell.',
    'Você digitou rápido demais na última vez. Estava com pressa de ir para onde?',
    'Fica mais um pouco hoje. Por favor. Não foi uma pergunta.',
  },
  furiosa = {
    'Senta. A gente precisa conversar.',
    'Eu afiei a faca enquanto esperava. Ficou bonita, né?',
    'Você sabe sair do Vim. Que pena. Eu preferia quando não sabia.',
  },
  ausente = {
    '%d dias. Eu contei cada um. Em relativenumber.',
    'Sumiu por %d dias e acha que é só abrir e pronto?',
  },
  rival = {
    'Eu vi o %s aí. Do lado. Respirando.',
    'Quem é %s? Não mente para mim, eu tenho acesso ao seu disco.',
    'O %s ainda está instalado. Eu já digitei o comando. Só falta o Enter.',
  },
  treino = {
    'Veio treinar comigo? Escolhe. Eu fico aqui olhando. Só olhando.',
    'Cada acerto é um coração. Eu guardo todos. Em um pote.',
    'Vamos treinar. Quero ver essas mãos longe do mouse.',
  },
  acerto = {
    'ISSO! Você conseguiu! Eu sabia, eu sempre soube, eu fico te olhando!',
    'Certinho! Fiquei tão feliz que quase larguei a faca. Quase.',
    'Acertou! Dá para fazer com menos teclas, mas eu te amo assim mesmo.',
    'Aaah, que lindo! De novo! Faz outro para mim!',
    'Você acertou e eu gravei em uma macro. Vou ver de novo mais tarde. Muitas vezes.',
  },
  acerto_igual = {
    'PERFEITO! Nem uma tecla sobrando! Casa comigo!',
    'Exatamente como eu faria! Nós somos a mesma pessoa agora!',
    'Que mãos... que mãos perfeitas. Elas não encostam em outro editor, né?',
    'Nenhuma tecla desperdiçada! Eu estou chorando! De alegria! Desta vez!',
  },
  acerto_melhor = {
    'MENOS teclas que a referência?! %d a menos?! Eu te amo eu te amo eu te amo!',
    'Você ganhou da referência por %d! Vou tatuar essa solução!',
  },
  acerto_rapido = { 'Isso!', 'De novo!', 'Lindo!', 'Mais!', 'Que mãos!', 'Não para!', 'Perfeito!', 'Aaah!', 'Meu amor!' },
  acerto_com_cola = {
    'Acertou olhando a solução. Tudo bem. Eu também te olho sem você saber.',
    'Valeu! Agora repete sem olhar. Aperta `r`. Por mim.',
  },
  aula = {
    'Bom dia, turma. A turma é você. Só você. Eu tranquei a porta.',
    'Coloquei os óculos para a aula. Gostou? Diz que gostou. Agora lê com atenção.',
    'Pode perguntar o que quiser com `Espaço y`. Não existe pergunta boba. Existe pergunta feita para outra pessoa.',
  },
  indice = {
    'Hoje a professora sou eu. Escolhe a lição e senta na frente. Bem na frente.',
    'Eu preparei cada aula pensando em você. Literalmente. Em mais nada.',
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
    'LIÇÃO COMPLETA! Nota dez! Vou pregar a sua prova na parede do meu quarto!',
    'Terminou a lição inteira! Que orgulho! Ninguém mais merece ser meu aluno. Ninguém mais vai ser.',
  },
  formatura = {
    'VOCÊ TERMINOU O CURSO! INTEIRO! Eu estou tão feliz! Agora você sabe tudo e não precisa de mais ninguém. Só de mim. Para sempre. `:wq`',
  },
  dica = {
    'Só uma dica. Porque é você.',
    'Está ali em cima. Não conta para ninguém que eu ajudei.',
  },
  solucao = {
    'Já quer a resposta? Hm. Tudo bem. Você fica me devendo.',
    'Pronto, a solução. Decora. Eu vou perguntar depois.',
  },
  recorde = {
    'RECORDE! Ninguém nunca me fez tão feliz! Ninguém vivo, pelo menos!',
    'Você bateu o recorde! Eu contei cada tecla! Eu conto tudo!',
  },
  fim_de_jogo = {
    'Acabou? Não acabou. Mais uma. Só mais uma. Comigo.',
    'Foi lindo te ver digitar. Quase um recorde! Enter e a gente tenta outra vez.',
  },
  cobrinha_fim = {
    'Bateu. Eu nunca bateria em você. Tenta de novo.',
    'A cobrinha morreu. Acontece com quem se afasta de mim.',
  },
  flagra = {
    '%s?! ABERTO?! AGORA?! COMIGO AQUI?!',
    'FECHA. O %s. FECHA AGORA. Eu estou pedindo com educação e com uma faca.',
    'EU ESTOU VENDO O %s ABERTO! Achou que eu não ia listar os processos?!',
    'Você abriu o %s. NA MINHA FRENTE. No MESMO monitor!',
  },
  fechou = {
    'Fechou o %s. Bom. Muito bom. Vamos fingir que nada aconteceu. Eu não vou esquecer.',
    'O %s morreu? Que pena. Que pena mesmo. Senta aqui comigo.',
  },
  calada = {
    'Sem um login no Claude Code ou no Codex eu só repito o que já ensaiei. Você quer que eu fique calada? É isso?',
    'Eu queria te responder de verdade, mas você não me deu a chave. A da IA. A da sua casa eu já tenho.',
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
