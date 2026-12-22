extends Resource
class_name RelightTuning
## relight_tuning.gd — os números do RELIGAMENTO EM CASCATA (2026-09-06).
## ver docs/notas/fx__relight_tuning.md#cabecalho

@export_group("Onda")
## Liga/desliga o relógio e os efeitos de religamento.
@export var enabled: bool = true
## A virada pode animar só o grid do chão, sem os botões da dock.
@export var buttons_enabled: bool = false
## Tempo entre um DEGRAU e o seguinte.
## ver docs/notas/fx__relight_tuning.md#step-seconds
@export var step_seconds: float = 0.2
## Quanto tempo um botão leva pra sair do apagado e chegar no aceso.
@export var rise_seconds: float = 0.22
## Duração do ESTOURO (pop de escala + anéis) de cada botão. Vive por cima do
## rise: o botão acende e, no mesmo movimento, dá o soquinho.
@export var flash_seconds: float = 0.34

## O CINZA DE "NÃO É A SUA VEZ" — o tint que apaga o dock inteiro na fase de combate…
## ver docs/notas/fx__relight_tuning.md#locked-tint
@export var locked_tint: Color = Color(0.20, 0.20, 0.26)
## No COMBATE, os botões apagados perdem o PREÇO (2026-09-23): sobra o ícone
## escuro e o nome, no mesmo lugar, pra simetria e a memória dos botões — o
## número era o que mais sujava. INTERROMPER e clique guardado ficam inteiros.
## ver docs/notas/ui__dock_combat_bare.md#cabecalho
@export var locked_hide_price: bool = true

@export_group("Botão")
## Escala em que o botão nasce ao religar (1.0 = sem encolher). Ele cresce
## dessa escala até 1.0 conforme acende — é o "peso" do religamento.
@export var button_scale_from: float = 0.93
## Quanto o botão ESTOURA além do tamanho normal no auge do flash.
@export var button_pop: float = 0.09
## Cor do clarão que passa por cima do tint normal no auge. Acima de 1.0 de
## propósito: modulate > 1 ACENDE de verdade em vez de só clarear.
@export var flash_tint: Color = Color(1.55, 1.45, 1.2)
@export_range(0.0, 1.0, 0.05) var flash_tint_amount: float = 0.8
## O ÍCONE dentro do botão dá o próprio pulo, um pouco maior que o do botão —
## é a segunda camada da leitura (botão + ícone + borda, pedido do usuário).
@export var icon_pop: float = 0.16

@export_group("Anéis (efeito cebola)")
## Quantas cascas saem de cada botão no religamento.
@export var ring_count: int = 3
## Distância entre uma casca e a seguinte, no auge.
@export var ring_spread: float = 7.5
## Opacidade da casca mais interna (as de fora saem proporcionalmente mais
## fracas).
@export_range(0.0, 1.0, 0.05) var ring_alpha: float = 0.5
@export var ring_width: float = 2.0
## Raio dos cantos — casa com o corner_radius dos painéis/botões da HUD.
@export var ring_corner_radius: float = 8.0

@export_group("Tabuleiro")
## Liga/desliga só a parte do CHÃO (a dock continua religando).
@export var tiles_enabled: bool = true
## Atraso do chão em relação à dock.
## ver docs/notas/fx__relight_tuning.md#tile-lead
@export var tile_lead: float = 0.12
## Atraso extra por COLUNA, contando da borda onde mora a dock do jogador. É
## isto que faz a onda parecer sair da dock e correr pro meio do campo, em vez
## de acender a fileira inteira de uma vez.
@export var tile_col_stagger: float = 0.045
## Duração do acender de um tile.
@export var tile_flash_seconds: float = 0.55
## Tamanho em que o anel do tile nasce, em frações de célula (1.0 = do tamanho
## exato da célula). Ele nasce GRANDE e fecha na célula — é isso que lê como
## "trancando aqui".
@export var tile_ring_from: float = 1.5
## Espessura do anel do tile.
@export var tile_ring_width: float = 2.0
## Quantas cascas de brilho por tile (o "halo": retângulos concêntricos com alfa…
## ver docs/notas/fx__relight_tuning.md#tile-halo-layers
@export var tile_halo_layers: int = 3
## Opacidade do miolo do halo no auge.
@export_range(0.0, 1.0, 0.05) var tile_halo_alpha: float = 0.2
## ─────────────── O GRID QUE FICA (2026-09-06, 3ª passada) ─────────────── Pedido do…
## ver docs/notas/fx__relight_tuning.md#bloco-6
@export_range(0.0, 0.6, 0.01) var tile_hold_alpha: float = 0.32
## Quanto do HALO (o brilho quadrado) entra no que fica, em fração do que a onda…
## ver docs/notas/fx__relight_tuning.md#bloco-7
@export_range(0.0, 1.0, 0.05) var tile_hold_halo: float = 0.75
## Opacidade da MOLDURA da célula no que fica — a linha inteira em volta, que
## é o que faz o conjunto ler como GRID (casas coladas) e não como um punhado
## de manchas soltas. Multiplica tile_hold_alpha.
@export_range(0.0, 1.0, 0.05) var tile_hold_grid: float = 0.85
## Espessura dessa moldura.
@export var tile_hold_grid_width: float = 2.0
## A RESPIRAÇÃO: ciclos por segundo do vai-e-vem do grid parado.
## ver docs/notas/fx__relight_tuning.md#tile-hold-pulse-hz
@export var tile_hold_pulse_hz: float = 0.5
## Quanto a respiração tira do brilho no ponto mais baixo (0.35 = varia entre
## 65% e 100% do tile_hold_alpha).
@export_range(0.0, 1.0, 0.05) var tile_hold_pulse_depth: float = 0.35
## Cantinhos em L nas quatro pontas da célula, junto com o halo. É o que faz
## ler como CASA DE CONSTRUÇÃO e não como mancha de luz.
@export var tile_corner_length: float = 9.0
@export var tile_corner_width: float = 2.5

## ─────────────── O MOUSE EM CIMA DE UMA CASA VAZIA (2026-09-08) ───────────────…
## ver docs/notas/fx__relight_tuning.md#bloco-9
@export_range(1.0, 4.0, 0.1) var tile_hover_boost: float = 2.4
## O mesmo, nas 4 vizinhas ortogonais. Menor de propósito — é o degrau que faz
## a casa do meio ler como escolhida.
@export_range(1.0, 3.0, 0.1) var tile_hover_neighbor_boost: float = 1.5

## ─────────────── UM VOLUME POR TIME (2026-09-08, 5ª passada) ─────────────── Pedido…
## ver docs/notas/fx__relight_tuning.md#bloco-10
@export_range(1.0, 2.5, 0.05) var tile_hold_gain_blue: float = 1.45
@export_range(1.0, 2.5, 0.05) var tile_hold_gain_red: float = 1.25

## Quanto tempo (segundos de RELÓGIO DE PAREDE) o grid parado leva pra entrar/…
## sair de vista quando arma/desarma (ação do dock, ou mouse em cima da zona
## de construção). 0 = corte seco. ver docs/notas/fx__relight_tuning.md#tile-hold-fade-seconds
@export_range(0.0, 1.0, 0.01) var tile_hold_fade_seconds: float = 0.25

## ─────────────── O GRID FIXO DA JANELA (2026-09-24) ───────────────
## ver docs/notas/fx__relight_tuning.md#grid-fixo
## Na janela de decisão o grid da SUA zona fica aceso o tempo todo, com ou sem
## mouse em cima ("some quando tiro o mouse... deixa constante"). O efeito é o
## MESMO de antes (halo + moldura + cantinhos respirando), só mais forte.
@export var tile_hold_always_in_decision: bool = true
## O BRILHO da zona na janela: multiplica só o halo do grid parado (a dica de
## faixa e o foco de torre usam o mesmo desenho e não mudam). 1 = o de antes.
@export_range(1.0, 4.0, 0.1) var tile_hold_glow_boost: float = 2.2
