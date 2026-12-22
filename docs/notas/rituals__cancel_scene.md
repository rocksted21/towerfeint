# Notas de `scripts/rituals/cancel_scene.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
cancel_scene.gd — A CENA DO CANCELAMENTO: a barra condenada tremendo, o
estalo, os cacos (ou os "K"s do blefe), o rótulo sendo riscado e virando
"CANCELADO", e as moedas do preço saindo do herói.

Saiu de dentro do match_renderer.gd em 2026-09-05 (era _draw_cancel_marks e
amigas) por dois motivos, um de forma e um de fundo:

FUNDO — DE QUE CANVAS ELA SAI. Lá ela era desenhada dentro do _draw() do
tabuleiro, que vive em z_index -1: a barra condenada, os cacos e o rótulo
ficavam ATRÁS da torre, do herói e da bandeira. Nos prints do usuário
(Zarak cancelando a captura da Velara na Forja) a barra dela simplesmente
desaparecia dentro da arte da Forja e o herói parava por cima do rótulo.
Agora quem chama é a world_alert_overlay (z 10), a mesma camada da palavra
do ritual vivo — a cena passa por cima de tudo, que é o mínimo pra uma
pausa dramática de 2 segundos que existe só pra ser olhada.

FORMA — o INTERROMPER é a ação-núcleo do jogo e estava espalhada em cinco
funções no meio de um arquivo de 3 mil linhas. Agora ela é um arquivo, ao
lado do interrupt_dash.gd (a investida que abre a mesma cena).

─────────────────────── A LINGUAGEM VISUAL ───────────────────────
A caixa preta com borda (_draw_world_tag) saiu. O jogo inteiro já tinha
abandonado esse estilo pros rótulos de ritual — "Capturando"/"Construindo"
são palavra com contorno, sem caixa (ver MatchRenderer._draw_ritual_action_
word) — e o cancelamento era o último lugar em que a caixa velha sobrevivia.
Ela agora usa A MESMA PALAVRA, no MESMO tamanho, no MESMO ponto da tela em
que ela estava viva um segundo atrás: logo abaixo da barra. É o rótulo que
o jogador estava lendo que é riscado na frente dele.

TUDO EM RELÓGIO DE PAREDE (Time.get_ticks_msec): a cena roda com o mundo
em Engine.time_scale = 0, onde `delta` é zero e game.animation_clock não
anda.

Estático de ponta a ponta: o estado vivo são as marcas em game.cancel_marks
(criadas por ritual_system._mark_cancelled_ritual, envelhecidas por
_update_cancel_marks e replicadas no retrato de rede), não campos daqui.
```

<a id="bar-top"></a>
## `BAR_TOP`

```
Base da barra de cast, em coordenadas locais da célula alvo. É o mesmo
retângulo do BarBg da CastRing.tscn (-18,-34 a 18,-28) — a barra condenada
nasce EXATAMENTE onde a viva estava, senão o olho vê a barra "pular" no
frame do cancelamento.
```

<a id="bar-top-2"></a>
## `bar_top`

```
O bloco palavra+barra do ritual vivo troca de lado da torre conforme onde o
herói está (ver CastRing.place_block / RitualSystem._ritual_block_below).
A cena do cancelamento TEM que nascer no mesmo lado, senão a barra "pula"
de lugar no frame do golpe — que é justo o frame em que o jogador está
olhando. `block_below` vem carimbado na marca no instante do cancelamento
(RitualSystem, junto de shards/coins): o CastRing vivo já foi liberado
quando esta cena desenha, então não dá pra perguntar pra ele depois.
```

<a id="entry-origin"></a>
## `_entry_origin`

```
ONDE A CENA É DESENHADA: o centro do footprint da torre, carimbado na marca
(ver ritual_system._mark_cancelled_ritual). É o mesmo ponto em que o CastRing
vivo e a palavra viva estavam — sem isso o bloco inteiro salta de lugar no
frame do golpe, que é justo o frame em que o jogador está olhando.
O `_cell_to_pos` de reserva cobre marcas antigas e as que venham pela rede de
um host anterior a 2026-09-05, que não têm o campo.
```

<a id="impact"></a>
## `impact`

```
Daqui pra baixo o tempo é contado do IMPACTO, não do clique.

A ORDEM DOS ATOS (2026-09-05, ver game.INTERRUPT_FREEZE_SECONDS): até
esta versão tudo aqui embaixo disparava em `impact >= 0` e a cena
inteira acontecia num frame só. Agora cada bloco tem seu próprio
atraso e eles se sucedem em vez de se empilhar — o único que continua
saindo no instante zero é o GOLPE (estouro + clarão), porque ele não é
consequência do impacto, ele É o impacto.
```

<a id="flash"></a>
## `flash`

```
Estalo: a barra inteira vira um risco branco um pouco maior que
ela mesma, pra marcar o frame exato do golpe. Não é mais um
`continue`: ele APAGA por cima dos primeiros cacos (ver
game.CANCEL_SHATTER_DELAY), em vez de dar lugar a eles num corte.
```

<a id="windup-progress"></a>
## `windup_progress`

```
Andamento (0..1) da preparação a partir do tempo desde o clique: fica em 0
durante a câmera lenta (game.CANCEL_WINDUP_DELAY) e chega a 1 no impacto
(game.CANCEL_WINDUP_SECONDS). A barra que treme e a POSE DO HERÓI leem os
dois a mesma coisa (ver MatchRenderer._hero_windup), pra golpe e tremor
andarem juntos.
```

<a id="stage-active"></a>
## `stage_active`

```
A cena está NO AR agora? Usada pra tirar da frente o que não é ela — hoje a
placa de nome + ouro/vida dos heróis (ver hero_nameplate_layer.gd). Cobre a
investida (o herói atravessando) e o cancelamento em si: os dois são o
mesmo gesto do ponto de vista de quem está olhando.
```

<a id="draw-windup"></a>
## `_draw_windup`

```
PREPARAÇÃO (ver game.CANCEL_WINDUP_SECONDS): a barra condenada continua na
tela, inteira, tremendo cada vez mais forte e piscando branco cada vez mais
rápido — depois ela quebra. Sem isso o cancelamento chegava sem aviso: o
jogador clicava e a barra já tinha explodido.

O ritual inimigo, no entanto, JÁ FOI cancelado no clique (ver
ritual_system._try_resolve_interrupt) — nada aqui é regra, é só o desenho de
um estado que não existe mais. Por isso a barra é redesenhada a partir do
que ficou guardado na marca (ratio/word/live), e não do projeto do inimigo.

A PALAVRA TREME JUNTO com a barra (o mesmo vetor de shake): as duas são o
mesmo objeto condenado, e tremer só uma delas denuncia que são dois desenhos.
```

<a id="shake-age"></a>
## `shake_age`

```
HIT STOP (ver CancelStrike.stalled_age): do contato até a quebra este
relógio PARA, e com ele param o tremor e a piscada — a barra fica
estagnada no meio do gesto com o projétil grudado nela. É o "quem apanhou
trava uns milissegundos" do pedido. O `age` cru continua indo pro
CancelStrike.draw_flight lá embaixo, que decide sozinho o que fazer no vão.
```

<a id="bloco-11"></a>
## `bloco-11`

```
O GOLPE ATRAVESSANDO O VÃO (ver cancel_strike.gd): sai do herói na metade
da preparação e pousa exatamente no frame em que esta barra quebra. Por
ÚLTIMO no windup — ele passa por cima da barra e da palavra, que é
justamente o que ele vai destruir.
```

<a id="draw-label"></a>
## `_draw_label`

```
O rótulo do ritual morto, em dois tempos, no MESMO lugar em que ele estava
vivo: primeiro a palavra original ("Capturando") ganha um risco vermelho
sendo passado por cima da esquerda pra direita; depois ela vira "CANCELADO",
entra com um tranco de tamanho e sobe sumindo.
```

<a id="strike-age"></a>
## `strike_age`

```
A PALAVRA FICA DE PÉ enquanto a barra quebra embaixo dela (2026-09-05,
ver game.CANCEL_STRIKE_DELAY). Antes o risco começava no mesmo frame do
estalo — três coisas no mesmo instante e nenhuma delas legível. Agora ele
só entra quando os cacos já estão caindo: primeiro morre a barra, depois
morre o nome dela.
```

<a id="text"></a>
## `text`

```
Cancelar um blefe REVELA o blefe: se o feint tivesse terminado sozinho, o
jogo revelaria uma batida depois (ver ritual_system._complete_project) —
esconder aqui seria negar ao jogador uma informação que ele ia receber de
qualquer jeito, e que ele acabou de pagar 30 de ouro pra descobrir.
```

<a id="draw-bluff-laugh"></a>
## `_draw_bluff_laugh`

```
No lugar dos cacos, "K"s dançando: era um BLEFE, não tinha nada sólido ali
pra quebrar. Cada K nasce de onde estava um caco da barra, sobe devagar e
ginga FORA DE COMPASSO dos outros (cada um tem sua "phase"), inclinando pra
um lado e pro outro como quem se contorce de rir — em vez de cair com peso.
Sai na cor de quem blefou: a provocação tem dono. Não é o jogo rindo do
jogador, é o adversário — e é ele que o jogador vai querer caçar.
```

<a id="bloco-16"></a>
## `bloco-16`

```
O PREÇO (6 moedas pipocando do herói que interrompeu) morava aqui e foi
REMOVIDO em 2026-09-05, a pedido do usuário, junto com a repaginada de ritmo
da cena (ver game.INTERRUPT_FREEZE_SECONDS). Duas razões, nesta ordem:

1. ELE ROUBAVA ESPAÇO. A queixa que abriu esta passada foi "um monte de
   coisa acontecendo no mesmo instante"; a solução foi espalhar os atos ao
   longo de 3,3s. As moedas eram o quinto ato, e o único que não contava
   nada sobre o que acabou de acontecer no tabuleiro.
2. A INFORMAÇÃO NUNCA DEPENDEU DELAS. O ouro sai de verdade lá em
   ritual_system._try_resolve_interrupt, no clique, e o contador do dock já
   cai na hora. As moedas eram o rastro de um número que o jogador já viu
   mudar.

Saíram junto: game.CANCEL_PRICE_DELAY/SECONDS, game.CANCEL_COIN_COUNT/
GRAVITY, o campo `coins`/`price` da marca (ritual_system._mark_cancelled_
ritual) e a deixa de som "CancelarMoedas". `payer`/`payer_cell` FICARAM —
são eles que dizem de onde sai o projétil da tribo (ver cancel_strike.gd).
```

<a id="bloco-17"></a>
## `bloco-17`

```
─────────────────────────── AJUDANTES ───────────────────────────
Cópias locais das de MatchRenderer: draw_string/draw_polygon desenham no
CanvasItem de QUEM CHAMA, e as de lá estão presas ao canvas do tabuleiro
(z -1) — chamá-las daqui desenharia de volta atrás da torre, que é
exatamente o bug que esta refatoração conserta. Mesma solução que
world_alert_overlay._draw_outlined_text_here já usava.
```

<a id="entry-word"></a>
## `_entry_word`

```
A palavra que estava viva na tela (ver ritual_system._project_action_word).
`label` é o texto da caixa velha ("CAPTURANDO TORRE") e sobrevive só como
reserva: marcas criadas antes desta versão — ou vindas de um host antigo
pela rede — não têm o campo novo.
```

<a id="word-anchor"></a>
## `_word_anchor`

```
Linha da palavra: logo ACIMA da barra, exatamente onde o ritual vivo escreve
a dele (ver MatchRenderer._draw_ritual_action_word — a ordem virou palavra
em cima / barra embaixo em 2026-09-05). draw_string usa o Y como BASELINE,
daí descontar só o descent.
```
