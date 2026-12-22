extends Resource
class_name HeroHouseTuning
## hero_house_tuning.gd — A CASA DO HERÓI (2026-09-29): arte por herói e por fase da
## partida, e os sinais que se leem de longe (luz = mana cheia, fumaça = skill pronta,
## bandeira = ULT guardado). Instância em res://tuning/hero_house_tuning.tres.
## ver docs/notas/heroes__base__hero_house.md

@export var enabled: bool = true

@export_group("Arte")
## herói -> [barraca, cabana, forte]. Faltou a fase = usa a maior que tiver.
## Faltou o herói = `fallback`.
@export var art: Dictionary = {}
@export var fallback: Array[Texture2D] = []
## Virada em que a casa passa pra cabana e pro forte (a casa que cresce).
@export var stage_turns: Vector2i = Vector2i(7, 14)
## A casa cresce no NÍVEL do herói (XP, 2026-10-01): nível que vira cabana / forte.
## Desligado = `stage_turns` de antes. ver docs/notas/heroes__base__hero_house.md#casa-do-nivel
@export var stage_by_hero_level: bool = true
@export var stage_levels: Vector2i = Vector2i(2, 4)
## Tamanho de cada fase (a barraca é menor mesmo com a arte igual).
@export var stage_scale: Vector3 = Vector3(0.8, 0.9, 1.0)
## Onde a casa fica, a partir do centro da célula-casa do herói (um por time).
@export var offset: Vector2 = Vector2(16.0, -6.0)
@export var offset_red: Vector2 = Vector2(16.0, 16.0)
@export var art_scale: float = 1.0

@export_group("Sinais")
## LUZ na janela: a mana está cheia (ROMPER pronto).
@export var light_color: Color = Color(1.0, 0.85, 0.35, 1.0)
@export var light_offset: Vector2 = Vector2(0.0, 6.0)
@export var light_radius: float = 9.0
## FUMAÇA na chaminé: a skill está pronta.
@export var smoke_color: Color = Color(0.85, 0.85, 0.9, 0.8)
@export var smoke_offset: Vector2 = Vector2(10.0, -18.0)
@export_range(0.2, 3.0, 0.1, "suffix:s") var smoke_seconds: float = 1.2
## CÍRCULO DE MANA no chão, embaixo do herói e da casa: a mana está enchendo (herói
## descansando em casa, barra ainda não cheia). Some quando ele sai ou a barra enche.
## Centro a partir da célula-casa (um por time), tamanho da elipse e cor.
@export var regen_offset: Vector2 = Vector2(0.0, 7.0)
@export var regen_offset_red: Vector2 = Vector2(0.0, 32.0)
@export var regen_size: Vector2 = Vector2(30.0, 9.0)
@export var regen_color: Color = Color(0.31, 0.55, 1.0, 1.0)
@export_range(0.2, 3.0, 0.1, "suffix:s") var regen_pulse_seconds: float = 1.0
## BARRA DE MANA da casa (a MESMA do painel, cópia menor) enquanto enche: centro a partir
## da célula-casa (um por time) e tamanho em px de mundo.
@export var bar_offset: Vector2 = Vector2(0.0, -38.0)
@export var bar_offset_red: Vector2 = Vector2(0.0, 44.0)
@export var bar_size: Vector2 = Vector2(42.0, 5.0)
## FAÍSCAS da casa até o painel de mana do dono (liga casa -> barra).
@export var spark_enabled: bool = true
@export_range(0.3, 4.0, 0.1, "suffix:s") var spark_seconds: float = 1.4
@export_range(1, 12, 1) var spark_count: int = 6
## Mana só no quadro (10-01): o arco da casa até a barra do quadro, ali do lado (px de mundo).
@export_range(0.0, 60.0, 1.0, "suffix:px") var spark_plate_arc: float = 14.0
## MEDITANDO: quantas vezes mais faíscas (e mais rápidas) — o x2 da mana à vista.
@export_range(1.0, 4.0, 0.5) var spark_meditate_mult: float = 2.0
