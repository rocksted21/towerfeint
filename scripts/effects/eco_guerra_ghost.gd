extends Node2D
class_name EcoGuerraGhost

## Container do Eco de Guerra. O filho é a cena real da tropa Especial;
## este script só faz o flicker, a transparência e a remoção após o ataque.

var age := 0.0
var duration := 0.68
var body: Node2D = null
var game: Node2D = null
var visual_troop: Dictionary = {}
var presented := false
var attack_started := false
var attack_finished := false
var on_presented := Callable()
var attack_at := 1.0
var attack_duration := 0.0
const PRESENTATION_DURATION := 1.0

func start(body_node: Node2D, clip_duration: float, game_node: Node2D, troop: Dictionary, presented_callback: Callable = Callable(), cast_delay: float = 0.0, hold_after_attack: float = 0.0) -> void:
	body = body_node
	game = game_node
	visual_troop = troop
	on_presented = presented_callback
	attack_at = PRESENTATION_DURATION + maxf(cast_delay, 0.0)
	attack_duration = maxf(clip_duration, 0.1)
	duration = attack_at + attack_duration + maxf(hold_after_attack, 0.0) + 0.12
	modulate = Color(0.35, 0.95, 1.0, 0.35)

func _process(delta: float) -> void:
	age += delta
	if not presented and age >= PRESENTATION_DURATION:
		presented = true
		visual_troop["casting"] = attack_at > PRESENTATION_DURATION
		if on_presented.is_valid():
			on_presented.call()
		on_presented = Callable()
		game.troop_system._update_troop_visual_node(body, visual_troop)
	if not attack_started and age >= attack_at:
		attack_started = true
		visual_troop["casting"] = false
		visual_troop["attack_started"] = game.animation_clock
		game.troop_system._update_troop_visual_node(body, visual_troop)
	if attack_started and not attack_finished and age >= attack_at + attack_duration:
		attack_finished = true
		visual_troop["attack_started"] = -1.0
		game.troop_system._update_troop_visual_node(body, visual_troop)
	var fade := 1.0 - clampf(maxf(age - attack_at, 0.0) / maxf(duration - attack_at, 0.1), 0.0, 1.0)
	var flicker := 0.22 + 0.38 * absf(sin(age * 25.0))
	modulate = Color(0.35, 0.95, 1.0, fade * flicker)
	if age >= duration:
		queue_free()
