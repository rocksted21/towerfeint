# Notas de `scripts/rendering/render_field.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
render_field.gd — camada do TABULEIRO (quebra de match_renderer.gd,
2026-09-09). Tudo que se pinta no chão antes de qualquer peça: o tapete de
alcance da torre, a dica de lane da construção, a mira da ação escolhida, o
quadrado sob o mouse, a prévia da torre presa ao cursor, as rotas ativas, o
portão do rodapé e o clarão do evento.

Como todo módulo de desenho: `game.draw_*` porque só o CanvasItem da
partida pode emitir comando de desenho; `core.` pro que ficou na fachada.
```

<a id="event-flash-top-y"></a>
## `EVENT_FLASH_TOP_Y`

```
Feixe de luz caindo na célula da relíquia quando ela acende. Só o "olha aqui"
do primeiro instante — some em EVENT_FLASH_FADE_SECONDS, bem antes do
congelamento acabar (segurar atenção é papel do marcador pulsando e do
rótulo). Tempo REAL (Time.get_ticks_msec), porque desenho roda todo frame
mesmo com Engine.time_scale = 0.
```

<a id="draw-event-flash"></a>
## `_draw_event_flash`

```
2026-09-07 (3ª passada): o feixe deixou de ser um flash de 0,35s preso ao
congelamento e virou O SINAL da célula do evento — ele fica aceso a chegada
inteira, pulsando. Foi a resposta ao "não quero texto, sinalize de outra
forma que ali é a relíquia": o quadro preto escrito RELÍQUIA! saiu, e o que
diz ONDE é o mapa em preto-e-branco menos aquela célula (holofote do
EventStage) mais esta luz caindo do céu em cima dela.
```

<a id="range-overlay-color"></a>
## `RANGE_OVERLAY_COLOR`

```
Cor do tapete de ALCANCE da torre (ver _paint_range_cells). Laranja de
propósito: azul (68ddff) já significa "aqui cabe a torre" e vermelho (ff6579)
"aqui não cabe" na prévia de posicionamento — o alcance é outra informação e
não pode se confundir com nenhuma das duas.
```

<a id="draw-tower-range-overlay"></a>
## `_draw_tower_range_overlay`

```
Alcance da torre pintado nas células do chão. Aparece em três momentos, nesta
ordem de prioridade:
  1. escolhendo onde plantar uma torre nova — mostra o alcance que ela TERIA
     naquela âncora, pra decidir a célula ANTES de gastar o ouro;
  2. torre clicada (menu aberto) — o caminho que funciona no celular, sem hover;
  3. mouse parado em cima de uma torre.
```

<a id="draw-tower-placement-lane-hint"></a>
## `_draw_tower_placement_lane_hint` (APAGADA 2026-10-01)

A dica de lane da colocação saiu daqui: hoje é a tropinha correndo + setinha
em `scripts/rendering/march_band_troop_hint.gd`, numa camada própria por cima
do chão (o `_draw` do jogo fica embaixo da arte).

<a id="lane-center-row"></a>
## `_lane_center_row`

```
Fileira onde um MARCADOR de lane (seta de dica, linha de rota, prévia) deve
ser desenhado. Numa lane de 1 fileira é a própria; numa lane larga é o meio
das fileiras dela — quem sabe de quantas fileiras é cada lane é
game._lane_row_span (fonte única).
```

<a id="draw-targeting-overlay"></a>
## `_draw_targeting_overlay`

```
"Modo de mira" (targeting_layer.gd, z 9): quando uma ação de alvo único está
armada (CAPTURAR/PROFANAR/INTERROMPER/FEINT/evoluir), escurece o tabuleiro e
acende um retículo pulsante em cada célula-alvo VÁLIDA. Sem alvo válido não
desenha nada. Serve desktop E celular: no toque os retículos são a ÚNICA
pista de onde tocar.

PULSO EM RELÓGIO DE PAREDE (2026-09-09): o modo de mira roda com o mundo
PARADO (preparação do Turno Zero, aula do MENTIR da guia) — ali
`animation_clock` congela e os retículos ficavam ESTÁTICOS (relato do
usuário: "eles estão estáticos"). Agora o `wave` sai de
`Time.get_ticks_msec()`, e cada célula respira FORA DE FASE (offset por
`cell.x + cell.y`): "vivo", sutil, não um pisca-pisca único. O
targeting_layer já era redesenhado todo quadro (via `_redraw_world` ->
`match_effects._redraw_world`), inclusive nas branches congeladas do
match_loop — só faltava a fonte de tempo não congelar junto.
```

<a id="visible-world-rect"></a>
## `visible_world_rect`

```
O pedaço do MUNDO que cabe na tela, em coordenadas do tabuleiro. Usado por
quem precisa prender um rótulo dentro do quadro (identidade da torre, selo da
Forja): prender no retângulo LÓGICO do tabuleiro erra dos dois lados, porque o
chão da cena vai além das 8 fileiras, e a leitura tem que continuar certa no
zoom-out da faixa de virada.
```

<a id="touch-aiming"></a>
## `touch_aiming`

```
NO CELULAR ele existe SÓ enquanto a mira de duas etapas está no ar (ver
scripts/ui/touch_place_aim.gd): ali há uma célula escolhida e parada pra
realçar, que é exatamente o que faltava no toque. Fora disso continua
desligado no toque — sem hover, não há o que acender.
```

<a id="build-only"></a>
## `build_only`

```
NA PREPARAÇÃO (Turno Zero) o realce só existe na ZONA DE CONSTRUÇÃO: o
jogo pede "posicione a primeira torre" e a caixinha acendendo no meio do
campo respondia "pode aqui" pra um lugar onde não pode. Fora da preparação
nada muda.
```

<a id="bloco-12"></a>
## `bloco-12`

```
CHÃO VAZIO: NADA (2026-09-07). Até aqui a célula sob o cursor acendia num
quadrado claro com as 4 vizinhas em véu — o usuário matou: "remova o halo
branco do chão quando eu passo o mouse em cima dele". Ele não informava
nada que o jogo já não diga melhor: posicionando uma torre existe a prévia
do FOOTPRINT (o `return` logo acima), e sobre uma torre existe o realce do
corpo inteiro (_draw_tower_footprint_hover). O que sobrava era luz sobre
grama, e ela ainda acendia por baixo do botão de PULAR, fazendo o chão
brilhar quando o alvo do mouse era o botão.
Pra voltar: GRID_HOVER_FILL / GRID_HOVER_EDGE / GRID_NEIGHBOR_FILL seguem
definidas acima.

2026-09-08: o chão vazio VOLTOU a responder ao mouse, mas em AZUL e em
outro arquivo — a casa da zona de construção sob o cursor acende mais
forte no próprio grid, com as vizinhas um degrau atrás (ver
BuildZoneRelightLayer._hover_gain). Aqui continua não saindo nada: era
justamente a segunda luz branca por cima que não informava.
```

<a id="hover-is-build-only"></a>
## `_hover_is_build_only`

```
Realce do footprint inteiro da torre sob o mouse, como um bloco contíguo: as
células pintadas coladas (CELL cheia) e o contorno só na borda EXTERNA — as
divisórias internas somem, então 2x2 lê como um quadrado único.
_hover_is_build_only: a preparação do TURNO ZERO está no ar? É a única fase em
que o realce se restringe às fileiras de torre (game.tower_rows).
```

<a id="draw-footprint-neighbor-veil"></a>
## `_draw_footprint_neighbor_veil`

```
Véu de leve (GRID_NEIGHBOR_FILL) em toda célula ortogonalmente vizinha do
footprint que não pertença a ele. Cada vizinha entra uma vez só; as que caem
fora do tabuleiro ficam de fora. Usado pelo hover de torre construída e pela
prévia de posicionamento, pra os dois terem o mesmo halo simétrico.
```

<a id="touch-aiming-2"></a>
## `touch_aiming`

```
A prévia é local: ajuda a posicionar a próxima ordem, mas nada é criado até
o clique e a virada seguinte.
Com a mira por toque no ar a célula é a ESCOLHIDA, parada — o ponteiro
passeando por cima de um botão da HUD não apaga a prévia (ver o mesmo
desvio em tower_ghost._update_tower_ghost).
```

<a id="bloco-16"></a>
## `bloco-16`

```
O fantasma (game.tower_system._update_tower_ghost) já mostra o sprite;
aqui só pinta o conjunto inteiro de células do footprint.

"feint_tower" entrou junto em 2026-09-08: o blefe de construção SEMPRE
usou o mesmo fantasma da torre real de propósito (pro rival não
diferenciar um do outro), mas só a torre real ganhava o realce de
footprint — e no celular ele é o retorno principal de "cabe / não
cabe" enquanto o dedo arrasta. Sem isto o blefe seria a única ação em
que a mira por toque miraria no escuro.
```

<a id="draw-queued-move-preview"></a>
## `_draw_queued_move_preview`

```
Confirmação de clique em QUALQUER ordem: clicar sela `queued_order` na hora,
mas _draw_active_routes só desenha a rota tracejada quando a ordem vira
blue_active NA VIRADA SEGUINTE. Nos ~4s entre o clique e a batida, sem isto o
único feedback era o texto "ORDEM PREPARADA" no rodapé. A linha aqui usa a
mesma `_manhattan_path` que vira a rota de verdade — é o caminho real.

Mesma exclusão de "tower"/"upgrade" de _draw_active_routes (já têm prévia
própria). "wave" não tem célula-alvo. Só pro time azul (jogador local); o
vermelho nunca tem `queued_order` visível daqui. Exceção: INTERROMPER, que
pula a fila e nasce direto em blue_active/red_active (pública na hora pros
dois).
```

<a id="waiting"></a>
## `waiting`

```
ORDEM AGENDADA (sem ouro ainda) ganha o MESMO tracejado, no OURO do
carimbo: o carimbo diz "daqui a N turnos", a linha diz "e o herói vai andar
até ali". É só nesse estado que "tower"/"upgrade" ganham linha — fora dele
já têm prévia própria e a ordem sai na virada seguinte.
```

<a id="previous"></a>
## `previous`

```
A LINHA NASCE ONDE O HERÓI ESTÁ DESENHADO, não na célula crua dele
(2026-09-08, queixa do usuário com print: "a linha tracejada de ação
agendada acha que ele está lá na posição anterior"). Estacionado ao lado
do dock, a casa lógica fica duas células longe do sprite — ver
HeroMotion.ground_pos, que fora do cantinho devolve o mesmo
`_cell_to_pos` de sempre. O CAMINHO continua saindo da célula lógica: é
ele que o herói vai andar de verdade.
```

<a id="draw-footer-gate"></a>
## `_draw_footer_gate`

```
Portão de um flanco (rodapé ou topo). A tropa de uma lane de flanco entra pela
borda do tabuleiro na altura dela, longe do núcleo — sem esse marco ela
parece nascer do nada no canto. É só desenho: quem decide o nascimento é
tower_system._tower_reinforcement_lane_pool. Mesma forma pros dois flancos, só
muda o y de quem chama.
```
