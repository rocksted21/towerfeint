extends RefCounted
class_name OrcBruteSwing
## orc_brute_swing.gd — a martelada do Ferreiro (Torre_Orc_MeleeEspecial).
## O orc da arte nova (2026-09-16) é um AnimatedSprite2D "Orc" com "default"
## (em loop) e "attack" (sem loop), igual ao Cultista da Infernal, e uma "Arma"
## deitada na bigorna. Este módulo toca o "attack", segura o soco até o frame
## em que o martelo bate, some com a arma da bigorna (o projétil nasce dali) e
## traz tudo de volta quando a martelada acaba. Nível sem o nó cai no soco antigo.
## ver docs/notas/towers__orc_brute_swing.md#cabecalho

const DEFAULT_TUNING: OrcBruteSwingTuning = preload("res://tuning/orc_brute_swing_tuning.tres")
## Cada torre de sprite único tem o seu .tres (quadro de contato diferente):
## Ferreiro = orc_brute_swing_tuning, Totem da base = orc_totem_throw_tuning.
var TUNING: OrcBruteSwingTuning = DEFAULT_TUNING

func _init(tuning: OrcBruteSwingTuning = null) -> void:
	if tuning != null:
		TUNING = tuning

## Toca o "attack" no orc do nível visível. Devolve o sprite (ou null se a
## cena do nível não tem o orc animado). `game`/`cell` só servem pro online:
## o cliente não roda o soco, então o golpe vai no retrato (record_tower_anim).
## `weapon_in_event = false`: o retrato NÃO some com a arma no contato (torre
## que decide na hora se a arma voa, como o Totem da base — ver orc_tower.gd).
## `anim`: torre com mais de um golpe (Caixão do Vampiro nível 3 intercala
## "attack" e "attack_b") passa o nome; o padrão continua "attack".
## `speed_scale`: sabor de nível que acelera a ANIMAÇÃO junto com o cooldown
## (2026-09-18, Poça do Slime: nv2 2x, nv3 3.5x) — vai no retrato
## (record_tower_anim "spd") pro cliente tocar na mesma velocidade do host,
## e volta pra 1.0 sozinho em _on_animation_finished (dono aqui: qualquer
## torre que usar este módulo herda o reset de graça).
func play_attack(level_node: Node2D, game: Node2D = null, cell: Vector2i = Vector2i.ZERO, level: int = 1, weapon_in_event: bool = true, anim: String = "attack", speed_scale: float = 1.0) -> AnimatedSprite2D:
	if level_node == null or not is_instance_valid(level_node):
		return null
	var sprite := level_node.get_node_or_null(TUNING.sprite_node_name) as AnimatedSprite2D
	if sprite == null or sprite.sprite_frames == null or not sprite.sprite_frames.has_animation(anim):
		return null
	# O frame de impacto é configurado pelo ataque original (ex.: attack_left),
	# mesmo quando a torre toca o correspondente walk_attack_left.
	var contact_frame := TUNING.contact_frame(level, anim)
	# Torre enviada: usa a versão walk_attack da mesma direção quando a arte
	# oferece uma. Sem ela, mantém attack; TowerMarch segura o passo durante a
	# luta.
	if game != null and game.tower_march != null and game.tower_march.marching(cell):
		anim = _walk_attack_animation(sprite, anim)
	sprite.set_meta("swing_contact_frame", contact_frame)
	if game != null and game.net_match != null and game.net_match.has_method("record_tower_anim"):
		game.net_match.record_tower_anim(cell, TUNING.sprite_node_name, anim, TUNING.weapon_node_name if weapon_in_event else "", contact_frame, speed_scale)
	if not sprite.has_meta("orc_swing_hooked"):
		sprite.set_meta("orc_swing_hooked", true)
		sprite.animation_finished.connect(_on_animation_finished.bind(sprite))
	sprite.speed_scale = speed_scale
	sprite.play(anim)
	# play() com a animação JÁ tocando continua de onde estava — volta pro
	# quadro 0 pra cada rajada ter o cutelo inteiro (mesma lição da catapulta).
	sprite.frame = 0
	schedule_idle_fallback(sprite, anim, _on_animation_finished.bind(sprite))
	return sprite


func _walk_attack_animation(sprite: AnimatedSprite2D, attack_anim: String) -> String:
	if not attack_anim.begins_with("attack"):
		return attack_anim
	var frames := sprite.sprite_frames
	var directional := "walk_" + attack_anim
	if frames.has_animation(directional):
		return directional
	return "walk_attack" if frames.has_animation("walk_attack") else attack_anim


## Rede de segurança do idle (Totem 2026-09-16 ficava preso no ataque): se o
## animation_finished não vier, volta pro "default" pelo tempo da animação.
static func schedule_idle_fallback(sprite: AnimatedSprite2D, anim: String, back_to_idle: Callable) -> void:
	var frames := sprite.sprite_frames
	var speed := frames.get_animation_speed(anim)
	if speed <= 0.0 or not sprite.is_inside_tree():
		return
	var total := 0.0
	for i in frames.get_frame_count(anim):
		total += frames.get_frame_duration(anim, i)
	var serial := int(sprite.get_meta("swing_serial", 0)) + 1
	sprite.set_meta("swing_serial", serial)
	sprite.get_tree().create_timer(total / speed + 0.1).timeout.connect(func() -> void:
		if not is_instance_valid(sprite) or int(sprite.get_meta("swing_serial", 0)) != serial:
			return
		if str(sprite.animation) == anim:
			back_to_idle.call()
	)


## Nome do ataque virado pro alvo (tuning attack_anim_*). Vertical ganha da
## horizontal, como o resto do jogo; "attack" (sul) é o padrão e o "pra baixo".
func anim_for_target(origin: Vector2, target: Vector2) -> String:
	var d := target - origin
	if absf(d.y) > absf(d.x):
		return TUNING.attack_anim_up if d.y < 0.0 else "attack"
	return TUNING.attack_anim_left if d.x < 0.0 else TUNING.attack_anim_right


## Chama `release` no frame de contato do "attack" (ou na hora, se não há
## sprite). Mesmo desenho do pedregulho do Golem: frame_changed + timeout de
## segurança, e instance válida checada porque a torre pode morrer no meio.
func await_contact(sprite: AnimatedSprite2D, release: Callable, tree: SceneTree, level: int = 1) -> void:
	if sprite == null or not is_instance_valid(sprite):
		release.call()
		return
	var contact := int(sprite.get_meta("swing_contact_frame", TUNING.contact_frame(level, str(sprite.animation))))
	if sprite.frame >= contact:
		release.call()
		return
	var fired := [false]
	# A closure capturing its own local Callable can see the unassigned value
	# in Godot. Keep the connection in a mutable array, like `fired`, so both
	# this callback and the timeout can disconnect the exact registered handler.
	var handler_ref: Array[Callable] = [Callable()]
	var handler := func() -> void:
		if fired[0]:
			return
		if not is_instance_valid(sprite):
			fired[0] = true
			release.call()
			return
		if sprite.frame < contact:
			return
		fired[0] = true
		var connected_handler: Callable = handler_ref[0]
		if connected_handler.is_valid() and sprite.frame_changed.is_connected(connected_handler):
			sprite.frame_changed.disconnect(connected_handler)
		release.call()
	handler_ref[0] = handler
	sprite.frame_changed.connect(handler)
	tree.create_timer(TUNING.contact_timeout).timeout.connect(func() -> void:
		if fired[0]:
			return
		fired[0] = true
		var connected_handler: Callable = handler_ref[0]
		if is_instance_valid(sprite) and connected_handler.is_valid() and sprite.frame_changed.is_connected(connected_handler):
			sprite.frame_changed.disconnect(connected_handler)
		release.call()
	)


## A arma deitada na bigorna do nível visível, ou null.
func weapon_node(level_node: Node2D) -> Node2D:
	if level_node == null or not is_instance_valid(level_node) or TUNING.weapon_node_name.is_empty():
		return null
	return level_node.get_node_or_null(TUNING.weapon_node_name) as Node2D


## De onde o projétil nasce: a arma na bigorna, se existir; senão `fallback`
## (o centro da célula, como sempre foi). Chamar no frame de contato.
func weapon_origin(level_node: Node2D, fallback: Vector2) -> Vector2:
	var arma := weapon_node(level_node)
	return arma.global_position if arma != null else fallback


## Some com a arma da bigorna — ela "virou" o projétil. Volta no
## animation_finished do orc (ver _on_animation_finished).
func hide_weapon(level_node: Node2D) -> void:
	var arma := weapon_node(level_node)
	if arma != null:
		arma.visible = false


func _on_animation_finished(sprite: AnimatedSprite2D) -> void:
	if sprite == null or not is_instance_valid(sprite) or sprite.sprite_frames == null:
		return
	# O "default"/idle sempre roda em 1x — só o golpe pode ter speed_scale
	# diferente (ver play_attack).
	sprite.speed_scale = 1.0
	if sprite.animation != "default" and sprite.sprite_frames.has_animation("default"):
		sprite.play("default")
	# Martelada acabou = arma nova na bigorna, pronta pro próximo tiro.
	var arma := weapon_node(sprite.get_parent() as Node2D)
	if arma != null:
		arma.visible = true
