extends Resource
class_name MarchBandTuning
## march_band_tuning.gd — as DUAS FAIXAS do campo (ver march_band.gd), num
## Resource editável pelo Inspector. Cada ZONA de construção alimenta uma
## altura própria dentro do campo único, e é aqui que se mede a distância
## entre elas.
## Instância padrão em res://tuning/march_band_tuning.tres.
## ver docs/notas/troops__march_band.md#cabecalho

## Altura (0 = colada na borda de cima do campo, 1 = na de baixo) das DUAS
## faixas. NORTE é a metade de cima do campo (fileiras 2 e 3), SUL a de baixo
## (4 e 5).
##
## 0.25/0.75 e não 0.17/0.83 (o centro geométrico de cada metade) por causa da
## COLEIRA: o desvio lateral vale meia coleira pra cada lado (ver
## TroopBandLockTuning.lock_pixels), e com a faixa colada na beirada do campo o
## desvio pra fora batia no teto e ficava menor que o de dentro — a tropa
## passava ao lado da briga por um lado só. A 0.25 os dois corredores têm a
## mesma largura, e a marcha fica um tico mais perto do meio do campo.
@export_range(0.0, 1.0, 0.01) var north: float = 0.25
@export_range(0.0, 1.0, 0.01) var south: float = 0.75

## QUANTAS FAIXAS o campo tem. **2** é o desenho atual (a zona escolhe a
## metade). **4** volta EXATAMENTE ao de antes de 2026-09-14 à tarde: a fileira
## mirada dentro da zona escolhe uma das quatro alturas do grupo abaixo.
##
## Existe pra medir: o usuário relatou queda de FPS depois do corte pra duas
## faixas, e virar esta chave no Inspector e comparar o FPS na mesma virada é o
## único jeito honesto de saber se a culpa é da densidade (metade do espaço
## vertical = o dobro de tropa perto) ou de outra coisa.
## ver docs/notas/troops__march_band.md#band-count
@export_enum("2 faixas:2", "4 faixas (o de antes):4") var band_count: int = 2

## Distância dos dois grids físicos dentro de cada metade. A fileira da torre
## escolhe o primeiro; cada reforço aceito seguinte alterna pro outro grid.
## ver docs/notas/troops__march_band.md#tower-spawn-alternation
## 0.0 usa a distância calibrada outer/inner ao redor do centro da lane.
@export_range(0.0, 0.25, 0.01) var sub_lane_offset: float = 0.14

## Vão aberto entre as rotas norte/sul em modo 2-faixas, como fração da
## altura do campo. 0.50 equivale a 48 px nos 96 px atuais; tropas comuns
## sob a trava não cruzam esse espaço.
## ver docs/notas/troops__march_band.md#vao-central
@export_range(0.0, 0.5, 0.01) var midfield_gap_fraction: float = 0.50

@export_group("Alturas calibradas (4 faixas ou offset zero)")
## "outer" é a fileira de TRÁS da zona (longe do campo) e "inner" a colada nele.
@export_range(0.0, 1.0, 0.01) var outer_north: float = 0.08
@export_range(0.0, 1.0, 0.01) var inner_north: float = 0.36
@export_range(0.0, 1.0, 0.01) var inner_south: float = 0.64
@export_range(0.0, 1.0, 0.01) var outer_south: float = 0.92
@export_group("")

## Mantido por compatibilidade com cenas/tuning antigos. O spawn atual não usa
## deslocamento vertical entre torres: todas as unidades respeitam exatamente
## o grid escolhido; a fila é resolvida no eixo X por TowerReinforcements.
@export_range(0.0, 0.2, 0.01) var sibling_spread: float = 0.05

## A DICA de faixa durante a colocação de uma torre (ver march_band_troop_hint.gd) —
## por onde a leva vai marchar. Torres prontas mostram apenas o alcance.
@export var hint_enabled: bool = true

## Halo branco (CellHalo) — hoje só o tower_focus_halo.gd lê. A dica de faixa
## com halo foi removida em 2026-10-01; ficou a tropinha (troop_arrow_enabled).
@export var lane_halo_enabled: bool = true
@export var lane_halo_color: Color = Color(1.0, 1.0, 1.0)
@export_range(0.0, 1.0, 0.01) var lane_halo_alpha: float = 0.55
## Batida da respiração do halo, em Hz (0 = parado).
@export_range(0.0, 4.0, 0.1) var lane_halo_pulse_hz: float = 0.9

## A DICA ANTIGA (ver march_band_troop_hint.gd): tropinha correndo + setinha.
@export var troop_arrow_enabled: bool = true
## Quantas casas à frente da casa clicada ela começa (fora do anel).
@export_range(0.0, 6.0, 0.1) var troop_hint_start_cells: float = 2.0
## Quantas casas ela corre antes de recomeçar.
@export_range(0.5, 10.0, 0.1) var troop_hint_run_cells: float = 4.0
## Tempo de uma corrida, em segundos.
@export_range(0.3, 5.0, 0.1) var troop_hint_loop_seconds: float = 1.6
## Escala da tropinha (1 = o tamanho da tropa nível 1 em campo).
@export_range(0.3, 2.0, 0.05) var troop_hint_scale: float = 1.0
## Transparência da tropinha (1 = sólida).
@export_range(0.1, 1.0, 0.05) var troop_hint_alpha: float = 1.0
## A setinha na frente da tropinha.
@export var troop_hint_arrow: bool = true

@export_group("Lane acesa")
## A LANE ACESA (ver march_band_lane_glow.gd): com o anel de construção aberto,
## o chão da metade que a torre alimenta fica vivo e o da outra apaga. Vale em
## todo mapa (terra, caverna, cemitério...); torre, tropa e adorno não mudam.
@export var lane_glow_enabled: bool = true
## Segundos pra acender / apagar quando o anel abre / fecha.
@export_range(0.0, 1.0, 0.01) var lane_glow_fade_in: float = 0.12
@export_range(0.0, 1.0, 0.01) var lane_glow_fade_out: float = 0.2
## Metade ACESA: brilho (1 = igual) e cor (1 = igual, mais = mais viva).
@export_range(0.5, 3.0, 0.05) var lane_glow_lit_gain: float = 1.25
@export_range(0.0, 3.0, 0.05) var lane_glow_lit_saturation: float = 1.35
## Metade APAGADA: brilho e cor (0 = cinza).
@export_range(0.0, 1.0, 0.01) var lane_glow_dim_gain: float = 0.6
@export_range(0.0, 1.0, 0.01) var lane_glow_dim_saturation: float = 0.35
## Brilho na cor do time colado na linha do meio, do lado aceso (0 = sem).
@export_range(0.0, 2.0, 0.05) var lane_glow_rim_strength: float = 0.6
@export_range(1.0, 32.0, 0.5) var lane_glow_rim_width: float = 6.0
## SETINHAS ">" correndo no chão aceso, no rumo da marcha (0 = sem) — a
## escolhida por ele em 2026-10-01 ("várias setinhas brancas").
@export_range(0.0, 1.0, 0.01) var lane_glow_flow_strength: float = 0.5
@export var lane_glow_flow_color: Color = Color(1.0, 1.0, 1.0)
## Distância entre as setas e velocidade delas, em pixel de mundo.
@export_range(8.0, 96.0, 1.0) var lane_glow_flow_period: float = 32.0
@export_range(0.0, 120.0, 1.0) var lane_glow_flow_speed: float = 24.0
## Transição macia na linha do meio, em pixel de mundo.
@export_range(0.0, 16.0, 0.5) var lane_glow_feather: float = 4.0
## Borda macia em volta da lane inteira (fileiras/colunas do campo), em pixel de mundo.
@export_range(0.0, 24.0, 0.5) var lane_glow_edge_soft: float = 6.0
## Empurra a linha do meio pra baixo (+) ou pra cima (-), em pixel de mundo.
@export_range(-32.0, 32.0, 0.5) var lane_glow_split_offset: float = 0.0
