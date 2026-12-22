@tool
extends Resource
class_name HeroLooterTuning
## hero_looter_tuning.gd — os números do SAQUE (ver
## scripts/heroes/hero_looter.gd), o ultimate de LOJA em que o herói invade,
## rouba ouro no núcleo inimigo e volta com o baú nas costas.
## Instância padrão em res://tuning/hero_looter_tuning.tres.
## ver docs/notas/heroes__hero_looter.md#tuning

@export_group("Liga/desliga")
@export var enabled: bool = true

@export_group("O roubo")
## Quantidade fixa de ouro que o SAQUE leva. Se o cofre tiver menos, leva o
## saldo disponível.
@export_range(1, 400, 1, "suffix:de ouro") var steal_max: int = 30
## Som do ouro trocando de mão (evento do AudioManager, o mesmo tilintar da
## lição de ouro). Vazio = sem som.
@export var gold_sfx_event: String = "MoedaPerda"

@export_group("A invasão")
## Ele atravessa a linha inimiga SEM BRIGAR, como o MAESTRO — é um assalto,
## não um avanço. Desligado, ele briga o caminho inteiro e quase nunca chega.
@export var walks_through: bool = true
## Vida em cima da entrada normal. 1.0 desde 2026-09-23: o nível pela virada
## já segura o herói cedo, a metade de HP (0.5) não precisa mais.
@export_range(0.25, 4.0, 0.05, "suffix:x a entrada") var hp_mult: float = 1.0
## Distância do núcleo, em células, que já conta como "chegou".
@export_range(0.2, 2.0, 0.05, "suffix:células") var reach_cells: float = 0.9

@export_group("O baú")
## O baú que ele recolhe no último grid e carrega na volta. É a folha de 32px que o Turno Zero já usa
## (improviso combinado em 2026-09-21: sem crédito de PixelLab pra um estado
## novo do herói por skin, o baú entra como peça colada nele).
## ver docs/notas/heroes__hero_looter.md#bau
@export var chest_enabled: bool = true
## Coluna da folha (qual baú) e linha (quanto de ouro dentro, 3 = cheio).
@export_range(0, 7, 1) var chest_column: int = 3
@export_range(0, 3, 1) var chest_row: int = 3
## Tamanho do baú em pixel na tela.
@export_range(8.0, 48.0, 1.0, "suffix:px") var chest_size_px: float = 20.0
## Onde ele fica em relação ao pé do herói.
@export var chest_offset := Vector2(6.0, -30.0)
## Balanço do baú enquanto ele anda (altura em px e ciclos por segundo).
@export_range(0.0, 8.0, 0.5, "suffix:px") var chest_bob_px: float = 2.0
@export_range(0.5, 8.0, 0.5, "suffix:ciclos/s") var chest_bob_speed: float = 4.0
## Tempo e altura do arremesso do herói adversário até a lane.
@export_range(0.1, 2.0, 0.05, "suffix:s") var chest_flight_seconds: float = 0.7
@export_range(0.0, 100.0, 1.0, "suffix:px") var chest_flight_arc_px: float = 26.0
## Teto de segurança: se o herói emperrar no caminho de casa, o baú some
## sozinho depois disto.
@export_range(2.0, 30.0, 0.5, "suffix:s") var chest_max_seconds: float = 30.0
