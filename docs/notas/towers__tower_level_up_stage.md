# tower_level_up_stage.gd — palco do LEVEL UP da Forja

## cabecalho

Pedido do usuário 2026-09-24: "aviso de level up da torre neutra! não estou
vendo isso!! [...] ele está dividindo espaço junto com conclusão de torre
criada ou evoluída... ele tem que ter o espaço dele! de 2 segundos, tudo fica
pausado preto e branco, menos a torre, e aparece o modal de lvl up".

O que estava errado:
- A Forja sobe em `_tick_arcane_events`, no topo do `start_beat`, e no MESMO
  frame o `conclude_beat` fechava as obras (torre nascendo/evoluindo, onda,
  som de sucesso, fala do herói). Tudo por cima do aviso.
- O P&B do level up começava em 0 (mix = zoom_t, e zoom_t era 0 pro level up)
  e depois piscava 1.0/0.2 — quase não se via.
- Congelamento com rampa de câmera lenta, não parada seca.
- Cartão pequeno (20px) subindo e sumindo.

O que ficou:
- `BeatCycle.start_beat` para logo depois de `_tick_arcane_events` se o palco
  abriu (`_level_up_hold`), e o `match_loop` chama `resume_after_level_up`
  no descongelamento. A conclusão inteira (relíquia, ordens, obras, janela)
  roda depois, no espaço dela.
- `RitualFreeze.update_freeze`: `tower_level_up` para seco (time_scale 0),
  igual `dash`/`tower_rise`.
- Véu: P&B cheio o palco inteiro, rampa curta (`veil_fade_seconds`), sem
  zoom, sem pisca. A Forja sobe acima do véu (z absoluto 4) e fica colorida
  inteira — sem círculo de holofote.
- Modal: "LEVEL UP!" 34px + "FORJA NIVEL N" 22px (px de tela), plim por
  transform, EMBAIXO do pé da torre (2ª passada: em cima cobria a Forja) e
  preso na tela. to_upper ANTES do fold_accents (senão o "Í" vira tofu).
- O cartaz "TURNO NN" (MatchBeatFlight) espera o palco acabar.
- Fora do palco a Forja mora em z absoluto -3 (TowerNodes.NEUTRAL_TOWER_Z),
  abaixo dos projéteis (-2). Efeito colateral: tropa (-1) passando por ela
  fica sempre na frente.

Conferido com foto em clone isolado (2026-09-24): Forja colorida no P&B,
modal embaixo, sem cartaz de turno junto, cores voltam no fim.
- Números em `res://tuning/tower_level_up_tuning.tres`.

Online: `freeze_kind`, `freeze_focus` e `floating_alerts` já vão no retrato,
então o cliente desenha véu, torre levantada e modal sozinho. Não testado em 2
máquinas.

## pisca

PISCA DO LEVEL UP (2026-09-25, pedido do usuário: "quando a torre neutra upar
de lvl sozinha ela deve PISCAR, ainda mais quando não tá capturada").

- `TowerLevelUpStage.sync_tower_blink`, chamada por quadro no véu
  (`MatchUIEventVeil`, roda mesmo com o mundo parado) e no fim de
  `TowerNodes._update_disabled_tower_fx` (no cliente online ela roda depois
  do véu; chamando de novo ali o pisca ganha do chamariz e do apagão).
- Sem dono (cinza `NEUTRAL_FLAG_GRAY`): acende em `Color.WHITE` = a cor da
  própria arte. Capturada (já branca): estoura em `blink_flash_color` (>1).
- Onda QUADRADA (aceso/apagado seco), uma piscada a cada
  `blink_period_seconds` (0,2s), começando `blink_delay_seconds` depois do
  palco abrir e indo até o palco acabar. Aí grava `base_modulate` de volta;
  apagão/chamariz reescrevem o deles no quadro seguinte.
- 2ª passada (2026-09-25, "ficou bom"): palco 2s → 3s (`freeze_seconds`) e
  pisca 2x mais rápido (era 4 × 0,4s) durando o time stop inteiro.
- Relógio de parede (`elapsed`), porque `Engine.time_scale` é zero no palco.
