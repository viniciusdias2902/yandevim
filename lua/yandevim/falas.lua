--- O que ela diz sem o Claude: sem login, sem internet ou antes de a resposta chegar.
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
    'Sem o seu login no Claude eu só repito o que já ensaiei. Você quer que eu fique calada? É isso?',
    'Eu queria te responder de verdade, mas você não me deu a chave. A do Claude. A da sua casa eu já tenho.',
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
