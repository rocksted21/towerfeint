# Notas de `scripts/troops/march_band.gd` + `march_band_troop_hint.gd`

<a id="centro-do-grid"></a>
## TROPA NO CENTRO DE CADA GRID (2026-09-17)

> "as tropas só andam em um grid... nós temos 2 grids na lane"

Com `south` 0.75 ± 0.14 e o vão de 0.50, o grid de dentro era clampado pra
0.75 e sobrava 0.75/0.89 — 10 px de diferença, parecia um grid só, e o grid
colado na zona (fileira 5) nunca era usado. A elite (1 grid pra cima) nunca
alcançava ninguém.

Agora o `.tres` centra a rota em cada metade (`north` 0.17 / `south` 0.83),
`sub_lane_offset` 0.17 e `midfield_gap_fraction` 0.33: as alturas viram
0.0/0.33 (centros das fileiras 2 e 3) e 0.67/1.0 (centros das fileiras 4 e 5).
O vão entre norte e sul continua de 1 fileira.

<a id="vao-central"></a>
## VÃO CENTRAL ENTRE AS ROTAS (2026-09-15)

As duas alturas mais próximas do centro deixavam as tropas quase encostadas:
`north + sub_lane_offset` e `south - sub_lane_offset` davam só ~21 px entre
elas. `midfield_gap_fraction` agora reserva metade do campo (48 px nos 96 px
atuais) entre as rotas norte e sul. As duas alturas centrais são
reposicionadas até as bordas desse vão, e `TroopBandLock` também impede a
deriva das tropas comuns para dentro dele. A elite atravessa quando
`elite_ignores_lock` está ligado no tuning.

O espaço entre os dois grids da mesma rota continua sendo usado pelas levas
alternadas de uma torre; o vão central é independente dessa alternância.

<a id="duas-faixas"></a>
## DUAS FAIXAS, não quatro (2026-09-14, à tarde)

> "Tentei jogar aqui com 4 lanes ficou confuso... tenho que ficar achando onde
> o oponente criou. Cliquei pra fazer em cima faz na lane de cima, cliquei pra
> fazer na lane de baixo, então a briga é na lane de baixo."

O campo continua com as mesmas 4 fileiras (2..5) e a mesma largura. O que
mudou é **quantas escolhas o clique oferece**: a ZONA onde a torre foi
plantada escolhe a metade do campo, e as duas fileiras de dentro da zona
viraram só espaço de construção.

| zona construída | faixa | fileiras que o halo acende |
|---|---|---|
| norte (fileiras 0 e 1) | `north` 0.25 | 2 e 3 |
| sul (fileiras 6 e 7) | `south` 0.75 | 4 e 5 |

**Por que isso melhora o blefe, e não piora.** Com 4 alturas, adividar onde o
oponente investiu é 25% — o jogador desiste de ler e chuta. Com 2, é uma aposta
de 50/50 que dá pra ler, que é exatamente o núcleo do jogo (blefe +
interromper, ver `docs/notas/`).

**Por que 0.25/0.75 e não 0.17/0.83.** O centro geométrico de cada metade
(fileiras 2-3 → 2.5 → banda 0.17) coloca a faixa colada na beirada do campo, e
aí o desvio lateral da coleira (`TroopBandLockTuning.lock_pixels`, meia coleira
pra cada lado) bate no teto de um lado só: a tropa conseguia passar ao lado da
briga por baixo, mas não por cima. A 0.25 os dois corredores têm a mesma
largura.

**A coleira subiu de 32 pra 48px.** Cada faixa passou a ter 2 fileiras (64px)
em vez de uma, e é essa largura que vira corredor de ultrapassagem: ±0.75
fileira é mais que os 0.7 de `TroopPathing.CONVERGE_MAX_ROWS`, então quem
escorrega pro lado **passa ao lado** da briga 1x1 em vez de parar na fila
tomando tiro de torre — o pedido do usuário na mesma conversa ("quero que as
tropas avancem para fazer pontos"). A VAGA continua sendo **1 por inimigo**
(`TroopBandDodgeTuning.engage_slots`), como sempre foi.

**O que caiu de graça no colo: o alcance das torres ficou legível.** Ninguém
mexeu em `tower_range_shape_tuning.tres`, mas com duas metades os anéis passam
a significar uma frase:

| arquétipo | anel | o que alcança da própria zona |
|---|---|---|
| base / elite | near 1, far 2 | só a metade de CÁ |
| especial | near 2, far 3 | as duas |
| alcance | near 3, far 4 | cega na de cá, só a metade de LÁ |

Vale conferir isso jogando antes de mexer nos anéis: é consequência da
geometria nova, não de retuning.

<a id="halo-da-metade"></a>
## O HALO ACENDE A METADE INTEIRA

`MarchBand.rows_for_band` devolve TODAS as fileiras da faixa, e
`MarchBandHint._draw_lane_halo` desenha o `CellHalo` em cada uma. Com uma faixa
de 2 fileiras, acender uma linha só marcava menos da metade do terreno que a
leva vai ocupar — e a promessa do clique ("briga em cima") depende de a metade
inteira acender.

O menu acompanha o ponto do clique/toque e pode cobrir o halo da faixa. A dica
continua visível no tabuleiro, mas não muda mais a posição do painel.

---

Abaixo, o registro de quando eram QUATRO faixas (manhã do mesmo dia). A
mecânica de "a fileira mirada escolhe" foi substituída pela zona; o resto
(`tower_feeder_row`, o halo, a IA oferecendo as 4 fileiras de construção)
continua valendo.

<a id="cabecalho"></a>
## A FAIXA — HISTÓRICO (2026-09-14, manhã)

O campo único (cena2, `wide_central_lane`) tem **4 fileiras** de combate —
`FIELD_LANE` (2) até `FIELD_LANE + FIELD_SPAN` (5) — e a altura de cada tropa
dentro delas é o `wide_offset` (0 = colada na borda de cima, 1 = na de baixo,
ver `MatchGeometry._troop_visual_row`).

**Como era até hoje.** `TowerReinforcements` escolhia a faixa assim:

```
var north_zone := _tower_zone_base_row(feeder_row) == tower_rows[0]
var band_step := float(towers_done[owner] % 2) * 0.16
var tower_band := (0.08 + band_step) if north_zone else (0.92 - band_step)
```

Ou seja: a ZONA (norte/sul) mandava, e a segunda torre descia 0,16 pela
**paridade da ordem de construção**. O jogador escolhia a metade do campo, e o
resto era do `% 2`. As 4 fileiras existiam como espaço, não como terreno.

**Como é agora.** Cada zona de construção tem DUAS fileiras (`WIDE_TOWER_ROWS`
= `[0, 1, 6, 7]`) e a fileira que o jogador MIRA no clique já era guardada em
`game.tower_feeder_row` — só estava sendo jogada fora no campo único
(`_tower_reinforcement_lane_pool` devolve `FIELD_LANE` e pronto). Agora ela
escolhe uma das 4 alturas:

| fileira mirada | faixa | leitura |
|---|---|---|
| 0 (fundo da zona norte) | `outer_north` 0.08 | colado na borda de cima |
| 1 (colada no campo, norte) | `inner_north` 0.36 | meio de cima |
| 6 (colada no campo, sul) | `inner_south` 0.64 | meio de baixo |
| 7 (fundo da zona sul) | `outer_south` 0.92 | colado na borda de baixo |

A torre em si não muda de lugar: `_tower_anchor_row` continua colando a âncora
na linha de baixo da zona. O que muda é **por onde a leva dela marcha**.

A paridade não sumiu, virou só desencosto: `sibling_spread` (0.05) empurra a
torre ímpar um tico pra DENTRO do campo, pra duas torres na mesma fileira não
nascerem na linha exata.

### Por que isso vira decisão

Duas faixas vizinhas ficam a `0.28 × FIELD_SPAN` = **0.84 fileiras** uma da
outra, e `TroopPathing.CONVERGE_MAX_ROWS` é **0.7**: tropa só se alinha com
inimigo a menos de 0,7 fileira. Então faixas opostas se ignoram e passam reto
(corrida pelos núcleos), vizinhas se roçam, e a mesma faixa é encontro de
frente. Junto com o anel de alcance (`TowerRangeShape`, que tem ponto cego e
não cobre as 4 fileiras no nível 1), "planto na linha da frente ou na de trás"
passa a valer tanto quanto "planto em cima ou embaixo".

### A IA também usa as 4

`TowerAIPlacement._wide_ai_tower_foot_rows` e `AIBrain._buildable_foot_rows`
miravam só `tower_rows[1]` e `tower_rows[2]` (as duas de dentro). Agora
oferecem as quatro, com a metade sob pressão primeiro e, dentro dela, a linha
de DENTRO antes da de fora. `AIBrain._row_need` deixou de comparar
`row == tower_rows[1]` e passa a perguntar `row < FIELD_LANE`, senão as duas
fileiras novas contariam sempre como sul.

<a id="aviso"></a>
## O AVISO — tropinha correndo + setinha (march_band_troop_hint.gd)

**Atual (2026-10-01):** o halo branco (`march_band_hint.gd`) foi APAGADO — ele
comparou as duas e preferiu a antiga (*"essa esta mto melhor... pode remover a
nova"*). Voltou a tropinha correndo com a setinha na frente, pela metade da
estrada (norte/sul) que a torre alimenta. Aparece já no toque que abre o ANEL
do tabuleiro (`board_ring.build_confirmation_cell()`), e também mirando com
torre na mão. Desenhada na `MarchBandHintLayer` (z 2, por cima do chão) — no
`_draw` do jogo ela ficava escondida embaixo da arte. Chaves no
`march_band_tuning.tres`: `troop_arrow_enabled`, `troop_hint_start_cells`,
`troop_hint_run_cells`, `troop_hint_loop_seconds`. Tudo abaixo é histórico.

**Mesma tarde, 2ª passada** (*"tá aparecendo apenas um esqueleto... e ele tá
de moonwalk... deveria aparecer uma tropa do próprio herói"*): a tropinha voltou
a ser a CENA da tropa (`MarchBandGhost`, a armadilha do esqueleto de novo — ver
abaixo) e o lado vai no `sprite.flip_h` com `_should_flip_side_sprite`, igual à
tropa viva; virar o nó pela escala fazia o moonwalk (a arte olha pra esquerda,
o religioso/reino é o contrário). Tamanho = tropa nível 1 em campo
(`troop_visual_tuning.tres`). Chaves novas: `troop_hint_scale`,
`troop_hint_alpha`, `troop_hint_arrow`. Junto entrou a LANE ACESA com as
setinhas, ver [#lane-acesa](#lane-acesa).

<a id="lane-acesa"></a>
## A LANE ACESA + SETINHAS (2026-10-01)

> "mudar a cor do tile da lane... indicando realmente que vai ser ali a ação da
> torre spawnando... deixando numa cor mais viva e apagando a outra?"
> — e depois de ver as variantes: "a que aparece a setinha branca correndo na
> lane é a melhor... várias setinhas brancas"

Com o anel de construção aberto (mesma casa da tropinha, `active_cell`), o
CHÃO da metade que a torre alimenta fica vivo (`lit_gain`/`lit_saturation`), o
da outra apaga (`dim_gain`/`dim_saturation`), uma linha fina na cor do time
marca a divisa (`rim_*`) e setinhas brancas ">" correm no chão aceso no rumo da
marcha (`flow_*`). Código: `scripts/rendering/march_band_lane_glow.gd` +
`shaders/march_band_lane_glow.gdshader`; chaves no grupo "Lane acesa" do
`march_band_tuning.tres`.

**Shader no chão, não véu por cima.** Só o terreno muda: torre, tropa e adorno
ficam com a cor deles. Um véu lendo a tela (SCREEN_TEXTURE) pegaria a torre que
sobe pra dentro da lane, e o véu P&B do evento (`event_spotlight`) passaria a ler
a cópia velha da tela.

**Recorta pela POSIÇÃO, não pelo nome da camada.** Cada dupla de heróis cai num
mapa (terra do orc, cemitério, caverna do slime, futurista, floresta) e só o de
terra/caverna tem camada com nome conhecido (`LANE_LAYER_NAMES`). O material vai
em todo TileMapLayer/ColorRect/Sprite2D/Polygon2D das raízes de terreno (menos
`Adorno*`, que tem o material de saturação dele) e o shader acende só dentro das
fileiras do campo (`FIELD_LANE..+FIELD_SPAN`), de ponta a ponta das colunas,
com borda macia (`edge_soft`). Pendura e devolve o material igual ao
`ground_desaturate.gd` — sem shader no chão quando o anel está fechado.

**Brilho é ganho reto com OMBRO.** Curva tipo gamma lavava a cor (terra virou
cinza-rosa); ganho reto puro estourava o cemitério pra branco. Ombro acima de
0.8 resolveu os dois com o mesmo número.

**Setinha MISTURA a cor, não soma.** Somar branco na terra só clareava a terra.

Fotos e bancada: `tools/LaneHintShot.tscn` (cabeçalho explica; rodar em clone).
Medido: nenhum quadro acima de 16 ms ao abrir o anel.

Atualização 2026-09-16: torres construídas não mostram mais este halo ao passar
o mouse nem ao abrir o menu; nesses casos fica apenas o overlay laranja de
alcance. A indicação branca continua somente ao posicionar uma torre nova.
As descrições históricas abaixo registram o comportamento anterior.

> **Leia primeiro: a SETA e o CORPO da tropa SAÍRAM** (2026-09-14, quarta
> passada — *"ficou ótimo! mas pode tirar a setinha e a tropinha q aparece
> nela"*). O aviso hoje é só o halo branco da fileira. Tudo que vem abaixo
> desta linha até "O HALO na fileira" é **histórico** — está aqui porque conta
> por que a seta foi parar naquele lugar (três posições testadas) e a armadilha
> do esqueleto, que vale pra qualquer fantasma de tropa novo. `MarchBandGhost` e
> `ForgeOwnerArrow.draw_at` continuam no repositório, sem chamador — a matéria
> -prima pra trazer de volta se ele mudar de ideia.


Pedido do usuário: *"use a setinha que temos na torre neutra pra sinalizar onde
vão surgir as tropas (e já deixe bom pra funcionar no celular, que não tem
hover, só cliques)"*.

É a MESMA seta da posse da forja — `ForgeOwnerArrow`, que ganhou um `draw_at`
sem o offset e sem o gate da forja pra poder ser desenhada em qualquer ponto
do mundo, com `scale`. Uma seta só no jogo, dois chamadores.

Onde ela aparece, na versão que ficou (3 passadas no mesmo dia): contando da
borda onde a tropa daquele time NASCE, a seta na **casa 3**
(`hint_arrow_cell` = 2) e o corpo da tropa na **casa 4** (`hint_troop_cell`),
os dois na altura da faixa e apontando pro rumo da marcha. Espelhado pro
vermelho, que nasce do outro lado.

As duas passadas descartadas, pra não se repetirem: (1) o aviso na coluna de
nascimento crua ficava DEBAIXO do menu de construção; (2) jogado pra borda
oposta, foi parar em cima do herói rival. O que resolveu foi o menu passar a
fugir da fileira (ver abaixo) — aí o lado de origem ficou livre e o aviso pôde
voltar pra perto de onde a leva realmente aparece.

O corpo é a tropa DAQUELE arquétipo (`HERO_TROOP_ROSTER`), **marchando**, e sai
da CENA de verdade (`game.troop_body_scene`) através de
`scripts/rendering/march_band_ghost.gd` — instanciada uma vez e reaproveitada.

**Não desenhar por folha de sprite.** `RenderPrimitives._draw_character_frame`
→ `TroopArt.sheet` cai em `HERO_SHEET_PATHS["skeleton"]` pra todo alias que não
tem folha, e as tropas modernas são CENA. O aviso mostrou um esqueleto duas
vezes por causa disso (a primeira ainda por cima pintado na cor do time, o que
apagava qualquer silhueta). Folha de sprite só serve pros poucos aliases
cadastrados ali.

O quadro da caminhada é contado na mão, em relógio de PAREDE: a fase de decisão
congela o `Engine.time_scale`, e com ele qualquer `play()` da cena — e é
justamente nela que o aviso fica aberto. O corpo entra com
`process_mode = DISABLED` (mesma receita do fantasma da torre) e some sozinho
no quadro seguinte ao último pedido, então nenhum caminho de saída da dica
precisa lembrar de escondê-lo.

**Sem hover, por clique — os dois momentos:**

1. `draw_placement` — enquanto a torre está presa no dedo. Lê a célula por
   `game._pointer_cell()`, que já devolve a célula do TOQUE quando o jogador
   está mirando no celular (`TouchPlaceAim`) e a do mouse no resto. Vale
   também pro blefe de construção (`feint_tower`), que usa o mesmo fantasma.
2. `draw_open_menu`, torre CONSTRUÍDA — o mesmo clique que já acende o
   alcance dela (`RenderField._draw_tower_range_overlay`), então o jogador vê
   ALCANCE e FAIXA na mesma olhada.
3. `draw_open_menu`, célula VAZIA da zona — o caminho normal do celular é
   clicar direto no tabuleiro e escolher o arquétipo DENTRO do menu, e aí não
   existe fantasma nenhum na mão pra o caso 1 ler. A fileira já foi escolhida
   no clique, então a faixa já está decidida antes do arquétipo; o corpo
   desenhado é o da torre base. Filtrado por `_is_tower_cell` + a mesma
   metade do tabuleiro que o menu usa (`buildable_x`).

### SÓ O HALO (2026-09-14, quarta passada)

Com o hover ligado a marca passou a aparecer o tempo todo, e aí ficou claro que
eram TRÊS coisas dizendo a mesma frase: a fileira acesa, uma seta colorida e um
bonequinho marchando. Ele pediu pra tirar as duas últimas.

O que sobrou é `_draw_lane_halo` — as quatro portas (dedo, menu, hover, e a
célula vazia da zona) chamam ele direto, e `_draw` deixou de existir. Sumiram
junto `_column_from_spawn` e os knobs `hint_arrow_scale`, `hint_arrow_cell` e
`hint_troop_cell`; `hint_enabled` continua sendo o interruptor do aviso inteiro.

Efeito colateral bom: o aviso não precisa mais saber o TIME nem o ARQUÉTIPO da
torre pra se desenhar — só a faixa. Foi o que deixou o hover em torre inimiga
sair de graça, sem ler roster de tropa do adversário.

### PASSAR O MOUSE BASTA (2026-09-14, terceira passada)

Pedido: *"preciso que qnd passar o mouse em cima de uma torre ou clicar nela,
apareça o halo branco e a setinha pra onde aquela torre está fazendo criar a
tropa... tanto aliada quanto inimiga"*.

O CLIQUE já fazia isso (`draw_open_menu`, caso 1 — clicar em qualquer torre,
inclusive a do adversário, abre o menu de contexto e com ele a faixa). O que
faltava era o HOVER, e ele virou `MarchBandHint.draw_hover`.

Quem decide QUAL torre está em foco não é este módulo: é
`RenderTowers._tower_badge_focus_cell`, que já era o dono dessa pergunta pros
selos de buff. Reusar ela é o ponto — assim **alcance** (`RenderField.
_draw_tower_range_overlay`), **selos** e **faixa** acendem na mesma torre, ao
mesmo tempo, com uma regra só. Ela já devolve "nenhuma" no celular
(`_has_touchscreen`, que não tem hover), com o mundo parado, com ação na mão ou
com o mouse em cima da HUD.

**As duas cores.** `_draw_built` lê o dono da célula em `game.towers` e é ele
que manda: em torre inimiga sai a faixa DELA, na cor dela, com a seta apontando
pro rumo da marcha dela (o vermelho nasce do outro lado e anda pra `-x`). Não é
informação secreta — a torre já está à vista, e o alcance dela já acendia no
hover desde antes.

O ramo do menu e o do hover agora passam os dois por `_draw_built`, senão eram
duas cópias da mesma leitura de dono/slot. E `draw_hover` desiste quando o menu
está aberto: os dois desenhando pintariam o halo duas vezes na mesma fileira, e
o alpha soma.

O antigo knob `hint_on_hover` foi removido junto com o destaque de faixa em
torres prontas; as descrições deste comportamento nas seções históricas abaixo
não se aplicam mais.

### O HALO na fileira (2026-09-14, segunda passada)

Só a seta não demarcava o bastante. A fileira que ela aponta acende inteira, de
ponta a ponta, com o MESMO desenho que acende a zona de construção — halo +
moldura + cantinhos. Pra não existirem dois desenhos iguais, essas três funções
saíram de `build_zone_relight_layer.gd` pra `scripts/rendering/cell_halo.gd`
(estáticas, recebendo o canvas); o `_draw_ring` da onda ficou lá, que é dela.

Em BRANCO de propósito: a cor de time já está na seta e no corpo da tropa, e a
zona de construção usa a cor de time nesse mesmo desenho — se a faixa também
usasse, as duas marcas virariam a mesma coisa. Respira no mesmo Hz da seta
(relógio de parede, senão a marca congela junto com a fase de decisão).

`RenderField._draw_tower_placement_lane_hint` (o boneco no meio da lane) sai de
cena no campo único — quem desenha lá é este módulo.

### O MENU SEGUE O CLIQUE

O menu de contexto abre junto ao ponto de tela do clique/toque. Perto das
bordas, ele troca de lado e é contido na área jogável. O halo da faixa continua
aceso por baixo do painel e não reposiciona mais o menu.

<a id="grid-errada"></a>
## A LEVA NASCEU NUMA GRID QUE NINGUÉM ESCOLHEU (2026-09-14, correção)

Relato: *"travamos o spawn por lanes na hora da criação da torre… porém no
final do jogo o meu orc base porrada nasceu no grid errado, no 2"*. No log da
partida, todo mundo com `home=0.080` (grid 1) e um `orc_grunt` azul sozinho com
`home=0.360` — a `inner_north`, grid 2.

Duas portas levavam a isso, e as duas foram fechadas.

### 1. O fallback `cell.y` significava "grid 2" em silêncio

`MarchBand.for_tower` lia `game.tower_feeder_row.get(cell, cell.y)`. Só que
`cell` é a ÂNCORA da torre, e `TowerGeometry._tower_anchor_row` devolve **sempre
`base_row + 1`** — a fileira de DENTRO da zona. Ou seja: toda torre sem registro
caía na `inner_north` (norte) ou na `outer_south` (sul), nunca numa grid
escolhida. É o mesmo buraco que `MapLayout._move_starting_towers_to_zone` já
tapava à mão pra Forja (*"sem este registro o reforço caía no fallback
`cell.y == 1` e nascia na grid 2"*) — só que tapado num lugar só.

Agora a pergunta passa por `MarchBand.feeder_row_of`, e sem registro a resposta
é `outer_row_of_zone`: a fileira de FORA da zona (grid 1 / grid 4). Determinado,
e do lado que o jogador enxerga como "a primeira".

Quem ficava sem registro:

- **o cliente online** — `tower_feeder_row` não ia no retrato do host
  (`NetMatch.build_snapshot`). O cliente não simula leva nenhuma, mas o HALO da
  faixa dele (hover/menu) lia a fileira errada e mostrava outra grid. Agora a
  chave viaja; ela só muda quando uma torre fica pronta, então o delta não paga
  nada por quadro;
- `MapEventSystem._grant_tower` (a torre de prêmio, hoje sem chamador) gravava
  `cell.y` cru.

### 2. A WAVE sorteava a altura

`TroopSpawn._spawn_wave` chamava `_queue_troop_spawn` sem pista de faixa, e
`_make_troop` caía em `randf()` — **altura solta**, fora das 4 grids, uma
diferente pra cada um dos três. Valia pra wave do dock E pra wave grátis da
relíquia, que alterna `melee_base`/`alcance` (o orc base do relato).

Agora a wave escolhe grid pela mesma régua da torre: a ordem guarda
`feeder_row` (a fileira clicada) e `MarchBand.band_for_any_row` traduz — dentro
das zonas é a faixa que a fileira alimenta, dentro do campo é a faixa na altura
da fileira. Os três entram JUNTOS na mesma grid; a fila deles continua sendo no
eixo X (`WAVE_MEMBER_STAGGER`), igual à leva das torres. A wave da relíquia, que
não tem clique pra ler, entra pela grid da fileira onde a relíquia estava.

E o último recurso do `_make_troop` deixou de ser uma altura solta: sem pista
nenhuma ele sorteia uma das 4 FAIXAS (`MarchBand.nearest_band`). Nascer entre
duas grids deixava a tropa num trilho que não é o de ninguém.

### Dono único das 4 faixas

`TroopBandLock` repetia o literal `[outer_north, inner_north, inner_south,
outer_south]` em dois lugares. Agora os dois chamam `MarchBand.all_bands()` —
quem MEDE a distância entre grids e quem ESCOLHE uma delas têm que estar
olhando pra mesma lista.

---

<a id="cache-das-faixas"></a>
## O CACHE DAS FAIXAS (2026-09-14, queda de FPS)

`all_bands()` devolvia um literal `[a, b]` — um Array NOVO a cada chamada. Ela
está no caminho mais quente do jogo: `TroopBandLock.same_grid` chama
`grid_index` pras DUAS tropas de cada par, e os laços de combate
(`_slot_taken`, `_enemy_ahead`, `_movement_is_blocked`, a mira) são O(n²). Com
40 tropas em campo isso é da ordem de dezenas de milhares de alocações por
quadro, e o coletor do GDScript paga por todas.

Agora a lista é remontada só quando `TUNING.north`/`TUNING.south` mudam (ou
seja: quando alguém mexe no Inspector). `midpoint()` entrou junto, pelo mesmo
motivo — é o atalho que deixou `grid_index` sem laço e sem Array.

**Regra pra quem mexer aqui:** nada neste arquivo pode alocar por chamada. Se
precisar de uma lista nova, ela entra no `_refresh_band_cache`.

---

<a id="band-count"></a>
## A CHAVE `band_count` — 2 ou 4, pra MEDIR (2026-09-14)

Ele relatou queda forte de FPS depois do corte pra duas faixas ("19 fps na
virada 4"). `MarchBandTuning.band_count` no Inspector volta pras QUATRO faixas
de antes sem tocar em código:

| valor | comportamento |
|---|---|
| **2** (padrão) | a ZONA escolhe a metade; halo acende 2 fileiras |
| **4** | a FILEIRA mirada escolhe, alturas 0.08/0.36/0.64/0.92; halo volta a 1 fileira |

O 4 é o estado ANTIGO de verdade, não uma aproximação — inclusive a coleira: em
4 faixas o teto de segurança de `TroopBandLock.half` (metade da distância entre
vizinhas, 0.28 × 0.48) domina o `lock_pixels`, então tanto faz ele estar em 32
ou 48; a coleira dá 0.134 dos dois jeitos. É a MESMA conta de antes.

**Pra que serve:** medir na mesma virada, com o mesmo exército, e responder uma
pergunta que não dá pra responder lendo código — se o FPS volta com 4, a culpa é
de DENSIDADE (metade do espaço vertical = o dobro de tropa perto = o dobro de
briga e de VFX); se não volta, a causa é outra e a divisão está inocente.

Quem lê `band_count` são `all_bands()`, `band_for_row()`, `rows_for_band()` e
`TroopBandLock.grid_index` — todo o resto do jogo vem por eles.

---

<a id="sub-trilho"></a>
## O SUB-TRILHO — 2 faixas de jogo, 4 alturas de marcha (2026-09-14, à noite)

Relato dele: *"antes com 4 lanes não travava; agora com 2 trava, FPS baixo — 19
fps na virada 4."* Com poucas tropas em campo isso NÃO fecha com custo O(n²).
O que mudou de verdade não foi a contagem de pares: foi a **geometria**.

Ao cortar de 4 pra 2, as duas fileiras de uma zona passaram a cuspir a leva na
**mesma altura exata**. Duas torres da zona norte = dois pelotões no mesmo
ponto, sobrepostos, o tempo todo. Metade do espaço vertical com a mesma
quantidade de corpos.

E isso tem um efeito direto e mensurável em
`TroopPathing._apply_wide_separation`: ela exige `SEPARATION_RANGE_ROWS` = 0.62
fileira entre aliados e só faz `return` cedo quando `push == 0`. Com quatro
alturas isso era satisfeito sozinho; com todo mundo na mesma altura, dentro de
uma coleira que não cabe todo mundo, **nunca fica satisfeito** — o empurrão
briga com o clamp da coleira quadro após quadro, e cada corpo reescreve a
própria altura para sempre.

**A correção não desfaz o desenho.** A ZONA continua escolhendo a metade (é a
decisão do jogador, e ela não muda); a FILEIRA dentro da zona voltou a
desencostar a leva do centro:

| fileira | altura de marcha | antes (4 faixas) |
|---|---|---|
| 0 — fundo da zona norte | 0.11 | 0.08 |
| 1 — colada no campo, norte | 0.39 | 0.36 |
| 6 — colada no campo, sul | 0.61 | 0.64 |
| 7 — fundo da zona sul | 0.89 | 0.92 |

São praticamente as quatro alturas antigas — **a densidade física voltou a ser
a de antes** — mas `TroopBandLock.grid_index` continua devolvendo DUAS: as duas
de cima são uma faixa só pro combate, pro halo e pra leitura do jogador.

**A coleira teve que ir junto.** `half()` capa pela distância entre alturas de
marcha VIZINHAS (`MarchBand.min_march_gap`), não entre faixas. Sem isso os dois
sub-trilhos se invadiam e o desencosto não servia pra nada. Dá ±0.32 fileira
(antes: ±0.40), e a separação de 0.62 fileira fica satisfeita de novo entre
trilhos vizinhos, que distam 0.84.

Knob: `MarchBandTuning.sub_lane_offset` (0.14). **0.0** usa a distância
calibrada outer/inner ao redor do centro de cada metade.

<a id="tower-spawn-alternation"></a>
## A TORRE ALTERNA OS DOIS GRIDS DA PRÓPRIA LANE (2026-09-15)

Pedido: *"se eu tenho 1 torre no norte apenas, ela sempre vai spawnar em um
determinado grid da zona norte... intercale entre 1 grid e o outro da mesma
lane"*. A mesma regra vale para o sul e para qualquer arquétipo de torre.

Em lane larga, a zona ainda decide se a tropa marcha no norte ou no sul. A
fileira escolhida pela torre define em qual dos dois grids daquela lane sai o
primeiro reforço; cada reforço aceito seguinte alterna para o outro grid. A
contagem é independente por torre, atravessa as viradas e só avança quando a
fila realmente aceita o spawn. Se a torre ficar sem espaço na fila, a próxima
tropa continua de onde parou.

No tuning atual, o norte alterna entre `north - sub_lane_offset` e
`north + sub_lane_offset`; o sul entre `south - sub_lane_offset` e
`south + sub_lane_offset`. Se o offset for zero, deriva a distância das alturas
calibradas outer/inner e a mantém centrada na metade. Com `band_count = 4`, usa
os dois valores calibrados de cada metade. Campo clássico sem lane larga
continua com uma faixa por lane e não precisa alternar.
