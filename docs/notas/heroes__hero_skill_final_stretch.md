# Notas de `scripts/heroes/hero_skill_final_stretch.gd`

<a id="cabecalho"></a>
## `cabecalho`

2026-10-01. Ele: "da pra por uma trava inteligente nessa skill? quando a última tropa spawnada
naturalmente chegar a 1 grid do core não dá mais pra usar a skill? e volta normal turno seguinte?
nós já tínhamos isso com o interromper". O `interrupt_final_stretch.gd` saiu junto com o ROMPER;
esta é a mesma ideia, nova, só pro CHAMADO do Zarak.

Por quê: a virada só fecha quando a última tropa cai ou pontua. Um CHAMADO no fim solta 1 tropa
na borda de quem chamou, que atravessa o campo sozinha (~12 s) e segura a virada.

A REGRA: quando TODA tropa da leva normal viva está a até `call_final_stretch_cells` (1.0) da
linha de chegada (`TroopPathing._score_goal_x`), o CHAMADO fecha pros DOIS até a próxima virada.
Sem leva normal viva também fecha (o campo já está só no rabo). Uma vez fechado, não reabre na
mesma virada. Clique dado antes de fechar segue valendo (a trava mora em `HeroSkills.can_use`, que
só é perguntado no toque; a bola de fogo já no ar cai normal).

Quem NÃO conta: herói em campo (`hero_lane_team`) e tropa nascida do CHAMADO (`skill_call`,
carimbada na fila em `hero_skill_call._land_bolts` e passada pra tropa em `troop_spawn`). Fila de
nascimento da leva normal ou efeito de fim de turno pendente = ainda não é reta final.

FPS: varre `game.troops` a cada 0,5 s de JOGO, sai na primeira tropa longe; depois de fechar nem
isso. Só o host varre; `hsfs_beat` vai no retrato (net_match, junto do combat_phase).

Só CHAMADO (os outros quatro não soltam tropa). `call_final_stretch_cells = 0` desliga.
A trava da IA (rituals__ai_hero_skill.md#chamado-trava) continua por cima. Sem teste rodando.
