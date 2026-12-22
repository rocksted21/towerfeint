# TAREFA — o projétil da torre BASE do Slime

Conversa própria: isto é CÓDIGO, não arte. A arte das 3 torres já está pronta e
aprovada, e nada aqui deve mexer nela.

---

## O que a torre é hoje

`Torre_Slime_MeleeBase.tscn` + `_Nivel2` + `_Nivel3`. Cada uma tem dois nós
dentro de `torre1/Nivel<N>`:

- `tile_001` — `AnimatedSprite2D`, 14 quadros, o tonel com a gosma escorrendo
- `tapete` — `Sprite2D`, a poça de gosma no pé

O tonel tem uma **boca aberta em cima**, e a gosma transborda por ela. É daí que
o tiro tem que sair.

## O BUG, já localizado

`SlimeTower._slime_pool_fire` (`scripts/towers/slime_tower.gd:103`) faz:

```gdscript
var shot_origin: Vector2 = core._vampire_marker_position(cell, "Tiro1")
```

`_vampire_marker_position` (`scripts/towers/tower_nodes.gd`) procura um nó
`Tiro1` dentro de `torre1/Nivel<N>` e, **se não achar, devolve o centro da
célula**. Nenhum dos três níveis tem esse nó — nem a arte velha tinha.

Resultado: a gosma nasce no meio do tonel em vez da boca.

O mesmo vale para `slime_tower.gd:135`, que usa `Tiro1` como `muzzle`.

## O conserto mínimo

Adicionar um `Marker2D` chamado `Tiro1` em `torre1/Nivel<N>` de cada uma das três
cenas, posicionado na boca do tonel.

Onde é a boca, em coordenadas do PNG (todos os sprites são 32×64 com
`position = Vector2(0, -16.5)`):

| nível | topo da arte (y no PNG) | boca ≈ |
|---|---|---|
| 1 | 27 | y 30 |
| 2 | 18 | y 22 |
| 3 | 10 | y 14 |

Converter pra posição do nó: o sprite é centralizado, então
`y_no_no = (y_no_png - 32) + (-16.5)`. Conferir no editor em vez de confiar na
conta.

## A decisão de design que ficou combinada

O tiro **sobe** pela boca e cai no alvo, em vez de sair na horizontal. Motivo:
o corpo da torre não pode ter direção de tiro embutida (seção 4.5 do
`GAMEDESIGN_torres.md`) — torre da zona norte atira pra baixo, da sul pra cima,
e o mesmo sprite serve os dois lados. Um arremesso que sobe e cai resolve isso
sem precisar de bico que mira.

Referência de arco que já existe no projeto: a catapulta do Orc
(`orc_tower.gd`, `_step_orc_boulder_arc` + `ORC_BOULDER_TRAVEL_TIME`).

## Existe uma animação de ARROTO guardada

`tilesets/torres_recorte/Torre_Slime_MeleeBase_Nivel1/bolha_n1_arroto.png`
(8 quadros) + `tools/monta_bolha.py`. É a bolha de gosma inchando e estourando
pra fora da boca.

Ela foi TIRADA da cena porque briga com o idle: a torre não pode arrotar o tempo
todo. **Mas ela é a animação de DISPARO natural.** Se for usada:

- a bolha vai num `Sprite2D` com `hframes = 8` + `AnimationPlayer` em
  `bolha:frame`, NÃO num `AnimatedSprite2D`
- motivo: `TowerOutline._apply_material` só põe o contorno de time em
  `TileMapLayer` e `AnimatedSprite2D`, e o contorno perseguindo a gosma pulando
  fica feio (foi visto em campo)
- a montagem completa está em `docs/notas/torres__slime_base_n1.md`

## O que a torre faz (não mudar sem pedir)

Verbo: **GRUDA**. `_apply_goo_on_hit` só aplica gosma, **não tira vida**
(`game.troop_system._apply_goo`). Stats por nível em `game.SLIME_POOL_STATS`.
Sem inimigo no alcance nenhum projétil sai, e sem projétil não sai som.

## Rede

Se o disparo mudar de forma, conferir `game.net_match.record_projectile` — o Orc
registra o arco dele na rede (`orc_tower.gd:458`). Ver
[[project_photon_fusion_migration]] antes de mexer em qualquer coisa que atravesse
a rede.

## Como conferir sem abrir o jogo

O usuário testa. Você pode rodar headless:

```
"$G" --headless --path . --import
"$G" --headless --path . --script res://tools/<seu_check>.gd
```

Modelo de script de checagem no fim de `docs/notas/torres__slime_base_n1.md`.

## Como ele trabalha

- Resposta curta. Fala o TIPO da torre (base/elite/alcance/especial).
- **Não rodar o jogo.** Checagem headless pode.
- Só o que foi pedido. Não mexer na arte.
