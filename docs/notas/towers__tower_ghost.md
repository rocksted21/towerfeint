# Notas de `scripts/towers/tower_ghost.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
tower_ghost.gd — a prévia semitransparente da torre presa ao mouse
enquanto o jogador mira uma construção (ou o feint de construção). Tirado
de tower_system.gd em 2026-08-31 — só reorganização, nenhum comportamento
mudou.

Mesmo padrão de tower_support.gd / tower_variants.gd: `core` é a referência
de volta pro TowerSystem (a fachada) e `game` é a referência de volta pro
Node2D da partida. Chamadas a algo que ficou no core
(`_tower_scene_roster_for_team`, `_resolve_tower_anchor`,
`_tower_foot_cell`) levam `core.`; ao módulo de suporte,
`core.support.<nome>`; funções deste próprio arquivo continuam diretas.

Quem chamava `game.tower_system._clear_tower_ghost()` / `._update_tower_
ghost()` / `._confirm_tower_ghost(...)` de fora (match, net_match,
troop_movement, map_event_system, match_renderer) continua sem mudar nada
— tower_system.gd guarda um repasse de 1 linha pra cada.
```

<a id="bloco-2"></a>
## `bloco-2`

```
process_mode DISABLED, não os 4 setters (mesmo bug do TowerGrowPreview
em ritual_system.gd, 2026-08-28): set_process(false) etc. só desligam o
nó raiz, e os olhos-drone (orbit_eye.gd) moram nos filhos da cena —
sem isto o fantasma preso ao mouse já escaneava e atacava inimigo antes
até da torre ser colocada.
```

<a id="bloco-3"></a>
## `bloco-3`

```
Mesmo motivo do _sync_tower_node: as torres placeholder são nós Control e
engolem o clique antes de virar game._unhandled_input — sem isto, o
fantasma grudado no mouse comia o clique que devia PLANTAR a torre (o
"preciso clicar duas vezes" reportado no cliente).
```

<a id="bloco-4"></a>
## `bloco-4`

```
Occluder do fantasma na camada só-do-fantasma (ver match_lighting_system.
OCCLUDER_MASK_GHOST): a sombra que o usuário já via no "Construindo"
continua igual — ela vem da luz do herói, a única que enxerga esse bit —
mas o fantasma não cospe sombra na tocha de nenhuma torre de verdade
quando o mouse passa por cima delas.
```

<a id="bloco-5"></a>
## `bloco-5`

```
Ordem já selada (ver _confirm_tower_ghost): o fantasma fica parado na
célula escolhida até a virada consumir a ordem (game._start_beat
chama _clear_tower_ghost quando isso acontece) — não segue mais o
mouse nem some com a seleção da ação.
```

<a id="touch-aiming"></a>
## `touch_aiming`

```
MIRA POR TOQUE no ar (celular, ver scripts/ui/touch_place_aim.gd): o
fantasma está PARADO na célula que o dedo escolheu, não colado no ponteiro
— então o ponteiro cruzando um botão da HUD (o próprio ✓, inclusive) não
pode apagá-lo. No mouse a regra antiga continua igual.
```

<a id="confirm-tower-ghost"></a>
## `_confirm_tower_ghost`

```
Chamado por game._plan_at quando o clique sela a ordem de torre: prende o
fantasma na célula-âncora escolhida (em vez de sumir) e o deixa mais
transparente que a prévia normal — a confirmação visual de que a torre
nascerá ali assim que a virada consumir a ordem.
```
