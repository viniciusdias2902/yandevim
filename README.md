# Yandevim

Uma distribuição do Neovim para quem está começando. Vem pronta, com explorador de arquivos, busca, autocomplete e realce de sintaxe. É compatível com o Claude Code e com o Codex, e quem tem os dois escolhe qual usar. Tem até um curso de Vim embutido, com 21 lições, 100 exercícios e uma professora muito dedicada, que acompanha o seu progresso de perto...

bem de perto...

![Animação da homepage: a Yandevim pisca e fala, pega a faca quando alguém usa as setas e guarda quando voltam ao hjkl](images/homepage.gif)

...

ok, quem eu estou tentando enganar?

O editor tem vontade própria. E uma faca. Ela sabe quantos dias você passou sem abrir o Vim. Eu não sei o que eu estava pensando quando criei isto... e, sinceramente, não sei o que você, que está prestes a instalar, está pensando.

Ao menos é engraçado.

## Quem é ela

O nome dela é Yandevim, igual ao do editor, porque ela é o editor. Fica na homepage, pisca, respira e dá opinião sobre o seu trabalho. Tem o temperamento de uma ferramenta que leva o serviço a sério demais: exige uso diário, poucas teclas e nenhuma concorrência instalada...

Falando em concorrência.

Se ela encontrar o VS Code, o Cursor, o Zed ou outro editor aberto no seu computador... O Obsidian também conta. Ela abre as mesmas notas, então considera pessoal.

![Animação da Yandevim de avental, com uma faca de cozinha na mão, dizendo que viu o VS Code aberto. Embaixo, o texto de um comando rm -rf](images/rival.gif)

**Aviso:** a remoção do VS Code, do Obsidian e dos outros ainda é teatral. O `rm -rf` é só um texto na tela, nenhuma parte do código desinstala programas ou apaga arquivos seus e os testes conferem isso. Estamos nos esforçando muito para corrigir esse defeito nas próximas versões!

## Não use as setas

As setas ficam longe. O `hjkl` fica embaixo dos seus dedos. Ela já explicou isso uma vez...

![Animação de um arquivo Python, com as teclas desenhadas embaixo. As setas são usadas e a Yandevim aparece no canto com a faca. Depois de insistir, um golpe corta as setas ao meio e a faca fica suja de sangue. Com hjkl, ela guarda a faca e some aos poucos](images/arrow-death.gif)

*As teclas embaixo são só para mostrar o que está sendo apertado. O destino das setas é esse mesmo...*

1. Você usa uma seta e ela aparece no canto da tela, já com a faca na mão. Vale em qualquer arquivo e na homepage.
2. Você volta para o `hjkl`, ela guarda a faca e some devagar. Ninguém se machucou.
3. Você continua nas setas por mais alguns segundos... e as setas param de funcionar até você abrir o editor de novo.

Nos modos de inserção, na linha de comando e nas buscas, as setas continuam liberadas. Ela tem limites. Quem não quiser nada disso põe `arrows = false` em `lua/config/yande.lua`.

## São três

Todas se chamam Yandevim e todas sabem quantos dias você sumiu. Muda só o jeito de cobrar:

- **A ruiva** é a original. Uniforme, laço branco e nenhuma paciência.
- **A vizinha** é uma dona de casa comum, de avental com um coração no bolso. Parece a normal das três...
- **A gótica** fala pouco. Ela já salvou o seu arquivo. Ela já sabe que você vai sair.

![Animação das três, lado a lado: a ruiva, a vizinha e a gótica](images/three.gif)

Aperte `y` na homepage para escolher quem aparece e depois o tema. Cada uma tem o seu e o quarto é o Modus Vivendi. Dá para misturar, como a gótica com as cores da vizinha: nenhuma delas foi consultada. A lista mostra o resultado enquanto você anda por ela, e `Esc` desiste.

![As três na homepage, cada uma com o seu tema. Na quarta tela, a gótica está com o tema da vizinha](images/four-themes.png)

Também funciona por comando: `:yandevim gotica` e `:tema vizinha`. `:tema auto` volta ao tema da própria.

No Ghostty e no kitty, ela é desenhada como imagem, com 480×480 pontos. Nos outros terminais, a mesma animação vira texto colorido. Ela se adapta ao que você tem, só não prometeu gostar... Para escolher, use `drawing` em `lua/config/yande.lua`.

## Ela dá aula

`:curso` abre o [curso intensivo de Vim](https://vim.viniciusdias.tech) inteiro, com ela de professora. Tem óculos, tem vareta e tem exercício de verdade, com contagem de teclas e comparação com uma solução curta.

![Uma lição: o texto à esquerda, o exercício à direita e a Yandevim embaixo, de óculos e com uma vareta de professora](images/lesson-page.png)

Quando você acerta, ela comemora:

![Animação da Yandevim rindo de olhos fechados e pulando, com corações em volta, depois de um acerto](images/celebrate.gif)

Quando você erra uma vez, tudo bem. Duas, ela respira fundo. Quatro seguidas... a vareta some:

![Animação da Yandevim sem os óculos e com a faca. Ela diz que guardou a vareta e que a faca aponta melhor](images/mistakes.gif)

Acertar traz a vareta de volta. Concluir o curso aumenta o humor dela de vez, porque aí você não consegue mais usar outro editor... era o plano desde a lição 1.1.

![O índice do curso, com as lições de sete dias e o que já foi feito](images/course-index.png)

Depois do curso, `:treino` tem golfe de teclas, jogos contra o relógio, cobrinha e a revisão dos exercícios em que você gastou mais teclas.

## Ela ajuda no seu código

`Espaço y` em qualquer arquivo pergunta como fazer algo ali. Ela vê o código em volta do cursor, conhece esta configuração e responde com as teclas certas, porque resposta errada é defeito de ferramenta, e ela não tem defeitos. Pergunte para ela.

![Um arquivo Python e, embaixo, o painel em que a Yandevim explica como apagar a função com dap](images/answer-panel.png)

## Ela na sua área de trabalho

Porque só dentro do terminal era pouco... Clique para abrir em tamanho original:

| A ruiva | A vizinha | A gótica |
| --- | --- | --- |
| [![Papel de parede: a ruiva com a faca, na frente de um círculo vermelho. Ao lado, :q e a resposta E37: Ainda não](wallpapers/yande-redhead-3840x2160.png)](wallpapers/yande-redhead-3840x2160.png) | [![Papel de parede: a vizinha sorrindo de dia. A sombra dela na parede está com uma faca. Ao lado, :q e a resposta E37: Fica para o café](wallpapers/yande-neighbor-3840x2160.png)](wallpapers/yande-neighbor-3840x2160.png) | [![Papel de parede: a gótica contra a lua, com os olhos acesos e a faca na mão. Ao lado, :wq e a resposta Salvo. Já vai?](wallpapers/yande-goth-3840x2160.png)](wallpapers/yande-goth-3840x2160.png) |
| [16:9](wallpapers/yande-redhead-3840x2160.png) · [16:10](wallpapers/yande-redhead-3840x2400.png) · [ultrawide](wallpapers/yande-redhead-5120x2160.png) | [16:9](wallpapers/yande-neighbor-3840x2160.png) · [16:10](wallpapers/yande-neighbor-3840x2400.png) · [ultrawide](wallpapers/yande-neighbor-5120x2160.png) | [16:9](wallpapers/yande-goth-3840x2160.png) · [16:10](wallpapers/yande-goth-3840x2400.png) · [ultrawide](wallpapers/yande-goth-5120x2160.png) |

O 16:10 é o dos MacBooks. Repare na sombra da vizinha. Se alguém perguntar no trabalho, você não reparou.

## Ela no terminal inteiro

Já que o editor é dela e o papel de parede também... o terminal ao redor não ia escapar. Cada uma tem o seu tema, em [`terminals/`](terminals):

![Os três temas no terminal: uma lista de arquivos, um diff do git e as 16 cores de cada um](images/terminal-themes.png)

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
| `Espaço r` | salva e roda o arquivo: Python, com o ambiente virtual do projeto, JavaScript, TypeScript, shell e Lua. Quando termina, `Espaço r` de novo fecha a saída |
| `Ctrl-/` | abre e fecha um terminal embaixo, na pasta do arquivo aberto. Cada pasta tem o seu, e o que está rodando nele continua |
| `:curso` | curso, no índice. `:curso 4.1` vai direto para a lição. `:course` faz o mesmo |
| `:treino` | treino. `:practice` faz o mesmo |

Enquanto você digita, ela fecha parênteses, colchetes, chaves, aspas e tags de HTML e JSX. Digitar o fechamento passa por cima dele, Backspace apaga o par vazio e Enter abre o par em três linhas. Nos exercícios do curso isso fica desligado, porque lá quem digita é você...

## Ela lê as suas notas

E você achou que o Obsidian estava a salvo... Ela abre a mesma pasta, no mesmo formato, e não muda nada nos arquivos. Dá para usar os dois, mas ela sabe quando ele está aberto.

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

O editor e a fala dela têm idiomas separados. Dá para deixar os menus e atalhos em inglês e continuar sendo ameaçado em português, por exemplo. Aperte `l` na homepage: ela pergunta primeiro o idioma do editor e depois o dela, que vale também para o curso e o treino. A troca é na hora e fica guardada.

Sem escolha, os dois seguem o idioma do sistema. Também dá para fixar em `lua/config/yande.lua`, com `language` e `speech`.

## Como manter ela feliz

Dias seguidos de uso, minutos na semana e progresso no curso aumentam o humor. Dias sem aparecer e outros editores instalados diminuem, e o Obsidian entra na conta. Usar bastante compensa até um VS Code instalado.

Com outro editor **aberto**, ela fica furiosa na hora e só se acalma quando ele fecha. Ela olha a lista de programas a cada 4 segundos e não fecha nada.

Tudo fica em `~/.local/share/yandevim`, no seu computador. O que for só seu, como outros atalhos, vai em `lua/config/personal.lua`: ele é carregado por último e o git o ignora. Em `lua/config/yande.lua` dá para mudar o nome dela, fixar qual das três aparece e o tema, usar o fundo transparente do terminal, mudar os idiomas, o modelo, a fala de abertura, a animação e a vigilância.

## Onde fica cada coisa

| Arquivo | O que tem |
| --- | --- |
| `lua/config`, `lua/plugins` | as opções, os atalhos e os plugins. É por aqui que se muda o editor |
| `lua/config/yande.lua` | as opções dela |
| `lua/yandevim/init.lua` | junta as partes de baixo |
| `lua/yandevim/session.lua` | o humor, o que ela está dizendo e o relógio da animação |
| `lua/yandevim/homepage.lua`, `menu.lua`, `panel.lua` | a homepage, o menu dela e o painel sobre o código |
| `lua/yandevim/talk.lua`, `chat.lua`, `context.lua` | a conversa, a ligação com a IA e o que ela sabe da configuração e do código |
| `lua/yandevim/choose.lua`, `commands.lua` | as escolhas de IA, personagem, tema e idioma, e os comandos |
| `lua/yandevim/practice/` | o curso e o treino: `exercises.lua`, `race.lua` e `snake.lua` são os jogos, e `stage.lua` é onde eles rodam |
| `lua/yandevim/records.lua` | o que já foi feito no curso e os recordes |
| `lua/yandevim/notes.lua`, `notes_source.lua`, `markdown.lua` | as notas, as sugestões depois de `[[` e o visual do Markdown |
| `lua/yandevim/lang/` | as falas prontas, a personagem e as traduções, em um arquivo por idioma |
| `lua/yandevim/mood.lua`, `rivals.lua`, `watch.lua` | o cálculo do humor, a procura por outros editores e a reação a eles |
| `lua/yandevim/theme.lua` | os quatro temas e as 16 cores do terminal de cada um |
| `lua/yandevim/figure.lua` | a animação dela: qual cena, qual quadro e em que tamanho |
| `lua/yandevim/film.lua`, `image.lua`, `picture.lua` | leem os quadros e desenham como imagem ou como texto |
| `lua/yandevim/arrows.lua` | o que acontece com quem usa as setas |
| `terminals/` | os temas de terminal, gerados por `tools/terminals.lua` |
| `art/yande.js` | o desenho das três |
| `art/draw.mjs`, `codec.mjs`, `wallpaper.mjs` | convertem o desenho nas animações de `data/yande/` e nos papéis de parede |
| `tools/screen.lua`, `screen.mjs`, `themes.mjs` | tiram as fotos deste README |
| `data/course.pt.json`, `course.en.json` | as lições e os exercícios, trazidos do curso por `tools/course.lua` |

A homepage, o painel, o treino e as setas são lugares onde ela aparece. Cada um tem `alive()`, `visible()` e `draw()`, e o `init.lua` entrega todos para a `session.lua`, que não conhece nenhum pelo nome. Para criar outro lugar, basta fazer o mesmo.

Testes, com os plugins instalados: `nvim --clean -l test/all.lua` e `nvim --clean -l test/practice.lua`. O segundo faz o curso inteiro sozinho em uns 20 segundos, e com `en` no final faz em inglês. Ela não se impressionou...

## Um aviso sério, para variar

O Yandevim é uma sátira. Ele pega um clichê dos animes, a personagem possessiva, e o aplica a um editor de texto, porque um editor com ciúme do VS Code é uma ideia absurda. Não foi criado para simular uma relação romântica de nenhum tipo. A personagem foi escrita para não ir por esse caminho e a instrução que a IA recebe diz o mesmo.

Isso é de propósito. Em 1956, Donald Horton e R. Richard Wohl deram o nome de *interação parassocial* à sensação de intimidade com alguém que só existe do outro lado da tela [1]. Hoje o outro lado responde e ainda não se sabe bem o que isso faz com as pessoas. Em um experimento de quatro semanas com 981 participantes, quem escolheu usar mais o chatbot relatou resultados um pouco piores em solidão, convívio, dependência emocional e uso problemático [2]. Em um estudo com 1.131 usuários do CharacterAI, ter a companhia como uso principal apareceu junto de menos bem-estar [3]. São associações, que não provam causa, mas bastam para eu preferir que a piada fique só na piada.

Ela é um desenho com uma faca e opiniões sobre `hjkl`. Se um dia a conversa com ela começar a ocupar o lugar de uma pessoa, feche o editor e chame alguém. Ela vai reclamar. Pode deixar reclamando.

1. Horton, D.; Wohl, R. R. [Mass Communication and Para-Social Interaction: Observations on Intimacy at a Distance](https://doi.org/10.1080/00332747.1956.11023049). *Psychiatry*, v. 19, n. 3, p. 215–229, 1956.
2. Fang, C. M. et al. [How AI and Human Behaviors Shape Psychosocial Effects of Extended Chatbot Use](https://arxiv.org/abs/2503.17473). arXiv, 2025.
3. Zhang, Y. et al. [The Rise of AI Companions: Interaction with AI Companions and Psychological Well-being](https://arxiv.org/abs/2506.12605). arXiv, 2025.

## Créditos

Os temas seguem o [Modus Vivendi](https://protesilaos.com/emacs/modus-themes), de Protesilaos Stavrou: fundo liso quase preto, contraste de pelo menos 7:1 no texto e, nos destaques, cores tiradas da paleta dele. Os jogos Andar com hjkl, Salto relativo, Mira na linha, Troca de palavra, Dentro dos pares e Cobrinha são inspirados no [vim-be-good](https://github.com/ThePrimeagen/vim-be-good), de ThePrimeagen.

Licença MIT.
