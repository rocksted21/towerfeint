extends Node2D
## beholder_orbit_level.gd — spawna os olhos-vigia deste nível da Torre
## Vampire Especial — a torre que gera Beholder (ver Torre_Vampire_Especial.tscn, torre1/NivelN).
## Nível 1 = 1 olho, nível 2 = 2, nível 3 = 3 (com "mergulho de checagem").
## tower_system.gd já sabe mostrar/esconder torre1/NivelN de acordo com o
## nível atual da torre (_tower_level_node_at) — nada foi mexido lá.

const ORBIT_EYE_SCENE := preload("res://scenes/torres/OrbitEye.tscn")

@export var eye_count: int = 1
@export var orbit_radius: float = 20.0
@export var dive_enabled: bool = false

func _ready() -> void:
	for i in range(eye_count):
		var eye := ORBIT_EYE_SCENE.instantiate()
		eye.set("base_angle_degrees", 360.0 / eye_count * i)
		eye.set("orbit_radius", orbit_radius)
		eye.set("dive_enabled", dive_enabled)
		add_child(eye)
