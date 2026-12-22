# Notas de `scripts/troops/troop_hit_jolt.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
O TRANCO, criado em 2026-09-17 a pedido do usuário: "quero que as tropas sintam
mais o dano dos projéteis das torres, tá muito sem peso... um tremorzinho ou um
knockback da direção que levar o dano... algo sutil".

O QUE FAZ
Todo projétil de torre que acerta (as 4 formas, qualquer herói) empurra o corpo
da tropa `knockback_px` pra LONGE da torre em `push_seconds`, volta até
`duration` com ease-out, e treme `shake_px` perpendicular ao empurrão,
sumindo até o fim. Números em tuning/hit_jolt_tuning.tres.

SÓ VISUAL
Soma no `pos` do nó em TroopVisuals._update_troop_visual_node, igual ao
_hit_hop_offset do Gnoll. Não mexe em x/lane/alcance nem na marcha.

ONDE PEDE
TowerDamage._apply_hit_stop — o funil que o golpe padrão, o sopro do Diabrete
e a bola do Slime já chamam. Quem bate por fora dele (Brutamontes com
_apply_tower_stagger, que já tem empurrão próprio) fica sem. O tranco vem ANTES do filtro
de hit stop: vale pros 4 arquétipos e pra torre capturada; só golpe sem célula
(-1) não tem de onde empurrar e fica sem.

RAJADA
Um golpe novo só reinicia o tranco depois que a ida do anterior terminou, pra
torre rápida não deixar o corpo grudado no pico.

ONLINE
`hit_jolt_started` (float) e `hit_jolt_dir` (Vector2) não estão em _SKIP_KEYS;
o cliente recebe e desenha igual.
```
