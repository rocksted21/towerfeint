extends Resource
class_name TowerMarchTuning
## tower_march_tuning.gd — os números do ENVIAR TORRE (ver
## scripts/towers/tower_march.gd) num Resource editável pelo Inspector.
## Instância padrão em res://tuning/tower_march_tuning.tres.
## ver docs/notas/towers__tower_march.md#tuning

## Desligado = o botão ENVIAR some do menu da torre.
@export var enabled: bool = true

## Que tipos de torre podem ser enviados. Começa só na PORRADA (melee_base),
## a torre de bracinhos feita pra marchar.
@export var allowed_slots: PackedStringArray = PackedStringArray(["melee_base"])


@export_group("Vida")
## Vida da torre marchando, contada em PORRADAS do mesmo herói e do mesmo
## nível. 4 = aguenta o que 4 tropas base aguentariam juntas.
@export_range(0.5, 20.0, 0.5) var hp_porradas_level_1: float = 4.0
@export_range(0.5, 20.0, 0.5) var hp_porradas_level_2: float = 4.0
@export_range(0.5, 20.0, 0.5) var hp_porradas_level_3: float = 4.0


@export_group("Marcha")
## Velocidade em relação à tropa comum. Abaixo de 1 = anda atrás das tropas.
@export_range(0.2, 2.0, 0.05) var speed_mult: float = 0.4

## Descida do platô até a faixa: duração mínima e máxima, em segundos.
@export_range(0.1, 5.0, 0.05) var walk_in_min_seconds: float = 0.5
@export_range(0.1, 8.0, 0.05) var walk_in_max_seconds: float = 2.0

## Até onde ela alcança andando, em células, medido do pé dela. O alcance da
## torre parada (o anel do arquétipo) não serve: ele é preso ao footprint.
@export_range(0.5, 6.0, 0.25) var attack_range_cells: float = 2.0

## z_index relativo à camada Y-sort compartilhada com as tropas. 0 mantém a
## ordenação pelo pé enquanto a torre marcha.
@export_range(0, 10, 1) var march_z_index: int = 0

## Raio do corpo dela pra colisão macia (ver TroopSeparation), em pixels. O
## raio de 30px aproxima metade da largura da arte; com o raio de uma tropa,
## abre espaço ao redor da torre sem transformar a separação em parede rígida.
## ver docs/notas/towers__tower_march.md#body-radius-pixels
@export_range(4.0, 40.0, 0.5) var body_radius_pixels: float = 30.0


@export_group("Gingado")
## Passos por segundo do gingado de código (sem animação "walk" na arte).
@export_range(0.5, 8.0, 0.1) var steps_per_second: float = 2.6

## Altura do pulinho de cada passo, em pixels.
@export_range(0.0, 8.0, 0.25) var hop_pixels: float = 2.0

## Balanço pros lados, em graus.
@export_range(0.0, 20.0, 0.5) var sway_degrees: float = 5.0

## Torre DE SAÍDA (ritual fechou, esperando a leva): pulinho de impaciência.
@export_range(0.0, 6.0, 0.25) var leaving_hop_pixels: float = 1.5
@export_range(0.5, 8.0, 0.1) var leaving_hops_per_second: float = 3.0


@export_group("Congelamento de saída")
## O mundo inteiro para (exceto a torre) enquanto ela mostra "pernas surgindo";
## descongela sozinho quando a animação acaba. Desligado = ela só ginga e sai
## andando sem pausa nenhuma (comportamento de antes).
## ver docs/notas/towers__tower_march.md#congelamento-de-saida
@export var rise_freeze_enabled: bool = true

## Piso do congelamento mesmo quando a animação de transição é mais curta que
## isto (2026-09-18, pedido do usuário: "parar o tempo 1 segundo" pro modal
## ENVIADA ter tempo de aparecer inteiro). A torre segura o último quadro da
## animação até o congelamento vencer.
## ver docs/notas/towers__tower_march.md#anuncio-de-envio
@export_range(0.2, 3.0, 0.05) var min_rise_freeze_seconds: float = 1.0

## O modal "TORRE ENVIADA" durante o congelamento de saída.
## ver docs/notas/towers__tower_march.md#anuncio-de-envio
@export var announce_enabled: bool = true
@export var announce_text: String = "TORRE ENVIADA"


@export_group("Interno")
## De quanto em quanto tempo confere se a tropa-sombra ainda existe.
@export_range(0.1, 2.0, 0.05) var sweep_seconds: float = 0.5


func hp_porradas(level: int) -> float:
	match clampi(level, 1, 3):
		2: return hp_porradas_level_2
		3: return hp_porradas_level_3
	return hp_porradas_level_1
