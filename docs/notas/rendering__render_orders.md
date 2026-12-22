# Notas de `scripts/rendering/render_orders.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
render_orders.gd — camada das ORDENS no mundo (quebra de match_renderer.gd,
2026-09-09). O que conta pro jogador o que está sendo feito e o que foi
agendado: a marca da ordem premeditada, o tracejado do footprint do ritual,
a barra/palavra da ação em curso e as etiquetas soltas no mundo.
```

<a id="premeditated-visual-center"></a>
## `premeditated-visual-center`

```
2026-09-17 (print do usuário: contorno tracejado "mal posicionado" nas
torres ALCANCE/ESPECIAL). O footprint LÓGICO (`_tower_footprint_cells`) está
certo, mas a ARTE dessas torres tem um offset manual por herói dentro da
própria cena — `torre1.position` e/ou `NivelN.position` (ex.:
Torre_Infernal_Especial tem Nivel1 em Vector2(-30, -3); Torre_Infernal_
Alcance tem torre1 em (15, 16) + Nivel1 em (8, 0)) — pra acomodar braços,
projéteis etc. que não ficam centrados no footprint. Esse offset nunca bate
com o centro lógico, e antes desta data a função que devia recentralizar a
caixa nele (`_premeditated_visual_center`) estava só CHAMADA, nunca
IMPLEMENTADA — a caixa sempre caía no centro lógico puro.

A implementação lê o nó de verdade: o FANTASMA (`game.tower_ghost_node`,
pra ordem "tower"/"feint" — construção nova, ainda não plantada) ou a torre
já em pé (`game.tower_nodes[target]`, pra upgrade/captura/profanação/venda).
Desce até `torre1/Nivel<nível carregado>` e soma as três posições
(nó raiz + torre1 + NivelN) — a mesma cadeia que TowerLevelArt.ensure_level
usa pra carregar o nível certo. Sem essa cadeia (torre sem esse padrão de
nós, ex. neutra) devolve null e o desenho cai de volta no centro lógico.
```

<a id="queued-order-waiting"></a>
## `_queued_order_waiting`

```
Placa "AGENDADA: N Turnos" (ou "PRONTA: PRÓXIMO TURNO") + um contorno
tracejado ao redor da(s) célula(s)-alvo — em cima de uma ordem SELADA sem
ouro pra pagar na hora (ver o guard `blue_can_afford_queued` em
_start_beat). Só pra ordens com célula-alvo de torre
(tower/feint/upgrade/capture/profane e blefes); "wave"/"move" não têm torre
pra pendurar a placa. NÃO some quando o saldo completa: troca pro texto
"PRONTA" e mantém o ouro travado em X/X até a virada seguinte consumir
queued_order — aí order_sealed cai e a placa some.
_queued_order_waiting é a fonte única de "está esperando ouro?": o carimbo em
cima da torre e o tracejado no chão (_draw_queued_move_preview) precisam
concordar sempre. Ouro do TIME LOCAL: online, quem olha pode ser o cliente
(vermelho).
```

<a id="chip-anchor"></a>
## `chip_anchor`

```
ESPELHO NORTE/SUL (2026-09-06, print do usuário: nas torres da zona SUL o
carimbo caía EM CIMA do tile da torre). O carimbo do NORTE fica acima do
footprint (schedule_offset é pra cima) e ali é campo aberto; espelhado pro
SUL ele desce a mesma distância pro outro lado do bloco, longe do tile —
mesma lógica de TowerBaseBadges._row_y pra fileira de identidade.
```

<a id="bloco-4"></a>
## `bloco-4`

```
Explicação extra, só na PRIMEIRA vez que o time local vê a placa "AGENDADA":
sem ouro pra pagar, muita gente lê como "cliquei errado" e desiste. Some
depois desta única vez (game.has_shown_schedule_hint). Não roda no tutorial.
Fica sempre ACIMA do carimbo, esteja ele no norte ou espelhado pro sul.
```

<a id="schedule-chip-anchor"></a>
## `_schedule_chip_anchor`

```
Onde o carimbo da ampulheta se centra, em MUNDO. `center` é o meio do
footprint; `foot_cell` é a célula mais ao sul dele (decide o lado). Norte:
acima do bloco (schedule_offset já aponta pra cima) — campo aberto. Sul:
espelhado, a mesma distância pro outro lado, longe do tile da torre. Mesma
regra de TowerBaseBadges._row_y. `scheduled_order_cancel.gd` refaz esta conta
pra pendurar o X de CANCELAR embaixo do carimbo — se mudar aqui, mudar lá.
```

<a id="draw-ritual-footprint-dashes"></a>
## `_draw_ritual_footprint_dashes`

```
MARCHA TRACEJADA em volta da torre em ritual (2026-09-06, pedido do usuário:
"sai esse castring feio" — trocar o anel/partícula do CastRing pelo mesmo
tracejado EM MOVIMENTO que a rota do herói e o carimbo de agendada já usam,
girando em torno da torre com que ele interage). O contorno da ordem AGENDADA
(dourado, _draw_premeditated_order_marker) some quando a virada consome a
ordem; este entra no lugar, na cor do time, e roda até o ritual acabar.
Desenhado na tower_badge_layer (mesma camada/altura do carimbo de agendada).
```

<a id="draw-project"></a>
## `_draw_project`

```
Desenho procedural do ritual PAUSADO (esperando "VOLTAR AO RITUAL") — hoje o
único caso que passa por aqui, daí o default `live = false`. O ritual vivo é
desenhado por _draw_ritual_action_word (tower_badge_layer); o anel+barra dele
é o CastRing (cena, ritual_system._sync_cast_rings).
```

<a id="bloco-8"></a>
## `bloco-8`

```
Igual a _draw_hero_taunts, mas ancorada numa posição FIXA do mundo (taunt.pos,
já calculada quando nasceu) em vez de perseguir um herói. Duplicada de
propósito: a âncora é de natureza diferente e a versão do herói já é
lida/testada. A provocação da CAVERNA (game.world_taunts) NÃO desenha aqui —
este nó fica em z -1; quem desenha é game.world_alert_overlay.gd (z 10).
```

<a id="draw-action-word"></a>
## `_draw_action_word`

```
Texto com CONTORNO, sem caixa — o padrão de rótulo de ação em cima do
tabuleiro. `alpha` existe pro rótulo do cancelamento (cancel_scene.gd) poder
sumir usando ESTA função, então "CANCELADO" e "CAPTURANDO TORRE" são o mesmo
rótulo por construção. O contorno de 8 direções é o que segura a leitura: sem
caixa, o texto passa por cima de arte clara e escura na mesma frase.
```

<a id="draw-ritual-action-words"></a>
## `_draw_ritual_action_words`

```
A palavra do ritual em andamento ("Construindo", "Capturando", "Evoluindo"…)
piscando sobre o alvo, para os DOIS lados. Palavra em CIMA, barra logo ABAIXO
— um bloco só. A ordem interna é a MESMA dos dois lados da torre
(CastRing.place_block): a animação de INTERROMPER quebra a barra e precisa
encontrar o mesmo desenho no norte e no sul. A posição da barra é LIDA do nó
vivo (CastRing.tscn é editável), nunca chutada. Desenhada pela
world_alert_overlay (z 10) pra ficar acima da BANDEIRA da torre (z 7).
```

<a id="block-below"></a>
## `block_below`

```
PILHA DE SELOS: ÍCONE DE ARQUÉTIPO (2026-09-07) + SELO DE ESTADO
(2026-09-08, martelo = construindo / seta = evoluindo). A posição é
ESPELHADA entre os dois lados e NÃO mudou desde 2026-09-07 (o print do
usuário era a torre ao SUL):
 • herói ao NORTE (bloco abaixo da torre): a pilha cresce pra CIMA, "pra
   DENTRO", ACIMA de onde ficava a palavra — longe da borda do tabuleiro;
 • herói ao SUL (bloco acima da torre): a pilha cresce pra BAIXO, abaixo
   da barra de progresso.
`dir` é esse espelho; o resto do empilhamento é idêntico dos dois lados.
Agora também aparece na EVOLUÇÃO (slot vindo da torre no chão, ver
RitualTypeGlyph.slot_of). Mesma âncora horizontal da palavra (anchor.x).
```

<a id="levels"></a>
## `levels`

```
O par "1 -> 2" (ver ritual_level_pair.gd) só existe na EVOLUÇÃO, e quando
ele existe o ícone de arquétipo sai da pilha. Dois motivos, e o segundo é
o que decide:
 • REDUNDÂNCIA: numa evolução a torre JÁ ESTÁ no tabuleiro, e a silhueta
   dela diz o arquétipo. Numa CONSTRUÇÃO não há nada ali ainda — lá o
   ícone é a única pista, e continua.
 • ESPAÇO: a pilha cresce da barra em direção à torre, e entre as duas
   cabe pouco mais de uma célula. Com ícone + par de números o "1" caía
   fora da tela na torre ao SUL — o mesmo aperto que já tinha derrubado a
   fileira do pé em 2026-09-05.
```

<a id="bloco-13"></a>
## `bloco-13`

```
EVOLUÇÃO: em vez da seta sozinha, o par "1 -> 2" (ver
ritual_level_pair.gd) — nível atual embaixo, seta pulsando no meio, nível
novo em cima. O bloco NÃO espelha junto com a pilha, de propósito; o
porquê está lá.
```

<a id="cast-bar-top"></a>
## `_cast_bar_top`

```
Topo da barra do CastRing deste time, em coordenadas locais do anel. Lê o
ColorRect "BarBg" da cena viva — inclusive DEPOIS de CastRing.place_block ter
espelhado o bloco pro lado de baixo da torre, que é o que faz a palavra trocar
de lado junto sem nenhum estado a mais.
```
