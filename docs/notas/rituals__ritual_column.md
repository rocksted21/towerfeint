# Notas de `scripts/rituals/ritual_column.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
ritual_column.gd — O DONO DA COLUNA (2026-09-07).

A faixa vertical em cima de uma torre em ritual é dividida por cinco coisas
que nunca conversaram entre si:

    placa do herói (nome + ouro + cargas)   ← cresce PRA CIMA a partir dele
    palavra do ritual ("Construindo")       ┐ o BLOCO, colado na torre
    barra de progresso                      ┘ (ver CastRing.place_block)
    o herói                                 ← 48px de sprite numa célula de 32
    a arte da torre                         ← cresce pra cima do pé

Cada uma ancorava no próprio ponto, com o offset acertado no olho. Na zona
SUL a conta fechava por sorte; na NORTE as três primeiras caíam umas em cima
das outras (ver o cabeçalho de ritual_column_tuning.gd pra a aritmética
inteira e os prints que abriram isto).

Este arquivo é a resposta de [[feedback_rotulos_viram_icone]]: em vez de mais
um offset, UMA função que MEDE antes de qualquer um desenhar. Ela responde
três perguntas, todas com a mesma régua:

  1. block_below()   — de que lado da torre o bloco palavra+barra mora;
  2. stand_cost()    — o quanto custa um herói parar numa célula (ele tapa o
                       bloco? ele sai do quadro?), usado por quem escolhe
                       onde o herói para (RitualSystem._find_free_adjacent_
                       cell e a família do INTERROMPER);
  3. field_rect() / plate_pull() — onde a câmera de repouso corta, pra placa
                       e rótulo nenhum nascer metade fora da tela.

Sem estado: tudo estático, tudo derivado de `game`. Preload e não
`class_name` pelo motivo de sempre neste projeto — arquivo novo só entra no
cache de classes globais depois de uma varredura do editor.
```

<a id="block-below"></a>
## `block_below`

```
O bloco palavra+barra fica do lado da torre VIRADO PRO CAMPO — pra dentro do
tabuleiro, nunca pra fora. Zona norte (fileiras de cima) manda o bloco pra
BAIXO; zona sul manda pra CIMA.

É o mesmo resultado que o par `ritual_block_always_below` + "trava da última
fileira" já dava (ver TowerBadgeTuning), só que dito pelo que ele SIGNIFICA:
do lado de fora não há tabuleiro nenhum — no norte a barra sairia por cima da
borda da câmera, no sul ela cairia embaixo do rodapé. Escrever a regra assim
é o que deixa o resto deste arquivo poder perguntar "o herói está do lado do
bloco?" sem ter que reproduzir duas exceções.
```

<a id="north-zone"></a>
## `north_zone`

```
A fileira pertence à zona de construção do TOPO? `game.tower_rows` já vem na
ordem [topo da zona norte, baixo, topo da zona sul, baixo] — [0,1,6,7] no
mapa de lanes largas, [1,2,5,6] no clássico (ver MapLayout._apply_map_layout
e TowerGeometry._tower_zone_base_row). Perguntar pra ela, e não pra metade de
ROWS, é o que faz a regra continuar valendo se as zonas mudarem de fileira.
```

<a id="stand-cost"></a>
## `stand_cost`

```
Custo EXTRA de um herói parar em `cell` pra trabalhar num footprint. Some
isto ao critério de quem chama (distância, centralização) — quanto maior,
pior a célula. Zero significa "nada contra".

Duas cobranças, e só duas:

• TAPAR O BLOCO. A placa do herói cresce pra cima; o bloco palavra+barra é
  desenhado no lado da torre virado pro campo. Quando esse lado é o de BAIXO
  (zona norte), o herói parado ali põe a cabeça e a placa exatamente onde o
  bloco está — foi o print 2 do usuário. Quando o bloco está em CIMA (zona
  sul), o herói fica ABAIXO dele e nada se encontra: por isso a cobrança é
  assimétrica, e não um "não fique do lado do bloco" genérico que quebraria
  o sul, que hoje está certo.

• SAIR DO QUADRO. Ver TUNING.off_frame_cost_per_pixel.
```

<a id="cancel-focus-y"></a>
## `cancel_focus_y`

```
ONDE A CÂMERA DO INTERROMPER MIRA, em Y (2026-09-07).

Era um número fixo — InterruptSceneTuning.cancel_zoom_lift, 22px acima da
célula do ritual — e ele descrevia uma cena que não existe mais. Naquela, o
assunto era a barra quebrando e UM herói logo acima dela. Desde que os dois
heróis passaram a se enfrentar lado a lado (ver RitualSystem._find_interrupt_
duel_cell), o assunto tem altura variável: na zona sul a dupla para DUAS
fileiras acima da barra, e com o 22 as duas plaquinhas nasciam cortadas na
borda de cima do zoom.

Então em vez de um deslocamento, uma MEDIDA: o meio entre o topo da placa
mais alta que participa da cena e o pé da barra condenada. O quadro passa a
caber a cena inteira em qualquer zona, sem número novo por caso.

Só entram os heróis que estão MESMO na cena (perto do ritual): um herói do
outro lado do mapa puxaria a câmera pra longe do golpe.
```

<a id="field-rect"></a>
## `field_rect`

```
Retângulo do mundo que a câmera de REPOUSO enquadra (ver
MatchBootstrap: camera_base_position/camera_base_zoom).

De repouso de propósito, e não a câmera de agora: durante a cena do
INTERROMPER ela dá zoom e passeia (ver MatchUI._update_event_dim_and_zoom).
Amarrar a placa de um herói numa câmera que se move faria ela DESLIZAR na
cabeça dele no meio da cena — o quadro de repouso é o único que não mente.
```

<a id="off-frame"></a>
## `off_frame`

```
Quantos pixels da PLACA do herói ficariam acima da borda de cima do quadro se
ele parasse em `cell`. 0 quando ela cabe inteira.

SÓ A BORDA DE CIMA, de propósito — e isso custou uma renderização pra
aprender (2026-09-07). A primeira versão cobrava as duas bordas, e o rodapé
mandou o herói do INTERROMPER da zona sul sair da fileira 7 pra fileira 6:
lá o peito dele fica na altura da barra condenada, e a cena inteira passou a
ser desenhada EM CIMA dele — o mesmo defeito do norte, agora do outro lado.
O sul já estava certo e o usuário já tinha aprovado ele.

A assimetria não é gambiarra, é o que as duas bordas significam:
 • em CIMA corta a PLACA — ouro e cargas, a informação em cima da qual o
   adversário decide. Cortou, perdeu-se jogo;
 • em BAIXO corta os PÉS do sprite, e o jogo já faz isso de propósito na
   fileira 7 desde sempre (ver HeroPlateMetrics.HOME_DROP, o cantinho dos
   heróis). Cobrar por isso seria proibir uma fileira que o jogo inteiro usa.
```

<a id="hero-span"></a>
## `hero_span`

```
(topo, base) em Y que o herói ocupa parado em `cell` — mas só do que PRECISA
caber na tela: do topo da plaquinha de ouro/cargas até os pés do sprite.

O NOME acima da plaquinha fica de fora de propósito. Ele é enfeite, ele se
recolhe sozinho enquanto o herói age (ver hero_nameplate_fold.gd) e, contado
como obrigatório, condenaria as DUAS fileiras da zona norte — que é
exatamente onde o herói precisa poder parar pra não tapar a torre que está
erguendo. O AR da placa entra somado pelo mesmo motivo: ela devolve esse ar
sozinha quando o quadro aperta (ver plate_pull) — a placa aperta, ela não
sai da tela.

Mesma matemática de MatchRenderer._draw_hero e HeroNameplateLayer._head_top,
perguntada à MESMA régua (ver hero_plate_metrics.gd) e nunca copiada: chutar
aqui é o herói parar numa fileira cuja placa não cabe na tela.
```

<a id="plate-shove"></a>
## `plate_shove`

```
─────────── DUAS PLACAS NÃO SE COBREM (2026-09-07) ───────────
Quanto a placa deste herói escorrega na HORIZONTAL pra sair de cima da placa
do outro. Devolve 0 quando elas não se encostam.

Vem junto do duelo do INTERROMPER (ver RitualSystem._find_interrupt_duel_
cell): com os dois heróis lado a lado a UMA célula (32px) e cada plaquinha
com uns 78px, elas se cobriam mais da metade — trocar "herói escondido atrás
da placa" por "placa escondida atrás da placa" não seria conserto nenhum.

Os dois lados calculam ISTO, com os mesmos números e o sinal trocado, a
partir das posições CRUAS dos heróis (nunca das já empurradas): cada um anda
metade do estorvo pro seu lado e o resultado é simétrico e estável, sem um
perseguir o outro de quadro em quadro. É a mesma ideia do empilhamento de
avisos em world_alert_overlay._draw_alerts — medir todo mundo antes de
desenhar qualquer um. [[feedback_rotulos_viram_icone]]
```

<a id="plate-pull"></a>
## `plate_pull`

```
Quanto a placa precisa DESCER pra não nascer cortada na borda de cima da
tela, limitado ao AR que ela carrega de enfeite (ver TUNING.
plate_frame_guard). Devolve 0 quando ela já cabe.

Descer o mínimo e nunca mais que o ar: a placa colada na cabeça é feia, a
placa POR CIMA da cabeça esconde o herói — e esconder o herói é o que esta
passada inteira existe pra desfazer.
```

<a id="stand-cost-lane"></a>
## `stand_cost` — lane e torre vizinha (2026-09-17)

```
Terceira e quarta cobranças, depois de "sai do quadro" e "tapa o bloco":

  3. fora de tower_rows é LANE (TUNING.lane_cell_cost) — o herói castando
     na lane tapa a briga, o motivo do pedido;
  4. célula com torre (âncora em game.towers OU corpo em
     tower_footprint_owner) custa TUNING.tower_cell_cost — é a reserva
     quando o platô ao lado está tomado.

A regra mora AQUI e não nas buscas de ritual_targeting.gd pelo mesmo motivo
do resto do arquivo: uma régua só, e as três buscas (adjacente, flanco,
duelo) só somam. Elas deixaram de EXCLUIR célula de torre — passou a ser
preço, não proibição.
```
