# gear_turn_plate.gd — engrenagem + virada no canto

## cabecalho

2026-09-29, pedido dele (print "ganhamos espaço!!!!", depois que os ícones de custo
saíram do painel de mana): o contador de turno "faz parte da engrenagem", no canto de
cima à esquerda, em cima do ouro do P1, do mesmo tamanho dela; o 2x (⚡) vai pro canto
de cima à direita, em cima do ouro do P2; o relógio fica no meio do topo. Os núcleos
desceram 8 px de mundo junto (`CoreGateTuning.core_raise` 25 → 17; a placa VIDA segue
o núcleo sozinha).

- Placa no estilo do painel de ouro (`side_resources_hud_tuning`: fundo, borda,
  `edge_margin`, `panel_width`), altura `corner_height` (52), topo `corner_top` (4).
  Metade esquerda = a engrenagem (o botão de verdade, 40×40, movido pra cá); metade
  direita = compartimento dourado do mesmo tamanho com o número (`corner_turn_size`).
- O número some enquanto o "TURNO 03" voa (`MatchBeatFlight`) e o voo pousa aqui:
  `MatchClockDock.turn_badge` aponta pra placa e repassa `beat_slot_global` /
  `beat_font_size` (o voo não mudou).
- A caixa do relógio perde a cápsula e encolhe pra `clock_width` (76), centrada.
- O 2x é centrado na mesma faixa, na coluna do P2, e o pulo dele volta pra casa nova
  (`FloatingButtonFx.rehome`). O pulo de chamada pode cortar um pouco na borda de cima.
- Os dois painéis de ouro descem pra baixo da faixa (`SideResourcesHud._top_below_corner`
  lê a placa), alinhados.
- Redesenha só quando a virada muda ou o número sai/volta do voo (portão de 20 Hz).

Chave: `BoardRingTuning.gear_turn_corner` (false = engrenagem no rodapé e a virada de
volta na caixa do relógio). Backup: `../backups/casas-ataque-topo-2026-09-29/`.
Não conferido rodando.
