# Notas de `scripts/troops/skeleton_reanimate_tuning.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
skeleton_reanimate_tuning.gd — números da Reanimação dos Ossos Amaldiçoados
(ver skeleton_reanimate.gd), num Resource editável pelo Inspector em vez de
const espalhada pelo script (regra do projeto: valor de tuning vira .tres —
mesmo padrão de TroopVisualTuning / ComebackLaneTuning).
Instância padrão em res://tuning/skeleton_reanimate_tuning.tres, carregada
via load() em SkeletonReanimate._init.

A MARCA DA CASA do melee_base do Infernal (2026-09-03, pedido do usuário:
"quero que o esqueleto tenha comportamento de esqueleto"): ao morrer, o
Osso tem CHANCE de não ficar no chão — o cadáver segura ali parado
(rise_delay) e então se reergue tocando a animação de morte DE TRÁS PRA
FRENTE (reusa a máquina "reviving" que o Chamado dos Mortos do Vampiro já
usa, ver TroopMovement._spawn_reviving_troop / troop_visuals.gd), anda de
volta pra linha e volta a lutar. Só UMA vez por corpo (flag "reanimated"
no dicionário da tropa) — o que já voltou fica no chão de vez.
```

<a id="bloco-2"></a>
## `bloco-2`

```
Chance (0..1) de um Osso Amaldiçoado comum se reerguer ao morrer.
< 1 de propósito: melee_base não pode virar parede que trava a marcha
(ver comentário de TROOP_TYPES em troop_registry.gd) — a volta é um
bônus de atrito, não imortalidade.
```

<a id="bloco-3"></a>
## `bloco-3`

```
A partir deste visual_level o Osso é o REI ESQUELETO (coroa) e usa
king_revive_chance no lugar da comum. O nível 3 do melee_base do Infernal
já existe na leva da torre nível 3 (ver TOWER_PULSE_BATCH em
tower_system.gd).
```

<a id="bloco-4"></a>
## `bloco-4`

```
Segundos que o cadáver fica caído ANTES de começar a se reerguer — é o
"corpo parado ali sem sumir" que avisa ao jogador que aquele vai voltar.
Segura o corpo além do TROOP_DEATH_HOLD normal reusando "min_hold" (o
mesmo campo do entulho da variante Bastião, ver TroopMovement._queue_troop_death).
```

<a id="bloco-5"></a>
## `bloco-5`

```
SACUDIDA do cadáver durante o rise_delay (ver MatchRenderer._draw_fallen_troop):
o corpinho morto treme pra esquerda e pra direita, com a amplitude subindo
conforme a hora de reerguer se aproxima — o sinal visual de que "isto é uma
skill acontecendo", não uma tropa qualquer no chão.
Amplitude MÁXIMA do tremor, em pixels (no fim do rise_delay).
```
