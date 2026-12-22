# map_island.gd — o mapa ILHA

## cabecalho

Pedido do usuário em 2026-09-21: *"a ilha seria onde ficariam as torres... fazer
a parte de construção de torres no meio do mapa, e a marcha no sul e outra no
norte, dividindo os tiros"*.

O tabuleiro continua com as MESMAS 8 fileiras. O que muda é a ordem delas:

| | hoje (cena2) | ilha (cena_ilha) |
|---|---|---|
| 0–1 | torres (zona norte) | **marcha norte** |
| 2–5 | campo / marcha | **torres (a ilha)** |
| 6–7 | torres (zona sul) | **marcha sul** |

Quantidade de nada mudou: 4 fileiras de construção, 2 faixas de marcha, 2
trilhos por faixa. Uma torre da ilha alcança as duas faixas — é daí que vem o
"dividindo os tiros".

## apply

`FIELD_LANE` e `FIELD_SPAN` deixaram de ser `const` em `arcane_feint_match.gd`
por causa deste mapa: aqui o campo é o tabuleiro INTEIRO (`FIELD_LANE = 0`,
`FIELD_SPAN = ROWS - 1`), então `band` 0 é a fileira 0 e `band` 1 é a 7. O que
sumiu foi a zona nas bordas, não a altura de marcha.

Consequência: a lane central passa a ter o id 0, que é o mesmo de `TOP_LANE`.
Só um lugar lia esse id sem checar se a lane do topo está aberta — a cor da
dica de reforço em `render_field.gd`, que pintava de dourado. Corrigido lá.

`_is_lane_row` também vira do avesso: no mapa normal a lane são as fileiras do
meio; aqui são todas MENOS as da ilha (clicar na ilha é construir).

## band-for-row

A METADE da ilha escolhe o lado (fileiras 2–3 mandam a leva pro norte, 4–5 pro
sul) e a BORDA escolhe o trilho: a fileira colada na marcha alimenta o trilho
colado na ilha, a de dentro alimenta o de fora. É a mesma leitura de sempre —
*construí em cima, briga em cima* —, só que agora "em cima" é a metade de cima
da ilha.

## sub-lane-offset

Os sub-trilhos do `march_band_tuning.tres` (0.1) são fração da altura do campo,
e aqui essa altura dobrou (7 fileiras em vez de 3): reaproveitá-los jogaria o
trilho de dentro do sul na fileira 5.6, em cima da ilha. Por isso o mapa tem o
próprio `sub_lane_offset` (0.04) e carimba a distância entre trilhos em
`MarchBand.set_map_gap_override()`, que é o teto da coleira de `TroopBandLock`.
Todo outro mapa limpa o carimbo no começo de `_apply_map_layout`.

## como-ligar

Chave de obra **MAPA ILHA** em Opções > DEBUG (`MatchDebug.island_map`).
`MatchLoad.match_scene()` é quem troca a cena — a porta pra partida continua
sendo uma só. A chave é LOCAL e vale **só contra a IA**: no online host e
cliente leriam cada um a sua e abririam mapas diferentes. Ela fica fora de
`any_active()` de propósito — outro mapa não é vantagem, é outro mapa.

Casa definitiva, quando houver 3-4 mapas: o mapa é da PARTIDA, não do jogador,
então não pode ir no loadout (cada um escolheria o seu). Vai em quem cria a
sala, viajando com o resto da configuração do host como `MatchConfig.map_id`
já faz com a arena; na ranqueada, sorteado.

## a-elite

`elite_ignores_lock` (ver `troop_band_lock.gd`) solta a elite da coleira: ela é
a única tropa que atravessa o meio do campo — e no mapa ilha o meio do campo é
a ilha. Ainda NÃO foi decidido o que ela faz aqui. A ideia combinada com o
usuário é a ilha virar a estrada da elite: só ela pisa em cima, e é ela quem
ameaça as torres de lá.

## falta-olhar-em-jogo

- O núcleo fica na altura do meio (a ilha) e as duas marchas agora vão pelas
  bordas: a reta final ficou mais diagonal do que na cena2.
- `core_relocation` (o núcleo que pula pro vão na virada 15) foi calibrado com
  o campo no meio.
- A câmera não mudou: `CAMERA_Y_CLASSIC`, as mesmas 8 fileiras.
