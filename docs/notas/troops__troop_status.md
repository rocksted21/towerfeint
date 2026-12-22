# Notas de `scripts/troops/troop_status.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
troop_status.gd — os ESTADOS grudados na tropa (quebra de troop_combat.gd,
2026-09-09). Queimadura, gosma, ácido, náusea, fúria e escudo: aplicar,
estender, procurar, expirar, contar pilha — mais os tiques por segundo
(queimando, engomado, aura de brasa do Lich, laço de sangue do Vampiro) e
os escudos que a virada de nível distribui.

As consts de nome/duração de cada status FICARAM na fachada
(`TroopCombat.BURN_STATUS` etc. é lido de fora).
```

<a id="apply-burn"></a>
## `_apply_burn`

```
Repasse pro módulo de fogo (troop_combat_fire.gd). Nomes mantidos pra
fachada TroopSystem, pros chamadores `ts.combat._apply_burn` /
`ts.combat._apply_attack_burn` (troop_ranged_fire.gd, troop_abilities.gd)
e pros usos internos deste arquivo (_troop_damage_roll chama _extend_burn,
_troops_fight chama os dois ticks, _tick_lich_ember_aura chama _apply_burn).
```

<a id="bloco-3"></a>
## `bloco-3`

```
ignite_only: a aura só ACENDE (não empilha stack nem renova sem
fim) — o Lich prepara o alvo, o resto do time fecha. Reaplica de
leve a cada LICH_EMBER_AURA_REAPPLY pra o fogo não apagar sozinho
enquanto o inimigo continua colado nele.
```

<a id="tick-vampire-blood-bond"></a>
## `_tick_vampire_blood_bond`

```
Vínculo de Sangue do Vampiro (ver "blood_bond_level"/"blood_bond_heal" em
troop_registry.gd): do nível mínimo pra cima, se há aliado ferido no
alcance, o Vampiro sangra "blood_bond_heal" de vida por segundo pra
curá-lo. Guarda o alvo em "blood_bond_ally" (Dictionary por referência) só
pra o desenho do fio (ver _sync_blood_bond em troop_visuals.gd) — a
transferência em si é feita aqui. Some quando não há alvo ou o Vampiro
está fraco demais pra sangrar (1 de vida).
```

<a id="grant-level-beat-shields"></a>
## `_grant_level_beat_shields`

```
Escudo de Pedra do Gnoll (ver "stone_shield_level" em troop_registry.gd) e
qualquer especial futuro com a chave: no início de cada virada, todo grupo
do tipo certo, no nível mínimo pra cima, recebe 1 carga de "shield"
consumível (mesma que o Bastião empresta — absorve 1 golpe inteiro, ver
_apply_armor_defense). Chamado de ArcaneFeintMatch._start_beat.
```

<a id="gain-fury"></a>
## `_refresh_fury` (antes `_gain_fury`)

```
2026-09-25, pedido do usuário ("Muralha: quanto menos vida mais bate!"):
a fúria deixou de contar GOLPES TOMADOS (ficava igual à Penitência dos
Religiosos) e passou a ler a VIDA QUE FALTA. Stacks = vida perdida
proporcional até o teto FURY_MAX_STACKS (6), que chega quando sobra
`full_fury_hp_ratio` da vida (tuning/orc_fury_tuning.tres, 0.25 padrão).
Cheio de vida = zero fúria; curou = a fúria cai junto.

Recalculado depois de todo dano que entrou (_damage_group) e de toda cura
(_heal_group dos dois módulos, volta da runa). Não expira por tempo
(FURY_HOLD_UNTIL). Efeitos por stack continuam os mesmos: dano, respiro
menor, sprite mais rápido, aura e eco.

Efeito colateral: golpe que o escudo do Bastião engole inteiro não tira
vida, então não dá mais fúria (regra antiga dava).

Tropa sem "fury" em game.TROOP_TYPES (todo mundo que não é orc) sai daqui
na primeira linha, sem tocar em buffs.
```

<a id="troop-attack-anim-speed"></a>
## `_troop_attack_anim_speed`

```
Quantas vezes mais rápido o sprite deste grupo se move (1.0 = normal).
Ponto único: o corpo de cena usa isto no speed_scale do AnimatedSprite2D
(ver TroopVisuals._update_troop_visual_node), o desenho de fallback usa no
índice do frame, e a lógica de combate usa pra encurtar o ciclo e
adiantar o frame de impacto na mesma proporção. Se um dia divergirem, o
dano sai fora da animação.
```

<a id="apply-acid"></a>
## `_apply_acid`

```
Aplica "corroido" por 3s. Enquanto durar, o alvo recebe 20% a mais de dano
de qualquer fonte. Reaplicar renova o prazo; não há stacks nem dano próprio.
Escudo consumível e armadura continuam funcionando normalmente.
```

<a id="strip-shield-buff"></a>
## `_strip_shield_buff`

```
Removido em 2026-10-01. A corrosão não altera escudos ou armadura.
```

<a id="apply-melee-acid"></a>
## `_apply_melee_acid`

```
A corrosão do golpe corpo a corpo da Slime Elite. Aplica o mesmo status de
3s depois do dano, então quem morreu na estocada não recebe o efeito.
```
