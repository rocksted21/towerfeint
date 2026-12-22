extends Node2D
## Bola de fogo do Diabrete (Torre_Infernal_Alcance) — cospe pra CIMA a
## partir do "Tiro1" da torre e cai em arco na tropa alvo (pedido do usuário
## 2026-08-24: "como se tivesse cuspindo isso pra cima e caindo lá", depois
## de duas tentativas sem projétil nenhum viajando entre a torre e o alvo).
##
## `launch()` tweena a posição por um arco (parábola simples via seno, não
## física real) em vez do tween reto de core._fire_tower_projectile — por
## isso quem chama (infernal_tower.gd) não usa aquele helper genérico, monta
## o disparo na mão. "Smoke"/"Trail" (CPUParticles2D já desenhados na cena)
## ficam emitindo o voo inteiro; a direção deles é ajustada aqui pra sempre
## apontar pra TRÁS do sentido do voo, não importa de que lado a torre atira.
## Emite "landed" no instante em que toca o chão (quem chama aplica dano/
## maldição ali, revalidando o alvo — ver infernal_tower.gd:_infernal_imp_land,
## o alvo pode ter morrido nesse meio-tempo) e se autodestrói em seguida.

signal landed

const PROJECTILE_VISUAL_DEPTH := preload("res://scripts/rendering/projectile_visual_depth.gd")
const TOWER_PROJECTILE_FLIGHT := preload("res://scripts/towers/tower_projectile_flight.gd")

@onready var smoke: CPUParticles2D = $Smoke
@onready var trail: CPUParticles2D = $Trail

var _source: Vector2
var _target: Vector2
var _homing_troop: Dictionary = {}
var _troop_system: TroopSystem

func _ready() -> void:
	_apply_z_index.call_deferred()

func _apply_z_index() -> void:
	PROJECTILE_VISUAL_DEPTH.set_below_actors(self)

func launch(target: Vector2, duration: float, arc_height: float, homing_troop: Dictionary = {}, troop_system: TroopSystem = null) -> void:
	_source = global_position
	_target = target
	_homing_troop = homing_troop
	_troop_system = troop_system
	var trail_dir_x := -signf(target.x - _source.x)
	if is_zero_approx(trail_dir_x):
		trail_dir_x = -1.0
	smoke.direction.x = trail_dir_x
	trail.direction.x = trail_dir_x
	var tween := create_tween()
	tween.tween_method(_update_arc.bind(arc_height), 0.0, 1.0, duration)
	tween.tween_callback(_on_landed)

func _update_arc(t: float, arc_height: float) -> void:
	_target = TOWER_PROJECTILE_FLIGHT._homing_target_position(self, _target, _homing_troop, _troop_system, t >= 1.0)
	var flat := _source.lerp(_target, t)
	global_position = flat - Vector2(0.0, arc_height * sin(PI * t))

func _on_landed() -> void:
	landed.emit()
	queue_free()
