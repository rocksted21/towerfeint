# Notas de `scripts/troops/troop_combat_vfx.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
troop_combat_vfx.gd — VFX puros de golpe/status tirados de troop_combat.gd
no split de 2026-08-31 (o arquivo tinha passado de 2900 linhas). Cada
função aqui só INSTANCIA a cena de um efeito e faz add_child — nenhuma
decide dano, alvo, status ou morte. troop_combat.gd guarda um repasse de
1 linha pra cada uma, então todo chamador (interno e o `combat._spawn_*`
que a fachada troop_system.gd repassa) continua igual.

Bloco veio originalmente de arcane_feint_match.gd (refactor de 2026-08-24),
passou por troop_combat.gd e agora mora aqui.

`game` é a partida (Node2D) — dona das consts *_SCENE e do add_child. Este
módulo não precisa da fachada `ts`.
```

<a id="spawn-x-slash-effect"></a>
## `_spawn_x_slash_effect`

```
Marca de X do golpe de combo do Gnoll (ver COMBO_FINISHER_DAMAGE_MULT e
_resolve_pending_melee_impacts) — nasce em cima do alvo que levou o golpe,
não do atacante (é o corte que "aparece" na vítima). Se autodestrói
sozinha (ver x_slash_effect.gd).
```

<a id="spawn-demon-fire-effect"></a>
## `_spawn_demon_fire_effect`

```
Fogo da ponta do tridente do Demônio (ver DEMON_FIRE_EFFECT_SCENE) —
nasce no ATACANTE (a ponta da arma dele), não no alvo: é a chama saindo
do tridente, e `direction_x` decide pra que lado ela sopra. `level` é o
nível de upgrade do Demônio, que escolhe qual dos 3 nós da cena emite
(fraco/médio/forte). Se autodestrói sozinha.
```

<a id="spawn-beholder-fireball-burst"></a>
## `_spawn_beholder_fireball_burst`

```
Estouro visual da bola de fogo do Beholder Infernal (ver
BEHOLDER_FIREBALL_BURST_SCENE, _resolve_beholder_vampire_fireball) —
nasce em cima de onde o tiro caiu. Se autodestrói sozinho (mesmo script
dos estouros do Diabrete, ver imp_burst.gd).
```

<a id="spawn-burn-explosion-vfx"></a>
## `_spawn_burn_explosion_vfx`

```
Estouro visual do 4º stack de queimadura infernal (ver
BURN_EXPLOSION_SCENE, _explode_burn_stack) — nasce em cima de quem
estourou. Mesmo script de sempre (imp_burst.gd): dispara tudo e se
autodestrói sozinho.
```

<a id="spawn-demon-hit-flame"></a>
## `_spawn_demon_hit_flame`

```
Fogo do golpe do Demônio no instante do impacto (ver "hit_flame" "heavy"
em troop_registry.gd, DEMON_HIT_FLAME_SCENE) — separado da chama que sai
do tridente (DEMON_FIRE_EFFECT_SCENE, nasce no atacante). Estocada reta,
não estouro radial (ver demon_hit_flame.gd) — `direction_x` é a mesma
convenção de sempre (+1.0 time azul, -1.0 vermelho). Se autodestrói
sozinho.
```

<a id="spawn-lich-cast-gather"></a>
## `_spawn_lich_cast_gather`

```
Reunindo Chamas — instancia LICH_CAST_GATHER_SCENE como FILHO do corpo
visual do Lich (segue ele se andar, some sozinho no fim do cast, ver
lich_cast_gather.gd) assim que o "casting" começa. Pedido do usuário
2026-08-27: "ele tá mto apressado... faz um momento de cast, reunindo
chamas ao redor" — vale pras 2 skills, não só uma.
```

<a id="fade-in-lich-altar-piece"></a>
## `_fade_in_lich_altar_piece`

```
Agenda o aparecimento em alpha de uma peça do altar do Grimório
(Pentagrama/Mesa) DURANTE o próprio cast do Lich — pedido do usuário
2026-08-22: primeiro metade do cast é o pentagrama surgindo, segunda
metade é a mesa. `start_delay` é quanto esperar (desde o início do
cast) antes de começar a mostrar; `fade_duration` é quanto tempo o
alpha leva pra ir de 0 a 1.
```
