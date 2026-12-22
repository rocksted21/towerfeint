# Registro histórico — CAPATAZ (removido em 2026-10-01)

O CAPATAZ foi removido do jogo e da janela BUILDS a pedido do usuário porque
o jogo mudou. O modo não pode mais ser equipado nem ativado; suas notas abaixo
ficam apenas como histórico do desenho anterior.

<a id="cabecalho"></a>
## `cabecalho`

O CAPATAZ é o terceiro item de SKINS > ULTIMATE e o único que **não põe o
herói em campo**: o card roda e a obra em canalização fecha na hora.

Ele quase não existiu. A ideia (minha) era "o herói vai até uma zona sua e
termina a obra", e o usuário viu o buraco na hora: *"perde o core do jogo, que
é poder interromper"*. Um botão que fecha ritual na hora mata o blefe — e o
blefe é o jogo. A correção foi dele: *"isso seria legal se só puder ativar
quando o oponente não tiver nenhum interromper"*.

Essa frase é o item inteiro. Ver [`#trava`](#trava).

### A troca

| ganha | paga |
| --- | --- |
| a obra fecha na hora — a virada inteira de canalização vira um clique | o herói **não entra em campo**: sem corpo, sem briga, sem chegada no núcleo |
| | só funciona na janela que o RIVAL abriu (ele sem cargas) |

<a id="trava"></a>
## `available`

Duas condições, as duas **visíveis na tela**, o que importa: o jogador vê o
ultimate destravar no instante em que o rival gasta a última carga.

1. Ter obra em canalização (`RitualSystem._project`).
2. O rival em 0 cargas de interromper (`InterruptCharges.charges`).

Sem blefe possível do outro lado, não há blefe a matar: o item vira uma
janela de oportunidade que o próprio adversário abriu. É por isso que
`requires_enemy_dry` existe ligado e não deve ser desligado fora de teste —
desligado, o item vira "pule o blefe quando quiser", que é exatamente o que o
usuário recusou.

O HINO fica de fora (`skip_anthem`): ele tem tempo próprio
(`HeroAnthemTuning.hold_beats`) e não é obra.

<a id="run"></a>
## `run`

Fecha pelo caminho normal do fim de ritual: copia o projeto, carimba
`progress = PROJECT_TICKS` e chama `RitualProgress._complete_project`, que é
quem constrói, limpa o projeto e toca o som. Nenhuma construção nova é escrita
aqui — o que muda é só QUANDO ela termina. Mesmo padrão de
`RitualProgress._resolve_instant_order`.

<a id="tuning"></a>
## `tuning`

`res://tuning/hero_foreman_tuning.tres`, carregado na primeira leitura em vez
de `preload` (ver `heroes__hero_maestro.md#tuning`).


## `leva-na-hora` — a tropa nasce junto com a obra (2026-09-26)

Pedido do usuário: o CAPATAZ termina a construção ou o upgrade na hora **e a
tropa nasce**. Como o ultimate só roda no combate, a leva da virada já saiu;
sem isto a torre recém-fechada ficava muda até a próxima virada. `run` chama
`_spawn_tower_reinforcements([target])` só pra essa célula — o mesmo atalho de
`BeatCycle._spawn_initial_tower_reinforcement` — e drena a fila com delta 0.
No UPGRADE isto é uma leva EXTRA da torre nesta virada (a normal já saiu no
nível antigo). JUNTAR segurando a leva zera isto também (WaveHold). Desliga em
`spawns_troops`. Nunca visto rodando — só parse.
