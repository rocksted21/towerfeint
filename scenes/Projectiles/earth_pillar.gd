extends Node2D

## Uma PLACA de terra que é arrancada do chão e volta a se acomodar — peça da
## Onda Gama do Gnoll de Pedra (ver gamma_wave_effect.gd, que instancia várias
## destas em fileira crescente rumo ao inimigo pra simular o chão subindo em
## cascata, "aquele efeito do Hulk"). Corpo vem do tileset de pedras do usuário
## (Rocks.tres, mesmos 5 tamanhos separados em Projectile_Rocha.tscn) —
## `size_index` (1=menor, 5=maior) escolhe qual dos 5 nós TileMapLayer fica
## visível; quem instancia seta ANTES do add_child (gamma_wave_effect.gd cresce
## o tamanho conforme a onda avança).
##
## `lean` (radianos, também setado antes do add_child): o quanto a placa TOMBA.
## Quem instancia calcula (ver gamma_wave_effect._spawn_step): ~0 numa onda
## horizontal, cresce conforme a onda vai pra cima/baixo. A placa SEMPRE sobe
## no -Y da tela (gravidade não gira), só a inclinação muda — assim uma onda
## reta e uma onda diagonal usam a mesma peça sem a placa "deitar" errado.
##
## Sobe com estouro (overshoot), segura um instante no topo, racha um pouco de
## terra pro alto (só as placas grandes) e desce sumindo. Se autodestrói.

const RISE_HEIGHT := 22.0
## Escala de repouso da placa (era 0.25 — dobrou 2026-08-30: no campo largo a
## pedra minúscula "não pegava ninguém" e ficava feia). A animação abaixo só
## mexe em scale.y (esticar/achatar), então os alvos do tween são frações
## DESTE valor, não de 1.0.
const BASE_SCALE := 0.5

## 1=menor … 5=maior (ver Projectile_Rocha.tscn, nós "1".."5").
var size_index := 1
## Radianos. 0 = placa em pé; >0 tomba no sentido da onda. Ver gamma_wave_effect.
var lean := 0.0

@onready var shadow: Polygon2D = $Shadow

func _ready() -> void:
	var clamped_size := clampi(size_index, 1, 5)
	var body: Node2D = null
	for index in range(1, 6):
		var rock_node := get_node(str(index)) as Node2D
		if index == clamped_size:
			body = rock_node
		else:
			rock_node.visible = false

	body.scale.x = BASE_SCALE
	body.position.y = RISE_HEIGHT
	body.scale.y = BASE_SCALE * 0.1
	body.rotation = lean * 1.6
	body.modulate.a = 0.0
	shadow.scale = Vector2(0.4, 0.4)
	shadow.position = Vector2.ZERO

	if clamped_size >= 3:
		_spawn_dust()

	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(body, "modulate:a", 1.0, 0.05)
	tween.tween_property(body, "position:y", -RISE_HEIGHT * 0.9, 0.17) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(body, "scale:y", BASE_SCALE, 0.17) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(body, "rotation", lean, 0.17) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(shadow, "scale", Vector2(1.15, 1.15), 0.17)
	tween.set_parallel(false)
	tween.tween_interval(0.13)
	tween.set_parallel(true)
	tween.tween_property(body, "position:y", RISE_HEIGHT * 0.5, 0.24) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(body, "scale:y", BASE_SCALE * 0.45, 0.24)
	tween.tween_property(body, "rotation", lean * 0.4, 0.24)
	tween.tween_property(body, "modulate:a", 0.0, 0.24)
	tween.tween_property(shadow, "modulate:a", 0.0, 0.24)
	tween.set_parallel(false)
	tween.tween_callback(queue_free)


## Estilhaços de terra saltando do buraco quando a placa grande irrompe — um
## único burst one-shot (ver [[feedback-godot-particles-need-texture]]: sem
## textura CPUParticles2D vira um quadradinho invisível). Some sozinho.
const DIRT_TEXTURE := preload("res://FX/kenney_particle_pack/dirt_01.png")

func _spawn_dust() -> void:
	var dust := CPUParticles2D.new()
	dust.texture = DIRT_TEXTURE
	dust.one_shot = true
	dust.emitting = true
	dust.amount = 9
	dust.lifetime = 0.55
	dust.explosiveness = 0.9
	dust.direction = Vector2.UP
	dust.spread = 48.0
	dust.gravity = Vector2(0.0, 480.0)
	dust.initial_velocity_min = 55.0
	dust.initial_velocity_max = 120.0
	dust.scale_amount_min = 0.03
	dust.scale_amount_max = 0.07
	dust.color = Color(0.44, 0.35, 0.27, 0.9)
	dust.z_index = 1
	add_child(dust)
