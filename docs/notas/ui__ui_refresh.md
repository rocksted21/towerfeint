# Notas de `scripts/ui/ui_refresh.gd` e `ui_refresh_tuning.gd`

<a id="cabecalho"></a>
## `cabecalho` — redesenho do HUD em cadência (2026-09-17)

─── POR QUE ───
Perfilador do Godot no LG G6 pelo cabo, campo VAZIO (0-3 tropas), 95 quadros
com a sonda desligada — script = ~11 ms/quadro, quase tudo HUD:

    HeroNameplateLayer._draw_content   3,9 ms/quadro  (2 placas; texto por glifo + faixa + pinos)
    MatchUIHud._update_ui              5,8 ms/quadro  (reveste todo botão do dock)
    CombatCallPlaque._draw             3,3 ms/quadro  (só durante a aula)
    MatchRenderer.draw_everything      2,2 ms/quadro

Nada disso muda 60x por segundo. Tudo redesenhava todo quadro.

─── O QUE É ───
`UiRefresh.due()`: portão de cadência por relógio de PAREDE (com
`Engine.time_scale = 0` o delta é zero, ver [[feedback_frozen_block_wall_clock]]).
`hz` mora em `tuning/ui_refresh_tuning.tres` (20 Hz). **0 = todo quadro** —
é o knob de revert.

Quem usa:
- `hero_nameplate_layer.gd` — `_process` continua por quadro (heat/fold/modo);
  só o `queue_redraw()` espera.
- `combat_call_plaque.gd` — idem; o fade (`_amount`) continua por quadro.
- `match_ui_hud.gd` — ver #dock.

<a id="dock"></a>
## `dock` — o revestimento do dock

`_update_ui` ficou com a LÓGICA por quadro (turn_phase.tick, coach, evento,
vinheta, barra do turno, CoachGate, cancelar agendada, mira por toque). O
revestimento (texto de custo, modulate, disabled dos botões, JUNTAR, skill,
emote) foi pra `_refresh_dock()`, que roda:
- em cadência (`hz`), OU
- NA HORA quando a chave muda: game_over, leilão aberto, selected_action,
  pending_tower_slot, phase_locked, can_interrupt, buffered_action — é o que
  trava ou arma botão, então nunca fica um botão clicável 50 ms a mais por
  causa da cadência ([[feedback_clique_extra_e_bug]]), OU
- enquanto a onda de religamento (`DockRelightLayer._running`) anima o modulate.

`CoachGate.apply` continua rodando DEPOIS, todo quadro — ele só escreve
`disabled`, idempotente.

─── SE ALGO FICAR "PRESO" ───
Botão com texto/cor velho por mais de 50 ms = falta uma entrada na chave.
Ponha o campo na `dock_key` em vez de baixar o `hz`.
