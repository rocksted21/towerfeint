# Notas de `scripts/troops/troop_system.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
troop_system.gd — FACHADA da lógica de tropas/combate (2026-08-22: o
arquivo original tinha passado de 1900 linhas, principalmente por causa
das 3 skills do Lich e das unidades especiais consumindo cada vez mais
texto — pedido do usuário pra dividir por responsabilidade, não por
unidade). O bloco inteiro veio originalmente de arcane_feint_match.gd
(refactor de 2026-08-21).

O código de verdade agora mora em 4 módulos, cada um um RefCounted próprio
que recebe `game` (a partida) e `ts` (esta fachada, pra chamar de volta
entre módulos):
  - troop_movement.gd  (TroopMovement)  — nascer, marchar, fundir, morrer
  - troop_combat.gd    (TroopCombat)    — quem luta com quem, dano, buffs
  - troop_abilities.gd (TroopAbilities) — Lich (3 skills), Beholder, Cobra
                                           do Vampiro, splash do Gnoll
  - troop_visuals.gd   (TroopVisuals)   — posição/animação/frame na tela

Este arquivo só REPASSA cada chamada pro módulo dono — quem já chamava
`troop_system.<nome>(...)` de fora (arcane_feint_match.gd, tower_system.gd,
ritual_system.gd, ~60 pontos de chamada no total) continua funcionando sem
mudar uma linha. Pra saber ONDE editar de verdade um comportamento, ver o
arquivo do módulo correspondente acima — os comentários de contexto de
cada função moraram junto com ela.
```

<a id="hero-buff-value"></a>
## `_hero_buff_value`

```
Célula de atributo carregada pelo herói (ver combat._hero_buff_value,
GAME_DESIGN.md §9.2.1) — exposto aqui pra tower_support.gd poder somar o
bônus da célula no total mostrado no menu da torre (badges de DEF/Dano
Total precisam bater com o que a tropa realmente recebe em combate).
```

<a id="fury-stacks"></a>
## `_fury_stacks`

```
Único ponto chamado de FORA de troops/ (tower_system.gd, ver
_tower_support_fire) — o resto do ciclo de buff de arma (aplicar/limpar/
destacar) só é usado dentro de troop_combat.gd, então não precisou de
repasse aqui.
Stacks de fúria do grupo (0 se não estiver furioso, ver
TroopCombat._fury_stacks).
```

<a id="fire-lich-book-spell"></a>
## `_fire_lich_book_spell`

```
_lich_missile_target_index/_fire_lich_missile_hit/_apply_lich_knockback/
_launch_lich_missile_knockback/_attach_lich_missile_to_target/
_free_stuck_missile — removidos 2026-08-27 junto com a reescrita do
Tornado pra piercing (era "1 alvo só" com empurrão/congelamento de gelo;
agora atravessa a lane acertando todo mundo no caminho, ver
_apply_lich_missile_hit em troop_abilities.gd). Nada fora de
troop_abilities.gd chamava estes
encaminhamentos (ts._...) — só troop_abilities.gd chamava a si mesmo
direto, sem passar por `ts.` — por isso sumiram sem deixar buraco.
```

<a id="hunter-is-recovering"></a>
## `_hunter_is_recovering`

```
Caçador Orc voltando da investida pro lugar de origem (ver
TroopVisuals._hunter_charge_phase/_hunter_is_recovering) — usado só pra
escolher a animação (_update_troop_visual_node troca pra "walk" nesse
trecho, pedido do usuário 2026-09-04: "anda pra trás com a animação, em
vez de moonwalk").
```
