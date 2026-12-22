# Notas de `scripts/rituals/interrupt_scene_tuning.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
interrupt_scene_tuning.gd — os números NOVOS da cena de cancelamento (ver
scripts/rituals/cancel_scene.gd). Instância em
res://tuning/interrupt_scene_tuning.tres.

O que NÃO está aqui: os TEMPOS da cena (CANCEL_WINDUP_SECONDS,
BAR_SHATTER_SECONDS, CANCEL_SHATTER_DELAY, CANCEL_STRIKE_DELAY,
CANCEL_VOICE_DELAY, INTERRUPT_FREEZE_SECONDS...) continuam em
arcane_feint_match.gd, onde sempre estiveram e onde o MAPA DA CENA inteiro
está documentado (em cima de INTERRUPT_FREEZE_SECONDS). Aqui mora só o que
nasceu na repaginada de 2026-09-05.

─────────────────────── O QUE MUDOU E POR QUÊ ───────────────────────
Prints do usuário jogando de Zarak contra a Velara: "tá bem bagunçado a
ação de interromper — ela é o CORE do jogo, precisa de um capricho
especial". Três problemas concretos, todos de DESENHO:
 1. a barra condenada era desenhada no canvas do tabuleiro (z -1), ou seja,
    ATRÁS da torre — a barra da Velara sumia dentro da Forja;
 2. o rótulo ainda usava a CAIXA PRETA antiga (_draw_world_tag), que o resto
    do jogo já tinha abandonado em favor da palavra com contorno
    ("Capturando", ver MatchRenderer._draw_ritual_action_word);
 3. o herói parava em cima da barra, e a placa de nome + a caixa de
    ouro/vida do adversário ficavam por cima da cena.
```

<a id="cancel-zoom-lift"></a>
## `cancel_zoom_lift`

```
─────────────────────── A PALAVRA CONDENADA ───────────────────────
O rótulo do ritual que está morrendo. Sai no MESMO lugar, na MESMA fonte e
com a MESMA palavra que o jogador estava lendo enquanto o ritual vivia
(logo abaixo da barra) — é isso que faz a leitura de causa e efeito.
─────────── O ENQUADRAMENTO DO ZOOM DO CANCELAMENTO ───────────
Quanto o foco da câmera SOBE (em unidades de mundo) durante o zoom de um
INTERROMPER bem-sucedido. Ver MatchUI._update_event_dim_and_zoom.

O zoom mirava o centro da CÉLULA, e por muito tempo isso bastou: o assunto
da cena era a barra de ritual quebrando, que mora ali. Desde 2026-09-07 a
cena passou a ter assunto ACIMA da célula — o herói atordoado com as
estrelas, o comemorante, e principalmente o caça-níquel do ouro na plaquinha
(ver scripts/heroes/gold_reel.gd). O usuário, jogando: "quando corre o zoom,
os personagens, o zoom está um pouco torto, ele está um pouco pra baixo —
assim não dá pra ver direito o placar do caça-níquel".

22 ≈ a distância da célula até a linha de ouro da placa, então o quadro
passa a caber o herói E o número. Vale só no zoom de "cancel": o da relíquia
mira uma célula do chão, onde não há nada acima pra enquadrar.
DESDE 2026-09-07 ele não é mais o deslocamento do foco — virou a FOLGA
abaixo da barra condenada, pros cacos caindo dela caberem no quadro. Quem
decide a altura do foco agora é RitualColumn.cancel_focus_y, medindo o meio
entre a placa mais alta da cena e o pé da barra: com os dois heróis se
enfrentando lado a lado (ver RitualSystem._find_interrupt_duel_cell) o
assunto mudou de altura conforme a zona, e um número fixo cortava as
plaquinhas na borda de cima do zoom na zona sul.
```

<a id="cancel-zoom-reach"></a>
## `cancel_zoom_reach`

```
Até que distância do ritual um herói ainda "está na cena" e, portanto, conta
pro enquadramento (ver RitualColumn.cancel_focus_y). Em pixels de mundo — a
célula tem 32. Um herói do outro lado do mapa puxaria a câmera pra longe do
golpe.
```

<a id="plate-hide-enabled"></a>
## `plate_hide_enabled`

```
──────────────────── TIRAR AS COISAS DA FRENTE ────────────────────
Pedido do usuário: "no momento do interromper, podemos remover algumas
coisas da tela, como a caixa do inimigo com gold e vida, da mesma forma que
o nome sai quando está castando". A placa inteira do herói (nome + floreio +
ouro/vida) some enquanto a cena roda e volta sozinha depois.
```

<a id="plate-hide-seconds"></a>
## `plate_hide_seconds`

```
Em segundos de RELÓGIO DE PAREDE — a cena acontece com Engine.time_scale em
zero, onde `delta` é literalmente 0 e um fade por delta nunca sairia do
lugar (é a mesma razão de os clones da investida serem desenhados no frame
em vez de virarem Tween).
```

<a id="strike-launch-t"></a>
## `strike_launch_t`

```
Em que fração da PREPARAÇÃO o braço fecha e a coisa sai (o resto do tempo é
o voo). Baixo demais e ele golpeia o ar antes de a barra reagir; alto demais
e o projétil vira um risco de um frame.

ESTE É O CONTROLE DE VELOCIDADE DO PROJÉTIL, ainda que não pareça. A CHEGADA
é fixa (o contato, ver CancelStrike.contact_age, amarrado ao instante da
quebra); o que este número move é a PARTIDA. Lançar mais tarde = mesma
distância em menos tempo = projétil mais rápido.

0.4 -> 0.55 em 2026-09-05 (pedido do usuário: "a velocidade em que o
projétil viaja de encontro à barra, pode aumentar em 40%, está muito
devagar"). Com o windup de 1.35s isso encurta o voo de 0.51s pra 0.36s —
~40% mais rápido, sem tocar em nenhum outro tempo da cena.

0.55 -> 0.64 em 2026-09-07 ("dobre a velocidade do projétil, está muito
devagar, sem impacto"). A conta, com CANCEL_WINDUP_DELAY 0.35 e
CANCEL_WINDUP_SECONDS 1.35:

  lançamento = 0.35 + (1.35 - 0.35) * 0.64          = 0.99s
  contato    = 1.35 - strike_hitstop_seconds (0.18) = 1.17s
  VOO        = 1.17 - 0.99                          = 0.18s

contra os 0.36s de antes: metade do tempo pra mesma distância, ou seja o
dobro da velocidade, na letra do pedido. Os dois números andaram JUNTOS de
propósito — o hit stop dobrado (ver strike_hitstop_seconds) adianta o
contato e já encurta o voo sozinho; sem contar com ele o lançamento teria
que ir pra 0.71 e a preparação ficaria comprida demais.

O BRAÇO DO HERÓI VEM JUNTO, de propósito: pose_frame lê este mesmo valor, e
o quadro de contato tem que cair no frame em que a coisa sai da mão (ver o
cabeçalho de cancel_strike.gd). O efeito colateral é bom — a preparação fica
mais longa e a soltura mais seca, que é o que "mais rápido" quer dizer aqui.
```

<a id="strike-arc"></a>
## `strike_arc`

```
Altura da parábola. Fixa em pixels, não proporcional à distância: um
cancelamento colado não pode virar arco de catapulta.

E ele é SEMPRE colado, desde 2026-09-05: a investida (interrupt_dash.gd)
põe o herói no flanco da torre antes da cena começar, então o voo é de uma
célula (~34px), não de meio mapa. O trabalho do projétil aqui não é
distância — é a LIGAÇÃO DE CAUSA entre a mão dele e a barra. Com a câmera
dando zoom no alvo durante a pausa, uma célula ocupa boa parte da tela.
```

<a id="strike-burst-seconds"></a>
## `strike_burst_seconds`

```
ESTOURO na chegada: espinhos saindo da barra na cor da tribo.
0.24 -> 0.34 em 2026-09-05: o estouro agora tem que sustentar sozinho o vão
entre o golpe e a barra rachando (game.CANCEL_SHATTER_DELAY) — antes os
cacos entravam por cima dele e ninguém via o fim da estrela.
```

<a id="strike-recover-seconds"></a>
## `strike_recover_seconds`

```
RECUPERAÇÃO do golpe (2026-09-05). Depois do contato, o herói corre os
quadros que SOBRAM da folha de ataque (o 7º e o 8º no padrão da casa) em vez
de congelar na pose de contato — que é o que ele fazia, parado feito estátua
durante os ~1,3s de estilhaço. Preparação -> contato -> recuperação é o que
faz um golpe parecer um golpe; sem o terceiro tempo ele fica "desforme".
Em segundos de relógio de parede, como todo o resto da cena.
0.2 -> 0.3 em 2026-09-05, junto com o alongamento da cena: a recuperação
tem que caber no vão entre o contato e os cacos assentarem, que cresceu.
```

<a id="strike-hitstop-seconds"></a>
## `strike_hitstop_seconds`

```
─────────────────────── HIT STOP (2026-09-05) ───────────────────────
Pedido do usuário, com a referência certa: "o efeito de hit tipo Street
Fighter, que quando o boneco causa hit no outro, o que apanhou fica uns
milissegundos pausado/estagnado".

É isto: o projétil ENCOSTA na barra alguns milissegundos ANTES da quebra e
tudo trava — o projétil parado grudado nela, o tremor da barra congelado no
meio do gesto, a pose do herói presa no quadro de contato. Só então o estalo
sai e a barra estilhaça.

POR QUE ISSO FUNCIONA AQUI: a cena inteira já roda com Engine.time_scale =
0, ou seja, "parar o mundo" não é mais parar nada — o mundo já está parado.
O que dá o soco é parar o que AINDA estava se mexendo por conta própria (o
tremor, o voo, a animação do herói), e é exatamente o que este intervalo
faz: ver CancelStrike.stalled_age, que é o único ponto que precisa saber
disso — todo o resto (barra, piscada, pose, projétil) já lê o tempo por ela.

0.09 -> 0.18 em 2026-09-07, no mesmo pedido que dobrou a velocidade do
projétil: "já que mexeremos no tempo da animação, faça o HIT STOP ser maior".
Faz sentido junto — projétil mais rápido chega com mais violência, e é a
trava na chegada que TRANSFORMA velocidade em impacto. Um sem o outro só
deixa a coisa passar voando.

0.18s ≈ 11 quadros a 60fps, que é a faixa de hit stop de jogo de luta pra um
golpe pesado (leves ficam em 4–6). O teto anotado aqui antes era ~0.15 e ele
estava calibrado pra um voo de 0.36s; com o voo em 0.18s a proporção entre
chegar e travar continua parecida, então a leitura se sustenta. Acima de
~0.25 aí sim vira "o jogo travou". 0 desliga o efeito e devolve o
comportamento antigo (o projétil some no frame da quebra).
```

<a id="glyph-break-enabled"></a>
## `glyph_break_enabled`

```
SELOS QUEBRANDO (2026-09-16): evoluir, capturar e vender racham o próprio selo
no INTERROMPER em vez da barra antiga — ver
docs/notas/rituals__cancel_glyph_break.md. Desligado, os três voltam pra barra.

Números de estreia, nada testado ao vivo:
- glyph_break_seconds 1.1 + a rachadura em CANCEL_SHATTER_DELAY (0.13): tem que
  caber na vida da marca, CANCEL_LABEL_SECONDS (2.55) depois do golpe.
- glyph_break_fade_seconds 0.4: o fim da quebra é o sumiço; o número que
  despenca ("2" da evolução, troco da venda) some antes, em 60% da quebra.
- spread 38 / lift 60 / gravity 320: com o selo de ~13-20 px os cacos abrem uns
  40 px pros lados e caem ~80 px até sumir.
- glyph_shake_scale e glyph_flash_boost: mesmo papel do windup_shake_scale e do
  flash_boost do andaime (tuning/obra_andaime_tuning.tres).
```
