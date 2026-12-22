# dockless_hud — a tela sem dock (2026-09-24)

## cabecalho

Com o anel no tabuleiro ligado (`BoardRingTuning.enabled`), as duas docks
somem — mas só de VISTA: `LeftDock`/`RightDock` continuam na cena e os
filhos que saem ficam `visible = false`. Desligar a chave devolve tudo.

Ficam na tela (lista `KEEP`):

- `SettingsButton` — a engrenagem, no canto de cima à esquerda (mesmo lugar);
- `ClockStrip` — relógio + virada + ficha do rival, no canto de cima à direita
  (mesmo lugar);
- `HeroBuffRow` dos dois lados — os ícones de célula de atributo;
- `Action_Interrupt` — o INTERROMPER, reposicionado por
  `BoardRingTuning.interrupt_rect` (pixel de TELA). Continua filho da
  RightDock porque vários arquivos chegam nele por lá; só os offsets mudam.
  Mesmo tamanho da dock (100x62): o vestuário, as cargas e o pulso são os dela.

Saem: as quatro molduras, as quatro torres, ULTIMATE/VENDER (o slot que
revezava por fase), CAPTURAR, EVOLUIR, ENVIAR, EMOTE, e os dormentes. ULTIMATE e
VENDER mudam `visible` todo quadro por conta própria, então cada um ganhou uma
guarda que os mantém escondidos com o anel ligado
(`MatchUIDock._update_hero_skill_button`, `SellModeButton.tick`). O botão do
ultimate também dorme o efeito (partículas vazavam do canto da dock).

**O relógio da janela** era a moldura das docks esvaziando. Sem dock ele vira
a MOLDURA DA TELA inteira esvaziando no mesmo sentido, com o banco de tempo
em ouro igual (`TurnPhaseDock._timer_rects`, recuo `timer_inset` e canto
`timer_corner_radius` no tuning do anel).

**ULTIMATE de volta como botão (2026-09-24):** "tá ruim ficar procurando o
herói, clicar nele e procurar o botão... já perdi uma por causa disso". Ele mora
colado à esquerda do INTERROMPER (`ultimate_gap`), os dois verbos do combate no
canto do polegar; continua também no anel do herói. Segue a troca por fase de
sempre (só aparece no combate). O INTERROMPER virou preso ao canto de baixo à
direita (`interrupt_corner_margin`), valendo pra qualquer largura de tela.


## barra-do-topo

2026-09-29, pedido dele: a engrenagem e o relógio/virada saíram das colunas das
bordas. O relógio vai pro MEIO do topo e a engrenagem cola à esquerda dele, cada
um na MESMA altura de antes (só anda na horizontal: "manter o alinhamento
horizontal que já está"). As colunas ficaram com ouro/mana, núcleo e cartas — o
painel de ouro sobe até a borda (`side_resources_hud._top_below_corner`) e o
núcleo subiu 25px de mundo (`CoreGateTuning.core_raise`). `top_bar_centered =
false` devolve os cantos.

## cantos-do-topo

2026-09-29 (tarde, VALE ACIMA de #barra-do-topo): a engrenagem saiu do rodapé e foi
pro canto de cima à esquerda numa placa com o número da VIRADA (`gear_turn_plate.gd`);
o 2x foi pro canto de cima à direita; o relógio segue no meio, só com o tempo.
`_place_corners`, chave `gear_turn_corner`. Ver `ui__board_ring__gear_turn_plate.md`.
