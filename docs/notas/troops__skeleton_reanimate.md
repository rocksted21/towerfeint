# Notas de `scripts/troops/skeleton_reanimate.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
skeleton_reanimate.gd — Reanimação dos Ossos Amaldiçoados (melee_base do
Infernal). Módulo próprio pendurado em TroopAbilities (ver
troop_abilities.gd/_init e o encaminhamento ts._reanimate_dying_troop),
no mesmo naipe da Divisão do Slime (_split_dying_troop) e do estouro do
Diabrete (_explode_dying_troop): chamado de TroopCombatDamage._damage_group
no instante em que um corpo chega a 0.

Como o PELOTÃO está desligado (TroopCombat._can_join_groups devolve false —
cada tropa é um grupo de 1 corpo pra sempre), "o grupo perdeu um membro"
aqui é sempre "o grupo morreu". Então:
 1. o cadáver (fallen_troop) fica segurado no chão por rise_delay,
    SACUDINDO pra esquerda/direita (ver MatchRenderer._draw_fallen_troop) —
    o sinal de "isto é uma skill acontecendo";
 2. no fim do rise_delay nasce um grupo NOVO de 1 corpo na posição EXATA
    do cadáver, com "reanimated" = true (só volta uma vez) e meia vida,
    em estado "reanim": parado no lugar tocando a morte de trás pra
    frente (troop_visuals.gd), depois volta a lutar SEM andar pra lugar
    nenhum (diferente do "reviving" do Vampiro, que marcha pra dentro).

Números todos em res://tuning/skeleton_reanimate_tuning.tres (Inspector),
nunca const aqui — mesmo padrão de TroopVisualTuning / ComebackLaneTuning.
```

<a id="try-reanimate"></a>
## `try_reanimate`

```
Chamado de TroopCombatDamage._damage_group, logo depois de _split_dying_troop,
no ponto em que o corpo chegou a 0. `troop` é o grupo que acabou de morrer.
Faz a foto do que interessa AGORA (o chamador reatribui troop["members"]
logo em seguida) e agenda o corpo de verdade pro frame seguinte — nunca
mexe em game.troops no meio do laço de membros do chamador.
```

<a id="bloco-3"></a>
## `bloco-3`

```
Segura o cadáver no chão até ele se reerguer — reusa "min_hold" (o campo
que o entulho da variante Bastião já usa, ver TroopMovement._queue_troop_death
e o laço de fallen_troops em ArcaneFeintMatch). +0.1 de folga pra o
cadáver nunca sumir um frame antes do reerguido ser desenhado no lugar.
"reanim_shake_started"/"reanim_shake_until": janela do tremor pré-revive
(ver MatchRenderer._draw_fallen_troop) — a amplitude sobe conforme
_until se aproxima.
```

<a id="rise"></a>
## `_rise`

Reanimação na reta final (2026-10-03): os HitBoxes dos núcleos ficam além
da grade. O corpo deve conservar o `x` do cadáver, `entered_board` e
`home_band` originais. Limitar o `x` a `0..COLS` e recalcular a entrada no
tabuleiro fazia um esqueleto que já havia atravessado o campo reviver como
se ainda não tivesse entrado. Ele marchava para fora sem pontuar, impedindo
o campo de limpar e sobrevivendo até à passagem forçada para o turno seguinte.
O teste `tests/skeleton_reanimate_runtime_probe.tscn` cobre as duas bordas,
a reanimação pendente e a continuação depois de forçar o turno.

```
Frame seguinte: põe o Osso de volta em campo na posição EXATA em que morreu,
meia vida, em estado "reanim" — parado no lugar tocando a morte ao
contrário (troop_visuals.gd trata "reanim" igual a "reviving" pro
play_backwards). Ao contrário do "reviving" do Vampiro, NÃO marcha pra
lugar nenhum: TroopMovement._move_troops só espera a animação e limpa o
"intro". Sem intro_target_lane / intro_walk_duration de propósito.
```

<a id="bloco-5"></a>
## `bloco-5`

```
Posição EXATA do cadáver: lane id + wide_offset intactos, sem sorteio.
_troop_visual_row NÃO trata "reanim" como intro (só "reviving"/"walking_in"),
então ele já desenha em lane + wide_offset*span, igual a tropa comum —
sem pulo vertical quando o intro acabar.
```

<a id="rune-core"></a>
## `_fell_in_enemy_rune_core_reach` — sem reerguer perto do Núcleo (2026-09-17)

Relato do usuário: o Núcleo de Runas *"puxou um inimigo morto pra ela e
reverteu pra minha tropa, ok! mas logo em seguida ela spawnou um outro tropa
inimiga... só pode spawnar inimigo dela se ela puxou esse inimigo!"*. Era um
Osso Amaldiçoado do OUTRO time reanimando onde caiu — no alcance do Núcleo,
que foi quem o matou — e o levantar do chão ao lado da torre lia como "a torre
pariu um inimigo".

Regra: corpo que cai no alcance de um Núcleo de Runas inimigo (especial do
Infernal, vivo, ligado e não capturado) não sorteia reanimação. Perto do
Núcleo, a única coisa que nasce é o que o tentáculo puxou. Laço só na lista
de torres, uma vez por morte de esqueleto — nada por quadro.
