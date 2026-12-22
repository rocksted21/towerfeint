# Notas de `scripts/troops/troop_boulder.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
troop_boulder.gd — o PEDREGULHO do Gnoll de Pedra (quebra de
troop_abilities.gd, 2026-09-09). O arremesso: alcance, alvo mais longe,
o arco da pedra no ar, o pouso, o respingo de dano — mais a Onda Gama e o
bloco de gelo, que são efeitos da mesma família.
```

<a id="resolve-boulder-throw-impact"></a>
## `_resolve_boulder_throw_impact`

```
2ª skill do Gnoll de Pedra (ver "boulder_throw" em troop_registry.gd,
alterna com _resolve_splash_impact acima) — em vez da onda no chão, ele
arremessa um pedregulho por cima (ver _step_boulder_arc) até o inimigo
mais LONGE dentro do alcance (o mais perto já é bem coberto pela Onda
Gama nos outros golpes; mirar no mais longe mostra o alcance extra desta
skill, os 4 grids). O dano em área só aplica quando a pedra POUSA (ver
_land_boulder_throw), não na hora do arremesso — o alvo pode se mover ou
morrer nesse meio-tempo, igual qualquer projétil de verdade do jogo.
```

<a id="bloco-3"></a>
## `bloco-3`

```
Som dedicado (ver AudioManager.play_gnoll_boulder_throw), além do
"Ataque" genérico já tocado no início do swing (ver troop_combat.gd) —
mesmo padrão em camadas de _resolve_splash_impact acima. Toca no
ARREMESSO, não no pouso (mesmo instante em que o Lich dispara o som do
Míssil Arcano/Grimório, ver _resolve_pending_lich_fires).
```

<a id="bloco-4"></a>
## `bloco-4`

```
DOBRA a escala que a cena já tem (Pedregulho nasce em 0.25) só no arremesso
da TROPA — o Gnoll de Pedra é um gigante, ver GIANT_BODY_SCALE. Multiplica,
não sobrescreve (setar Vector2(2,2) fazia 8x). A Torre_Orc_Alcance usa a
MESMA cena e não mexe na escala (ver ORC_BOULDER_SCENE em orc_tower.gd), lá
fica no tamanho original. Setado uma vez; _step_boulder_arc só escreve
position/rotation.
```

<a id="boulder-throw-range"></a>
## `_boulder_throw_range`

```
"boulder_range" (ver troop_registry.gd) é só o alcance de MIRA do
arremesso, maior que o alcance de engajamento/marcha (ts._troop_range) —
pedido do usuário 2026-08-22: "mesmo que a skill acerte de longe, ele deve
se posicionar a 2 grid do inimigo" pra continuar conseguindo usar a Onda
Gama também nos outros golpes; ele não pára de andar mais cedo só porque
alguém entrou no alcance ESTENDIDO desta skill. Cai pro alcance normal se a
tropa não tiver "boulder_range" definido.
```

<a id="farthest-enemy-in-range"></a>
## `_farthest_enemy_in_range`

```
Mesma varredura de _resolve_splash_impact (banda de lane + alcance
estendido, ver _boulder_throw_range), só que devolve o índice do inimigo
mais LONGE em vez de aplicar dano direto — é só a MIRA visual do
pedregulho, o dano de verdade só sai em _apply_boulder_splash_damage
quando ele pousa. Como o Gnoll só ataca depois de se posicionar a 2 grids
de alguém (ver _boulder_throw_range acima), sempre existe pelo menos um
alvo dentro do alcance estendido — se não houver ninguém MAIS longe que
esse vizinho colado, o pedregulho mira nele mesmo (pedido do usuário:
"se não achar [alguém mais longe], ele ataca quem tiver mais próximo").
```

<a id="step-boulder-arc"></a>
## `_step_boulder_arc`

```
Posição do pedregulho durante o voo (0.0 = saiu da mão, 1.0 = pousou) —
interpola em linha reta no chão (lerp) e soma um arco de seno por cima
(pico na metade do caminho), pra parecer "arremessado por cima" em vez de
reto feito o míssil do Lich. Roda junto pra dar a sensação de pedra
rolando/girando no ar.
```

<a id="land-boulder-throw"></a>
## `_land_boulder_throw`

```
Pouso do pedregulho: some, estoura a partícula de impacto (ver
game._spawn_boulder_impact_effect) e só ENTÃO aplica o dano em área —
reconferindo quem está no alcance NESTE instante (ts._combat_distance
sobre a posição atual do Gnoll), não onde ele mirou lá atrás.
```

<a id="boulder-team"></a>
## `boulder_team`

```
FLASH DE IMPACTO (item 5) — o pedregulho do Gnoll de Pedra tem voo
próprio (_step_boulder_arc), fora do caminho comum de
_launch_beholder_projectile, então precisa do próprio gancho. Preset
"troop" (leve), cor do time do arremessador.
```

<a id="bloco-10"></a>
## `bloco-10`

```
Pedido do usuário 2026-08-22: "o pulo tá só estético, ele continua
andando na velocidade normal enquanto pula" — sem isto o hop
(puramente um offset visual por cima da posição real, ver
TroopVisuals._hit_hop_offset) não segurava a marcha de verdade.
"preso" (mesmo status do congelamento do Míssil Arcano, já
respeitado por ts._move_troops) trava o avanço até o pulo acabar —
SÓ no pedregulho, não na Onda Gama, pra esta skill ter uma utilidade
de verdade (empurrar o inimigo pra trás do combate por um instante).
```

<a id="attach-frozen-block-effect"></a>
## `_attach_frozen_block_effect`

```
Cola o bloco de gelo (ver FROZEN_BLOCK_EFFECT_SCENE) no nó visual da
tropa enquanto ela fica "presa" — reparentado nela (posição local
Vector2.ZERO), então acompanha sozinho se ela balançar/pular. Se
autodestrói sozinho depois de `duration` (ver frozen_block_effect.gd).
Sem chamador desde 2026-08-27: era só o Tornado do Lich que usava (ver
_apply_lich_knockback no histórico) — o congelamento de gelo saiu junto
com o resto do retema pra fogo. Deixado pronto se algum dia outra tropa
precisar prender/congelar alguém de novo.
```
