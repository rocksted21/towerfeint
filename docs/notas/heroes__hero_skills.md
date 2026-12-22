# Notas de `scripts/heroes/hero_skills.gd`

## Alvos perto dos núcleos (2026-10-05)

`in_target_grid` é uma consulta pura compartilhada por `eligible`, Encanto e IA.
A margem `target_core_exclusion_cells` é de 2 grids, inclusive, medidos no eixo
da marcha a partir da linha real de impacto do núcleo (`_score_goal_x`).
Velara, Lumali e Gorlas bloqueiam alvos perto dos dois núcleos. Casca da Mykora,
Mártir do Vossan e Escudo Real do Aldran bloqueiam apenas perto do núcleo rival,
preservando a defesa em casa. A trava vale na seleção e na chegada/retarget;
sem alvo permitido, o módulo recusa antes da cobrança de mana. O CHAMADO do
Zarak mira uma torre e mantém sua própria trava de reta final.
A margem anterior do Encanto no spawn (3 grids) continua valendo.

<a id="cabecalho"></a>
## `cabecalho`

2026-09-27. Ele: "tem que mudar tudo... os heróis só atacam tropas no ULTIMATE... as skills
têm que ser suporte ou outra coisa". Escolhido: Gorlas TAMBOR (já existia), Velara ENCANTO,
Zarak PORTAL — trocado no mesmo dia pelo CHAMADO (o portal deixava o núcleo sem defesa). Slime: IMITAR recusado ("sem utilidade");
Lumali ganhou FUSÃO ("mais fusão", ver heroes__hero_skill_fuse.md). "Todas têm que ter um efeito visual mostrando o que
está acontecendo... deixa meio no jeito os movimentos, depois eu faço no PixelLab".

- Um botão só (hero_skill_button.gd). `BY_HERO` escolhe o módulo pelo herói do time.
- O que os três dividem mora aqui: `send()` (o herói desce do platô DIRETO até o ponto da
  skill, duração pela distância, teto `skill_walk_in_max_seconds`, velocidade
  `skill_hero_speed_mult`), `follow_limit()` (TroopMovement prende o passo dele no ponto que
  a skill manda), `walking()` (pose pelo x real) e `KEY_CAST` (pose de conjurar = golpe no
  lugar, até existir folha própria).
- A tropa-herói carrega `hero_skill` = "drum"/"charm"/"call"/"fuse": é o teste único de "não briga,
  não pontua, não segura a virada" (HeroMaestro.passes_by, HeroLaneUnit.holds_turn/scores_on_core).
- Rede: cliente pede `hero_skill`, host decide. Todo estado das skills viaja na tropa-herói.

Módulos: `hero_skill_march.gd` (tambor), `hero_skill_charm.gd` (encanto), `hero_skill_call.gd`
(chamado), `hero_skill_fuse.gd` (fusão). Vossan (`religiosos`): `hero_skill_martyr.gd` (mártir, 2026-09-30). Números: `tuning/hero_skill_tuning.tres`. Backup: `../backups/skills-encanto-portal-2026-09-27/`.

**Armadilha (vista na bancada):** módulo de skill NÃO pode citar classe de tropa pesada
(`TroopBandDodge` e cia.) — fecha ciclo de dependência (troop_movement preload daqui) e a
abertura do jogo cospe "Failed to compile depended scripts" em cascata até
`progression_result_panel.gd`. Use `load()` em tempo de execução.

**`call` é método de todo Object** — a variável do módulo do CHAMADO se chama `summon`
(`var call` não compila).

<a id="volta-andando"></a>
## A volta pra base andando, não teleportada (2026-09-28)

Achado testando o CHAMADO, mas é dos QUATRO: `finish()` chamava `HeroLaneUnit.retire()` na
hora — some da faixa e reaparece na base, sem passo nenhum. Zarak, Velara e Gorlas mostravam
o mesmo salto; a Lumali parecia pior porque o `_update_lane` dela já mexe a posição em tempo
real, então o corte ficava mais visível.

Fluxo novo: `finish()` NÃO chama mais `retire()` direto. Ele carimba a tropa-herói com
`hero_skill_returning` + uma origem/destino (fileira absoluta de `_troop_visual_row`, coluna e
fileira da casa por `HeroMotion.home_cell`) e um `hero_skill_return_duration` pela distância
(mesma conta do `send()`, com `TROOP_SPEED`). `HeroSkills._advance_returns()`, chamado todo
quadro em `tick()`, interpola `troop.x`/`troop.lane` até chegar e SÓ ENTÃO chama
`HeroLaneUnit.retire()` — a troca pra renderização de herói de tabuleiro (`HeroMotion.draw_pos`)
acontece com a tropa já quase em cima da casa, sem teleporte perceptível.

Continua sendo uma tropa (`hero_skill` não é apagado até o retire final), então a imunidade de
combate (`troop_reach.gd#direct-troop-combat` + `TroopPairing._eligible` + `TroopBandDodge.active`)
segue valendo durante a volta, e `_is_marching`/`_drive_pose` já pegam sozinhos o modo "walk"
(o `hero_skill_cast` foi apagado, então nem `mode=="skill"` nem a pose de conjurar entram — vira
o `_is_marching` normal lendo x/fileira mudando).

**Pegadinha resolvida:** com a tropa-herói ainda viva durante a caminhada, cada módulo de skill
(`hero_skill_call.gd` etc.) continua rodando o próprio `_step()`, cai no `_` (fase vazia) e chama
`hub.finish(team)` de NOVO todo quadro. Sem guarda, isso reiniciava `hero_skill_return_started`
a cada quadro e o `t` da interpolação nunca passava de 0 — ele ficava preso no lugar. `finish()`
agora é idempotente: se `hero_skill_returning` já é true, não faz nada.

Cliente não roda `_advance_returns` (posição chega pelo retrato, igual a `intro_walk_*`).

**Moonwalk (mesmo dia, achado depois):** com a tropa-herói viva durante a volta, o `flip_h` de
`HeroLaneUnit._drive_pose` continuava fixo por TIME (`team == "blue"`, a mesma regra de quem
marcha pra frente) — ele andava pra CASA, sentido contrário, com a folha de andar tocando pro
lado errado (parecia moonwalk). Corrigido junto do `HeroLooter.is_returning` (que já invertia
pelo mesmo motivo, na volta do SAQUE): `troop.get("hero_skill_returning")` também inverte o
`side_flip`. Cada volta também limpa o carimbo/estado próprio da skill ANTES de `hub.finish`
(`hero_skill_call.gd` apaga `call_cell`, `hero_skill_march.gd` apaga `hero_drummer`) — sem isso
o anel/aura da skill ficava grudado nele até chegar em casa, mesmo com `_phase`/`_target`
zerados.

<a id="volta-sem-trilho"></a>
### A volta fora do trilho da lane (2026-09-30)

Relato dele: "Velara, a volta pra base está teleportando pra trás e depois volta ao normal";
"Zarak volta andando de lado"; "a Lumali está perfeita, dá pra se basear nela?".

Causa: `finish()` grava a volta em fileira ABSOLUTA (`lane` = fileira de desenho, `wide_offset`
= 0), mas a tropa-herói seguia passando pelo laço inteiro de `TroopMovement._move_troops`. Quando
a fileira caía em [FIELD_LANE, FIELD_LANE+1) (`int(lane) == FIELD_LANE`), `_troop_visual_row`
voltava a somar `wide_offset * FIELD_SPAN` — e a TRAVA DE FAIXA (`TroopBandLock.apply`) e a DERIVA
(`TroopPathing._drift_inside_wide_lane`) empurravam esse `wide_offset` de volta pra faixa-casa
dele. Resultado: o corpo pulava até ~2 fileiras pra trás (faixa sul), andava "de lado" preso
nessa altura e voltava ao lugar quando a fileira saía de novo da lane. A Lumali escapava porque
a FUSÃO já era isenta das duas (`hero_skill == "fuse"` em `locks()` e na deriva).

Conserto: quem está com `hero_skill_returning` sai do laço de movimento logo no começo, igual aos
`outro` (caverna, sucção): só `_advance_returns` mexe em x/fileira, em linha reta, como na descida
(`walking_in`, que também não lê `wide_offset`). Vale pros quatro; a Lumali não muda. Backup:
`../backups/skill-volta-e-tambor-2026-09-30/`. Não conferido rodando.

<a id="mana"></a>
## Skill paga em MANA (2026-09-29)

`hero_mana_tuning.skill_cost` (3) > 0: `cooldown()` devolve 0 (botão, IA e casa leem daqui),
`can_use` recusa sem mana ("Sem mana pra SKILL.") e `use` cobra DEPOIS do módulo aceitar
(a Fusão sem par, por exemplo, recusa sem gastar). Ver `match__hero_mana.md#precos`.
