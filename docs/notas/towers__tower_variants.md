# Notas de `scripts/towers/tower_variants.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
tower_variants.gd — lógica das variantes A/B de torre (nasceu só com MURALHA/
PÓLVORA no melee_base, ver TowerStats.TOWER_VARIANTS e a memória
project_arcane_feint_tower_variants_2026_08_30). Tirado de tower_system.gd
e de troop_movement.gd em 2026-08-31 — só reorganização, nenhum
comportamento mudou.

Mesmo padrão de tower_support.gd: `core` é a referência de volta pro
TowerSystem (a fachada) e `game` é a referência de volta pro Node2D da
partida. Chamadas a algo que ficou no core (`_tower_slot`,
`_tower_slot_label`, `_close_tower_menu`, `_start_tower_build`) levam
`core.`; chamadas a funções deste próprio arquivo continuam diretas.

Quem chama `game.tower_system._tower_variant_key(...)` / `._tower_variant_
stats(...)` etc de fora (match, match_renderer, MatchUI) não vê este
arquivo — tower_system.gd guarda um repasse de 1 linha pra cada uma.

2026-09-04: a ESCOLHA da variante saiu daqui. O flyout que abria ao lado do
dock a cada construção virou a seção TORRES da janela de loadout (ver
scripts/ui/hero_select/tower_loadout_row.gd) e o "virar variante" do upgrade
foi removido — dentro da partida a variante só é LIDA, nunca escolhida.
Sobrou aqui a consulta (`_tower_variant_key/_stats/_target_mode/_label`) e a
aplicação dos mods no reforço (`_apply_variant_mods`).

`_apply_variant_mods` é STATIC (só mexe no dicionário da tropa, não toca
`game` nem `core`) — troop_movement.gd chama `TowerVariants._apply_
variant_mods(...)` direto pelo class_name, igual já faz com
`TowerSupport._armor_buff_total`.
```

<a id="tower-variant-key"></a>
## `_tower_variant_key`

```
Rótulo curto "MURALHA"/"PÓLVORA"… da variante que ESTA torre escolheu. ""
se o arquétipo não tem variantes OU se ninguém escolheu (IA, tutorial,
torre neutra, evento de mapa) — nesse caso o reforço nasce igual ao de
antes do sistema existir. TOWER_VARIANT_DEFAULT é outra coisa e não entra
aqui: ele é o fallback de SPAWN (ver ritual_system), pra torre que nasce sem
ninguém ter escolhido nada — a inicial de (5,2), a da IA, a de evento.
```

<a id="apply-variant-mods"></a>
## `_apply_variant_mods`

```
Aplica a variante A/B da torre (ver TowerStats.TOWER_VARIANTS) no reforço
recém-nascido. `mods` é a própria entrada da variante + "key". Vazio =
torre sem variante, nada muda.
 - hp_scale: multiplica os membros JÁ (a barra nasce cheia) e fica
   guardado em variant_hp_scale pra TroopCombat._troop_max_hp bater.
 - move_speed_scale: MULTIPLICA o move_speed_scale que _make_troop já
   sorteou (o respiro de marcha ±8%), nunca sobrescreve.
 - behavior: só guardado por ora ("screen"/"rush") — o pathing entra num
   segundo passo.
```

<a id="attack-mult"></a>
## `attack_mult`

```
Eixos das outras 3 torres (GUME/ESCOLTA, CERTEIRO/RAJADA, FORTALEZA/AVANÇO,
ver TowerStats.TOWER_VARIANTS). Cada um vira uma chave `variant_*` no
dict da tropa; a leitura é 1 linha em TroopCombat / TroopMovement.
 - attack_mult:          × no dano do golpe (TroopCombat._troop_damage_roll)
 - attack_interval_mult: × no ciclo de ataque (TroopCombat._troop_attack_cycle) — <1 = mais rápido
 - range_mult:           × no alcance de ataque (TroopCombat._troop_range)
 - core_damage_bonus:    + no dano de núcleo (TroopMovement, ao encostar no núcleo)
```

<a id="lifesteal"></a>
## `lifesteal`

```
lifesteal: cura o próprio atacante em cima do dano que ele causa (mesma
fórmula do suga-vida do Vampiro, ver TroopCombat._lifesteal_heal_amount)
— 2026-09-02, ESCOLTA (melee_especial) trocou HP+70% (redundante com a
MURALHA do Bastião) por sustain de verdade.
```

<a id="bloco-6"></a>
## `bloco-6`

```
2a leva de variantes (2026-09-02): MORTEIRO/CISAO reaproveitam
habilidade que ja existia no registry por TIPO de tropa ("splash",
"goo_*", "split_on_death"), so que agora por-INSTANCIA — mesmo padrao do
"death_blast_*" da POLVORA logo acima. O site que le cada habilidade
ganhou um fallback `stats.get(k, troop.get(k))`, nada mais.
```

<a id="bloco-7"></a>
## `bloco-7`

```
"target_mode" da variante: a tropa cuspida pode mirar por outra regra
que nao a do arquetipo (ver TroopCombat._attack_target_index). So
guarda a string; quem decide a mira e o combate.

A dona disso era a ATOLEIRO ("farthest": mirava o inimigo mais LONGE
do alcance). Ela saiu em 2026-09-18 e hoje so o CERTEIRO usa o
encaixe, com "threat". O caminho do "farthest" continua de pe em
TroopTargeting, sem dono no catalogo.
```

