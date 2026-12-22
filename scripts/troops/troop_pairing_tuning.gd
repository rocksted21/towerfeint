extends Resource
class_name TroopPairingTuning
## troop_pairing_tuning.gd — os números do PAREAMENTO e da LINHA DE DUELO (ver
## troop_pairing.gd e rendering/duel_line_layer.gd), editáveis no Inspector.
## Instância padrão em res://tuning/troop_pairing_tuning.tres.
## ver docs/notas/troops__troop_pairing.md#cabecalho

@export_group("Pareamento")
## Desligado, a vaga de briga volta a ser decidida só no contato (regra antiga).
@export var enabled: bool = true
## A que distância (células, no eixo da marcha) dois inimigos já viram PAR.
@export_range(1.0, 6.0, 0.1) var pair_range_cols: float = 3.0
## Quanto dois corpos podem já ter se cruzado e ainda formar par (encostados).
@export_range(0.0, 1.0, 0.05) var pair_pass_cols: float = 0.25
## Folga além do alcance do par antes de ele se desfazer (empurrão, recuo).
@export_range(0.0, 3.0, 0.1) var break_extra_cols: float = 1.5
## Quanto os dois podem se cruzar antes do par se desfazer.
@export_range(0.1, 1.5, 0.05) var break_pass_cols: float = 0.6
## Peso da diferença de ALTURA na escolha do par (1 = uma fileira vale uma célula).
@export_range(0.0, 2.0, 0.05) var row_weight: float = 0.5
## De quanto em quanto tempo os pares são refeitos pra quem está sem par.
@export_range(0.1, 2.0, 0.05, "suffix:s") var tick_seconds: float = 0.5
## Par desfeito (morte, saída, roubo no contato) antecipa o próximo pareamento,
## mas nunca mais rápido que isto.
@export_range(0.05, 1.0, 0.05, "suffix:s") var event_min_gap_seconds: float = 0.1
## Distância (px, centro a centro) em que dois corpo a corpo PAREADOS param pra
## brigar. Teto = alcance do golpe (1,03 célula = 33px). Era 23px até 2026-09-24
## e os sprites do par se invadiam.
## ver docs/notas/troops__troop_pairing.md#par-a-uma-celula
@export_range(12.0, 33.0, 0.5, "suffix:px") var melee_stop_pixels: float = 32.0

@export_group("Linha de duelo")
## Tracejado ligando os dois corpos de cada par, enquanto eles se aproximam.
@export var show_lines: bool = true
@export_range(1.0, 6.0, 0.5, "suffix:px") var line_width_pixels: float = 2.0
@export_range(2.0, 16.0, 1.0, "suffix:px") var line_dash_pixels: float = 5.0
@export_range(0.05, 1.0, 0.05) var line_max_alpha: float = 0.7
## Distância (células) em que a linha COMEÇA a esmaecer...
@export_range(0.5, 6.0, 0.1) var fade_start_cols: float = 2.0
## ...e em que ela já sumiu — antes do contato (1,0), nunca em cima da briga.
@export_range(0.3, 3.0, 0.05) var fade_end_cols: float = 1.15
## Quanto tempo a linha leva pra aparecer quando o par nasce.
@export_range(0.05, 2.0, 0.05, "suffix:s") var fade_in_seconds: float = 0.35
## Quanto tempo leva pra sumir quando o par se desfaz antes do contato.
@export_range(0.05, 2.0, 0.05, "suffix:s") var fade_out_seconds: float = 0.45
## Sobe a linha pra altura do corpo (px acima do ponto da tropa).
@export_range(-16.0, 24.0, 1.0, "suffix:px") var line_lift_pixels: float = 6.0
## De quanto em quanto tempo a camada relê QUAIS pares existem (a posição é por quadro).
@export_range(0.05, 0.5, 0.05, "suffix:s") var line_rescan_seconds: float = 0.1
