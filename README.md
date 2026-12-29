# Yandevim

Uma distribuição do Neovim com uma yandere dentro. Você instalou porque quis.

A Yande mora na homepage. Ela gosta de quem usa o Vim todo dia, sente falta de quem some e não suporta outros editores: se encontrar o VS Code, o Cursor, o Zed ou qualquer outro, ela avisa o que pretende fazer com ele.

**Ela só ameaça.** O `rm -rf` da tela é um texto. Nenhuma parte do código apaga arquivos, a conversa com o Claude não tem ferramentas e `test/tudo.lua` confere isso.

## Instalar

Precisa do Neovim 0.13 e dos programas do `Brewfile`. Não mexe no seu Neovim: a configuração fica em `~/.config/yandevim`.

```sh
ln -s "$PWD" ~/.config/yandevim
brew bundle
bin/yandevim
```

## Homepage

| Tecla | O que faz |
| --- | --- |
| `a` | abrir arquivo |
| `o` | abrir pasta |
| `r` | arquivos recentes |
| `p` | projetos |
| `b` | buscar texto |
| `n` | arquivo novo |
| `c` | conversar com ela |
| `v` | fazer o [curso de Vim](https://vim.viniciusdias.tech), se estiver instalado em `~/.config/curso-vim` |
| `s` | configuração |
| `q` | sair |

`j`, `k` e `Enter` também funcionam. De qualquer arquivo, `Espaço h` volta para ela e `Espaço y` faz uma pergunta.

## Perguntar no meio do código

`Espaço y` em um arquivo pergunta como fazer algo ali: "como apago esta função?", "como troco este nome em todo lugar?". A resposta aparece em um painel com o rosto dela e o cursor continua no código, para você já ir fazendo. Com uma seleção, a pergunta é sobre ela. `Esc` fecha e `Espaço Y` mostra a última resposta de novo.

Ela conhece esta configuração: recebe os arquivos de `lua/config`, `lua/plugins` e `after/lsp` e a lista de atalhos que valem no momento. Se você mudar um atalho, ela fica sabendo na próxima vez que abrir.

## Conversar

Com o [Claude Code](https://code.claude.com) instalado e com login, ela já responde, usando os limites do seu plano. Cada pessoa usa o próprio login: o Yandevim só chama o programa `claude` e não lê nem guarda credenciais. As conversas ficam no histórico do Claude Code, como qualquer outra.

Sem o Claude Code, ela usa a API, cobrada na sua conta do Claude Console:

```sh
ant auth login   # or set ANTHROPIC_API_KEY, ant CLI: https://platform.claude.com/docs/en/cli-sdks-libraries/cli/quickstart
```

Sem nenhum dos dois, ela usa falas prontas. Ela fala uma vez ao abrir e sempre que você conversa. Em `lua/config/yande.lua` dá para escolher o caminho (`via`), trocar o modelo, desligar a fala de abertura e desligar a animação.

Vão para o Claude: o que você escreve para ela, o humor, os dias e minutos de uso e os nomes dos outros editores instalados ou abertos. Quando você pergunta, vão também esta configuração e, em um arquivo, o nome dele e as 40 linhas antes e depois do cursor. Arquivos como `.env` e chaves não vão, e `ver_codigo = false` desliga o envio de código.

## Humor

Fica em `~/.local/share/yandevim/yande.json`, com os minutos de uso de cada dia. Dias seguidos e minutos na semana aumentam. Dias sem aparecer e outros editores instalados diminuem. Usar bastante vence até o ciúme.

Com outro editor **aberto**, ela fica furiosa na hora, onde você estiver, e só se acalma quando ele fecha. Isso não muda os pontos. Ela olha a lista de programas a cada 4 segundos (`vigiar = false` desliga) e não fecha nada.

## Onde fica cada coisa

| Arquivo | O que tem |
| --- | --- |
| `lua/yandevim/init.lua` | a homepage e a animação |
| `lua/yandevim/claude.lua` | a personagem e a conversa com a API |
| `lua/yandevim/contexto.lua` | o que ela sabe da configuração e do código |
| `lua/yandevim/falas.lua` | as falas prontas |
| `lua/yandevim/humor.lua`, `rivais.lua` | o humor e a procura por outros editores |
| `lua/tema.lua` | o tema vermelho |
| `arte/desenho.mjs` | o desenho dela, que gera `lua/yandevim/arte.lua` |
| `lua/config`, `lua/plugins` | o resto da configuração |

Testes: `nvim --clean -l test/tudo.lua`.

## Créditos

O tema segue a ideia do [Modus Vivendi](https://protesilaos.com/emacs/modus-themes), de Protesilaos Stavrou: fundo liso e contraste de pelo menos 7:1. As cores são próprias.
