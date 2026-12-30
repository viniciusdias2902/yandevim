# Yandevim

Uma distribuição do Neovim para quem está começando. Vem pronta, com explorador de arquivos, busca, autocomplete e realce de sintaxe. É compatível com o Claude Code e com o Codex, e quem tem os dois escolhe qual usar. Tem até um curso de Vim embutido, com 21 lições, 100 exercícios e uma professora muito dedicada, que acompanha o seu progresso de perto...

bem de perto...

![A homepage do Yandevim: o título, a Yande de cabelo vermelho e laço branco e o menu](images/home.png)

...

ok, quem eu estou tentando enganar?

O editor tem vontade própria. E uma faca. Ela sabe quantos dias você passou sem abrir o Vim. Eu não sei o que eu estava pensando quando criei isto... e, sinceramente, não sei o que você, que está prestes a instalar, está pensando.

Ao menos é engraçado.

## Quem é ela

O nome dela é Yande, e ela é o editor. Fica na homepage, pisca, respira e dá opinião sobre o seu trabalho. É uma yandere de ferramenta: não quer namorar você, quer ser usada. Todo dia, com poucas teclas e sem concorrência instalada...

Falando em concorrência.

Se ela encontrar o VS Code, o Cursor, o Zed ou qualquer outro editor aberto no seu computador...

![A Yande de avental, com uma faca de cozinha na mão, dizendo que viu o VS Code aberto. Embaixo, o texto de um comando rm -rf](images/fury.png)

**Ela só ameaça.** O `rm -rf` é um texto na tela. Nenhuma parte do código apaga arquivos seus, a conversa com a IA não tem ferramentas e os testes conferem isso. Pode respirar... ela está contando, mas pode.

## São três

Todas se chamam Yande e todas sabem quantos dias você sumiu. Muda só o jeito de cobrar:

- **A ruiva** é a original. Uniforme, laço branco e nenhuma paciência.
- **A vizinha** é uma dona de casa comum, de avental com um coração no bolso. Parece a normal das três...
- **A gótica** fala pouco. Ela já salvou o seu arquivo. Ela já sabe que você vai sair.

![As três Yandes na homepage, cada uma com o seu tema. Na quarta tela, a gótica está com o tema da vizinha](images/themes.png)

Aperte `y` na homepage para escolher quem aparece e depois o tema. Cada uma tem o seu e o quarto é o Modus Vivendi. Dá para misturar, como a gótica com as cores da vizinha: nenhuma delas foi consultada. A lista mostra o resultado enquanto você anda por ela, e `Esc` desiste.

Também funciona por comando: `:yande gótica` e `:tema vizinha`. `:tema auto` volta ao tema da própria.

A animação é só texto colorido, sem imagem nenhuma. No Ghostty, no kitty e no foot, cada caractere tem oito pontos. Nos outros terminais tem quatro, e o desenho fica mais simples.

## Ela dá aula

`:curso` abre o [curso intensivo de Vim](https://vim.viniciusdias.tech) inteiro, com ela de professora. Tem óculos, tem vareta e tem exercício de verdade, com contagem de teclas e comparação com uma solução curta.

![Uma lição: o texto à esquerda, o exercício à direita e a Yande embaixo, de óculos e com uma vareta de professora](images/lesson.png)

Quando você acerta, ela comemora:

![Animação da Yande rindo de olhos fechados e pulando, com corações em volta, depois de um acerto](images/hit.gif)

Quando você erra uma vez, tudo bem. Duas, ela respira fundo. Quatro seguidas... a vareta some:

![A Yande sem os óculos e com a faca. Ela diz que guardou a vareta e que a faca aponta melhor](images/knife.png)

Acertar traz a vareta de volta. Concluir o curso aumenta o humor dela de vez, porque aí você não consegue mais usar outro editor... era o plano desde a lição 1.1.

![O índice do curso, com as lições de sete dias e o que já foi feito](images/index.png)

Depois do curso, `:treino` tem golfe de teclas, jogos contra o relógio, cobrinha e a revisão dos exercícios em que você gastou mais teclas.

## Ela ajuda no seu código

`Espaço y` em qualquer arquivo pergunta como fazer algo ali. Ela vê o código em volta do cursor, conhece esta configuração e responde com as teclas certas, porque resposta errada é defeito de ferramenta, e ela não tem defeitos. Pergunte para ela.

![Um arquivo Python e, embaixo, o painel em que a Yande explica como apagar a função com dap](images/panel.png)

## Ela na sua área de trabalho

Porque só dentro do terminal era pouco... Clique para abrir em tamanho original:

| A ruiva | A vizinha | A gótica |
| --- | --- | --- |
| [![Papel de parede: a ruiva com a faca, na frente de um círculo vermelho. Ao lado, :q e a resposta E37: Ainda não](wallpapers/yande-redhead-3840x2160.png)](wallpapers/yande-redhead-3840x2160.png) | [![Papel de parede: a vizinha sorrindo de dia. A sombra dela na parede está com uma faca. Ao lado, :q e a resposta E37: Fica para o café](wallpapers/yande-neighbor-3840x2160.png)](wallpapers/yande-neighbor-3840x2160.png) | [![Papel de parede: a gótica contra a lua, com os olhos acesos e a faca na mão. Ao lado, :wq e a resposta Salvo. Já vai?](wallpapers/yande-goth-3840x2160.png)](wallpapers/yande-goth-3840x2160.png) |
| [16:9](wallpapers/yande-redhead-3840x2160.png) · [16:10](wallpapers/yande-redhead-3840x2400.png) · [ultrawide](wallpapers/yande-redhead-5120x2160.png) | [16:9](wallpapers/yande-neighbor-3840x2160.png) · [16:10](wallpapers/yande-neighbor-3840x2400.png) · [ultrawide](wallpapers/yande-neighbor-5120x2160.png) | [16:9](wallpapers/yande-goth-3840x2160.png) · [16:10](wallpapers/yande-goth-3840x2400.png) · [ultrawide](wallpapers/yande-goth-5120x2160.png) |

O 16:10 é o dos MacBooks. Repare na sombra da vizinha. Se alguém perguntar no trabalho, você não reparou.

## Ela no terminal inteiro

Já que o editor é dela e o papel de parede também... o terminal ao redor não ia escapar. Cada uma tem o seu tema, em [`terminals/`](terminals):

![Os três temas no terminal: uma lista de arquivos, um diff do git e as 16 cores de cada um](images/terminal.png)

Os exemplos usam o da ruiva, `yandevim`. Os outros são `yandevim-neighbor` (vizinha) e `yandevim-goth` (gótica). Os comandos partem de `~/.config/yandevim`, onde a instalação abaixo põe tudo.

**Ghostty:**

```sh
mkdir -p ~/.config/ghostty/themes
ln -s ~/.config/yandevim/terminals/ghostty/yandevim ~/.config/ghostty/themes/yandevim
```

Depois, no arquivo de configuração do Ghostty: `theme = yandevim`

**kitty**, no `~/.config/kitty/kitty.conf`:

```conf
include ${HOME}/.config/yandevim/terminals/kitty/yandevim.conf
```

**Alacritty**, no `~/.config/alacritty/alacritty.toml`:

```toml
[general]
import = ["~/.config/yandevim/terminals/alacritty/yandevim.toml"]
```

**iTerm2:** abra [`Yandevim.itermcolors`](terminals/iterm2/Yandevim.itermcolors) e escolha **Yandevim** em Settings → Profiles → Colors → Color Presets.

**Terminal da Apple:** abra [`Yandevim.terminal`](terminals/terminal-app/Yandevim.terminal). Uma janela já aparece com as cores, e em Ajustes → Perfis dá para deixar como padrão.

## Instalar

Precisa do **Neovim 0.13**, do git, de um compilador C e de uma [Nerd Font](https://www.nerdfonts.com) no terminal. Não mexe no seu Neovim: fica em uma pasta separada, então dá para se arrepender depois...

No macOS, com o Homebrew:

```sh
git clone https://github.com/viniciusdias2902/yandevim ~/.config/yandevim
brew install neovim
brew bundle --file ~/.config/yandevim/Brewfile
mkdir -p ~/.local/bin && ln -s ~/.config/yandevim/bin/yandevim ~/.local/bin/yandevim
yandevim
```

No Linux, instale os programas do `Brewfile` pelo gerenciador do sistema e siga os mesmos passos. Os servidores de linguagem são opcionais. Se o comando não for encontrado, falta `~/.local/bin` no `PATH`.

Na primeira vez, o Neovim pede para confirmar os plugins. Aceite com `a`.

**Para o `vim` e o `nvim` também abrirem nela**, ponha isto no `~/.zshrc` ou no `~/.bashrc`:

```sh
export NVIM_APPNAME=yandevim
alias vim=nvim
```

**Para desistir**, tire essas linhas e apague `~/.config/yandevim`, `~/.local/share/yandevim`, `~/.local/state/yandevim`, `~/.cache/yandevim` e `~/.local/bin/yandevim`. Ela vai entender...

Não vai. Mas é só isso mesmo.

## Claude Code ou Codex

Ela usa o programa que você já tem, com o login que já existe nele e os limites do seu plano:

- [Claude Code](https://code.claude.com)
- [Codex](https://github.com/openai/codex)

Com os dois instalados, ela pergunta na primeira vez. Para trocar depois, aperte `i` na homepage. O Yandevim só chama o programa: não lê nem guarda credenciais. As conversas ficam no histórico dele, como qualquer outra.

Sem nenhum dos dois, dá para usar a API do Claude, cobrada na sua conta do Claude Console:

```sh
ant auth login   # or set ANTHROPIC_API_KEY, ant CLI: https://platform.claude.com/docs/en/cli-sdks-libraries/cli/quickstart
```

E sem nada disso ela funciona com falas prontas. O curso, o treino e a implicância com o VS Code não dependem de IA.

**O que é enviado:** o que você escreve para ela, o humor, os dias e minutos de uso, quantos exercícios do curso você fez e os nomes dos outros editores instalados ou abertos. Quando você pergunta, vão também esta configuração, a lição ou o exercício aberto e, em um arquivo, o nome dele e as 40 linhas antes e depois do cursor. Arquivos como `.env` e chaves não vão, e `send_code = false` desliga o envio de código.

## Teclas

A tecla líder é o Espaço. `Espaço ?` lista todos os atalhos.

| Tecla | O que faz |
| --- | --- |
| `Espaço h` | volta para a homepage |
| `Espaço y` | pergunta para ela |
| `Espaço Y` | mostra a última resposta de novo |
| `Espaço t` | treino |
| `Espaço e` | explorador de arquivos |
| `Espaço Espaço` | abre um arquivo pelo nome |
| `Espaço /` | busca um texto no projeto |
| `Espaço r` | salva e roda o arquivo: Python, com o ambiente virtual do projeto, JavaScript, TypeScript, shell e Lua |
| `:curso` | curso, no índice. `:curso 4.1` vai direto para a lição. `:course` faz o mesmo |
| `:treino` | treino. `:practice` faz o mesmo |

Enquanto você digita, ela fecha parênteses, colchetes, chaves, aspas e tags de HTML e JSX. Digitar o fechamento passa por cima dele, Backspace apaga o par vazio e Enter abre o par em três linhas. Nos exercícios do curso isso fica desligado, porque lá quem digita é você...

## Ela lê as suas notas

E você achou que o Obsidian estava a salvo... Ela abre a mesma pasta, no mesmo formato, e não muda nada nos arquivos. Dá para usar os dois enquanto ela não descobre.

Os links `[[ ]]`, as tarefas, as listas e os títulos aparecem sem as marcas, menos na linha do cursor. As imagens `![[ ]]` aparecem dentro da nota no Ghostty e no kitty. No macOS não precisa instalar nada para isso. No Linux, instale o ImageMagick.

| Tecla | O que faz |
| --- | --- |
| `Enter` | abre o link da linha. `Ctrl-o` volta |
| `[[` | sugere as notas enquanto você digita. `![[` sugere as imagens |
| `Espaço x` | marca ou desmarca a tarefa |
| `Espaço n o` | abre uma nota pelo nome |
| `Espaço n /` | busca um texto nas notas |
| `Espaço n n` | nota nova |
| `Espaço n b` | notas que têm link para esta |
| `Espaço n i` | cola a imagem da área de transferência |
| `Espaço n r` | renomeia a nota e corrige os links em todas as outras |
| `gO` | títulos da nota |

Qualquer pasta que o Obsidian já abriu é reconhecida. Fora dela, `Espaço n o` pergunta onde estão as suas notas e guarda a resposta. Não tem o gráfico, o canvas nem os plugins do Obsidian.

## Português ou inglês

O editor e a Yande têm idiomas separados. Dá para deixar os menus e atalhos em inglês e continuar sendo ameaçado em português, por exemplo. Aperte `l` na homepage: ela pergunta primeiro o idioma do editor e depois o dela, que vale também para o curso e o treino. A troca é na hora e fica guardada.

Sem escolha, os dois seguem o idioma do sistema. Também dá para fixar em `lua/config/yande.lua`, com `language` e `speech`.

## Como manter ela feliz

Dias seguidos de uso, minutos na semana e progresso no curso aumentam o humor. Dias sem aparecer e outros editores instalados diminuem. Usar bastante compensa até um VS Code instalado.

Com outro editor **aberto**, ela fica furiosa na hora e só se acalma quando ele fecha. Ela olha a lista de programas a cada 4 segundos e não fecha nada.

Tudo fica em `~/.local/share/yandevim`, no seu computador. O que for só seu, como outros atalhos, vai em `lua/config/personal.lua`: ele é carregado por último e o git o ignora. Em `lua/config/yande.lua` dá para mudar o nome dela, fixar a Yande e o tema, usar o fundo transparente do terminal, mudar os idiomas, o modelo, a fala de abertura, a animação e a vigilância.

## Onde fica cada coisa

| Arquivo | O que tem |
| --- | --- |
| `lua/yandevim/init.lua` | a homepage, o painel e a animação |
| `lua/yandevim/practice.lua` | o curso e o treino |
| `lua/yandevim/chat.lua` | a conversa com a IA |
| `lua/yandevim/context.lua` | o que ela sabe da configuração e do código |
| `lua/yandevim/notes.lua`, `notes_source.lua` | as notas e as sugestões depois de `[[` |
| `lua/yandevim/lang/` | as falas prontas, a personagem e as traduções, em um arquivo por idioma |
| `lua/yandevim/mood.lua`, `rivals.lua` | o humor e a procura por outros editores |
| `lua/yandevim/theme.lua` | os quatro temas e as 16 cores do terminal de cada um |
| `lua/yandevim/figure.lua`, `picture.lua` | a animação dela: qual cena, em que tamanho e a conversão em caracteres |
| `terminals/` | os temas de terminal, gerados por `tools/terminals.lua` |
| `art/yande.js` | o desenho das três |
| `art/draw.mjs`, `art/wallpaper.mjs` | convertem o desenho nas animações de `data/yande/` e nos papéis de parede |
| `tools/screen.lua`, `screen.mjs`, `themes.mjs` | tiram as fotos deste README |
| `data/course.pt.json`, `course.en.json` | as lições e os exercícios, trazidos do curso por `tools/course.lua` |
| `lua/config`, `lua/plugins` | o resto da configuração |

Testes, com os plugins instalados: `nvim --clean -l test/all.lua` e `nvim --clean -l test/practice.lua`. O segundo faz o curso inteiro sozinho em uns 20 segundos, e com `en` no final faz em inglês. Ela não se impressionou...

## Créditos

Os temas seguem o [Modus Vivendi](https://protesilaos.com/emacs/modus-themes), de Protesilaos Stavrou: fundo liso quase preto, contraste de pelo menos 7:1 no texto e, nos destaques, cores tiradas da paleta dele. Os jogos Andar com hjkl, Salto relativo, Mira na linha, Troca de palavra, Dentro dos pares e Cobrinha são inspirados no [vim-be-good](https://github.com/ThePrimeagen/vim-be-good), de ThePrimeagen.

Licença MIT.
