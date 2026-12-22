# Notas de `scripts/ui/turn_zero/turn_zero_screen.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
turn_zero_screen.gd — a TELA do turno zero, 2026-09-03.

Nasce em CÓDIGO pelo mesmo motivo do ComebackLaneModal: scenes/ui/
MatchHUD.tscn é cena do usuário (regra do projeto — o usuário faz a cena,
o Claude faz o código), então nada novo é enfiado lá dentro. Este arquivo
só MONTA e ATUALIZA; quem decide fase, tempo e sorteio é o TurnZeroSystem.

─────────────────────── 2ª VERSÃO (o que mudou) ───────────────────────
A 1ª versão tinha DUAS telas: o splash de herói e, depois, uma tela de
caça-níquel com dois rolos. O usuário rodou e cortou a segunda inteira —
"a tela com o sorteio do evento pode ser descartada, vamos continuar na
tela de herói vs herói: o VS vai sumir em alpha e no lugar dele entra o
baú fazendo o sorteio, daí a gente aproveita mais essa tela".

Ele está certo por dois motivos: a tela do VS é a mais bonita da abertura e
ficava pouco tempo no ar, e o sorteio numa tela de UI própria não tinha
nada a ver com o resto. Agora é UMA tela só, e o VS/baú dividem o mesmo
ponto central — o herói continua na tela o tempo todo.

O ROLO DA TORRE NEUTRA saiu junto (pedido do usuário: "remova a torre
neutra desse sorteio por enquanto já que só tem uma"). O pool continua com
ela em turn_zero_pool.tres, esperando a segunda torre existir.

Outras correções da mesma passada, todas por reclamação direta:
  - a fonte do VS/nome era a do tema ("estão horríveis") -> agora é a fonte
    da MARCA do jogo, Press Start 2P (ver GameLogo.pixel_font), a mesma do
    logo no título;
  - faltava a CARTELA colorida atrás de cada herói, que existia no mockup
    aprovado -> Polygon2D inclinado, na cor do próprio herói;
  - faltava sombra no texto -> font_shadow_color + offset, além do contorno;
  - o fundo corria rápido demais -> ver TurnZeroBackdrop.SPEED;
  - tocar na tela pulava tudo e caía direto na preparação -> o pulo por
    toque foi REMOVIDO (era invenção minha, ninguém pediu).

───────────────────────────── AS FASES ─────────────────────────────
  splash → os dois heróis nas cartelas, epíteto em cima e nome grande
           embaixo, com o "VS" no meio.
  draw   → o "VS" some em alpha, o baú entra no lugar dele sacudindo e os
           nomes dos eventos passam por cima cada vez mais devagar. O baú
           vai ENCHENDO de ouro conforme desacelera (ver TurnZeroChest).
  result → baú cheio e parado, nome do evento e — embaixo — A REGRA EM ~5
           PALAVRAS. Essa linha é a única explicação que o evento sorteado
           recebe na partida inteira; não há tooltip nem tela de ajuda.
  prep   → a tela some quase inteira: sobra a faixa de baixo com o timer
           curto, e o tabuleiro fica clicável pra a primeira torre ser
           posicionada JÁ SABENDO o clima da run.
```

<a id="prep-strip-y"></a>
## `PREP_STRIP_Y`

```
ONDE a faixa de preparação mora. 2026-09-05: saiu do RODAPÉ pro MEIO da
tela. No rodapé ela cobria justamente a ZONA DE CONSTRUÇÃO SUL — a metade do
tabuleiro onde a primeira torre vai, escondida atrás da única tela que manda
posicionar a primeira torre. O meio é o lugar livre: é a LANE DE COMBATE,
que nesta fase ninguém usa (e que ainda por cima está na sombra — ver
TurnZeroLaneDim).
```

<a id="prep-dock-width"></a>
## `PREP_DOCK_WIDTH`

```
E ela para ANTES dos docks laterais da HUD (2026-09-05, 2ª passada: a 1ª
versão atravessava a tela inteira e passava por cima de PORRADA/ELITE à
esquerda e de PROFANAR/INTERROMPER à direita). Os dois docks ocupam ~118px
de cada lado do viewport de 960 — a faixa vive na janela do tabuleiro entre
eles, o que também a deixa CENTRADA no campo, não na tela.
```

<a id="rule-font-size"></a>
## `RULE_FONT_SIZE`

```
A REGRA do evento sorteado (2026-09-03, pedido do usuário: "aumente mais a
fonte e faça ela piscar pra chamar atenção"). Pisca em ALPHA e não em
visible: ligar/desligar o nó faria a linha sumir de vez a cada meio segundo,
que a esta altura da tela lê como bug — o vaivém de opacidade chama atenção
sem nunca tirar o texto do ar pra quem está no meio da leitura.
```

<a id="pixel-label"></a>
## `_pixel_label`

```
───────────────────────────── TIPOGRAFIA ─────────────────────────────
Toda letra grande da abertura usa a fonte da MARCA (Press Start 2P, a mesma
do logo no título) — pedido do usuário depois de ver a 1ª versão com a
fonte do tema. Ela é fina de traço, então leva contorno grosso E sombra
deslocada: o fundo é um campo de rajadas em movimento, e sem os dois o
texto some dentro dele.
```

<a id="build-splash"></a>
## `_build_splash`

```
───────────────────────────── SPLASH ─────────────────────────────
O time AZUL fica sempre à ESQUERDA e o VERMELHO à direita, dos dois lados
da rede — igual às bases no tabuleiro. Espelhar por quem está olhando
(como o dock faz) deixaria a apresentação em desacordo com o campo que
aparece logo em seguida.
```

<a id="blue"></a>
## `blue`

```
UM GRUPO POR HERÓI (2026-09-03): cada lado ENTRA na tela na sua vez, com
o nome dele sendo falado (ver TurnZeroSystem._drive_hero_intros). Pra
deslizar e piscar o herói inteiro — cartela, retrato, epíteto e nome —
basta mexer no grupo, então os quatro nós passaram a morar dentro de um.
Os filhos guardam as MESMAS coordenadas de tela de antes: o grupo nasce
em 0,0 e é só o deslocamento da entrada que anda.
```

<a id="add-plate"></a>
## `_add_plate`

```
A cartela colorida atrás do herói (o "vermelho e verde" do mockup). É um
Polygon2D e não um Control pintado porque só ele dá as duas coisas de uma
vez: o corte inclinado (4 vértices) e o degradê escuro-em-cima/claro-embaixo
(vertex_colors), sem shader nem textura.

A cor sai do próprio herói (HeroUltimates.color_for) — é a mesma que já
pinta o card dele na tela de escolha, então a abertura não inventa paleta.
```

<a id="add-portrait"></a>
## `_add_portrait`

```
Retrato ANIMADO (2026-09-04, era um frame parado) — idle-de-frente em
loop, sem interação (esta tela não é clicável, ver
HeroSelectCard.build_preview e o pedido do usuário: "na tela de herói VS
herói, deixe eles em idle_down").
```

<a id="hero-slide-in"></a>
## `HERO_SLIDE_IN`

```
─────────────────────── ENTRADA DOS HERÓIS ───────────────────────
De onde cada herói vem, em pixels. Ele entra pelo PRÓPRIO lado da tela (o
azul empurrado pra fora à esquerda, o vermelho à direita) — entrar pelo lado
errado faria os dois se cruzarem no meio, bem em cima do VS.
```

<a id="hero-fade-in"></a>
## `HERO_FADE_IN`

```
Fração da entrada gasta ACENDENDO (alpha) e a gasta apagando o ESTALO
branco. O estalo dura um pouco mais que o acender, então o herói chega
claro demais e "assenta" na cor certa — é o que faz a entrada bater junto
com a voz falando o nome dele.
```

<a id="rebuild-icon"></a>
## `rebuild_icon`

```
Troca o ícone do prêmio quando o evento sorteado muda debaixo dos pés.

Só o CLIENTE online chama isto (de TurnZeroSystem.apply_net): a tela é
montada em setup(), quando ele ainda tem apenas o sorteio LOCAL de segurança
— o do HOST só chega no primeiro retrato. Sem isto o cliente revelava um
prêmio e recebia outro no tabuleiro, que é a pior forma desta tela falhar:
ela existe justamente pra ensinar o que procurar.
```

<a id="reveal-icon-scale"></a>
## `REVEAL_ICON_SCALE`

```
─────────────────── A REVELAÇÃO DO PRÊMIO ───────────────────
A escala em que o ícone do evento aparece na tela. As cenas de evento são
desenhadas no tamanho de UMA CÉLULA do tabuleiro (32px).

Nasceu ocupando a caixa central inteira (CENTER_BOX.x / 32 ≈ 5,9×) e o
usuário cortou pela metade depois de ver rodando: no tamanho cheio o ícone
dominava a tela e brigava com o nome do evento logo acima. Metade ainda é
grande o bastante pra ensinar com que cara procurar aquilo no mapa, que é a
função dele aqui.
```

<a id="bloco-14"></a>
## `bloco-14`

```
SEM esmaecer (2026-09-04, pedido do usuário: "o evento está com alpha,
transparente, deixe normal" — o crescimento com estouro já vende o
"saiu do baú" sozinho; o fade-in por cima só deixava o ícone
meio-transparente bem na hora em que ele devia estar óbvio na tela).
```

<a id="vs-slam-scale"></a>
## `VS_SLAM_SCALE`

```
─────────────────────── O SOCO DO "VS" ───────────────────────
De que tamanho ele cai. Ele entra GRANDE e encolhe até o tamanho normal —
chegar assim lê como impacto (a coisa vindo na direção de quem olha),
enquanto crescer do pequeno lê como menu abrindo.
```

<a id="apply-vs-intro"></a>
## `_apply_vs_intro`

```
`intro` 0..1 é a chegada (0 = ainda não apareceu, 1 = assentado);
`fade` é o sumiço em alpha que o SORTEIO faz depois, quando o baú toma o
lugar dele. Os dois se multiplicam: um manda no começo da tela, o outro no
fim, e nunca ao mesmo tempo.
```

<a id="icon"></a>
## `icon`

```
O PRÊMIO DE VERDADE, no mesmo ponto do baú. Ele nasce invisível e é
revelado quando o sorteio para: o baú apaga e o ícone do evento cresce no
lugar dele (2026-09-03, pedido do usuário — "a célula de força já deveria
aparecer na tela de splash e só então ser jogada pro mapa"). É a MESMA
cena que vai pro tabuleiro, montada por EventIcon.build, então o
que o jogador decora aqui é exatamente o que ele vai procurar lá.

Node2D dentro de Control funciona (os dois são CanvasItem); ele fica no
centro da caixa e é escalado no update, ver _apply_reveal.
```

<a id="event-rule"></a>
## `event_rule`

```
A REGRA, embaixo. Só aparece no resultado — antes disso ela entregaria o
sorteio. Nasceu com corpo 12 e passou a 18 em 2026-09-03 (pedido do
usuário): é a ÚNICA explicação que o evento recebe na partida inteira, e
no corpo de antes ela lia como legenda de rodapé — não como a regra.
```

<a id="build-prep"></a>
## `_build_prep`

```
──────────────────────── FAIXA DE PREPARAÇÃO ────────────────────────
Em CanvasLayer PRÓPRIO (PrepStripLayer, camada 4) e não no layer 20 da
abertura — 2026-09-05, pedido do usuário: "coloque a faixa para z-index
atrás da UI". A HUD da partida está na camada 5 (MatchHUD.tscn), então 4
põe a faixa por cima do TABULEIRO e por baixo dos docks: onde ela encosta
num dock, quem ganha é o dock. É também por isso que ela não mora no
Blocker — na preparação o tabuleiro TEM que receber clique (é a batida em
que a primeira torre é posicionada).

Layout: bloco de texto à esquerda, PRONTO à direita, e a barra do timer
correndo no rodapé da faixa entre os dois.
```

<a id="update"></a>
## `update`

```
───────────────────────────── ATUALIZAÇÃO ─────────────────────────────
Chamada todo frame por TurnZeroSystem (host E cliente — no cliente a fase
chega pelo retrato, ver NetMatch.build_snapshot "tz").

O estado vem num Dicionário e não em 8 argumentos posicionais: a lista já
tinha crescido pra oito na 1ª versão e cada campo novo do sorteio piorava.
Chaves: phase, ratio, event_name, event_rule, chest, chest_column, settled,
vs_alpha, vs_intro, screen_alpha, intro_blue, intro_red, peer_ready, online.
```

<a id="screen-alpha"></a>
## `screen_alpha`

```
A tela SAI EM ALPHA (2026-09-03, pedido do usuário: "tá muito abrupta a
saída"). Quem manda na opacidade é o sistema (ver
TurnZeroSystem._screen_alpha); aqui só se obedece.

O `mouse_filter` NÃO acompanha o esmaecimento de propósito: no primeiro
frame da preparação o tabuleiro já recebe clique, mesmo com a apresentação
ainda visível por cima. Amarrar as duas coisas custaria ao jogador quase um
segundo de jogada em troca de nada — a saída é encenação, não uma cortina.
```
