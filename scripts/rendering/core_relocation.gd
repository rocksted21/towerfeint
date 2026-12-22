extends RefCounted
## core_relocation.gd — o núcleo PULA em arco da posição travada pro vão da dock da
## câmera da faixa de virada. Só guarda o voo e responde a posição da vez; quem
## calcula origem e destino é CoreDockAnchor.begin_jump.

const TUNING = preload("res://tuning/core_relocation_tuning.tres")
const META := "core_jump"


static func store(game: Node2D, from: Dictionary, to: Dictionary, start_ms: int) -> void:
	game.set_meta(META, {"start": start_ms, "dur": int(maxf(float(TUNING.duration), 0.01) * 1000.0), "from": from, "to": to})


## `rest` é a posição travada (já o destino depois do begin). Relógio de parede:
## a revelação congela o mundo, então delta de _process seria zero.
static func apply(game: Node2D, team: String, rest: Vector2) -> Vector2:
	if not game.has_meta(META):
		return rest
	var jump: Dictionary = game.get_meta(META)
	var t: float = float(Time.get_ticks_msec() - int(jump["start"])) / float(jump["dur"])
	if t >= 1.0:
		return rest
	var from: Vector2 = jump["from"][team]
	if t <= 0.0:
		return from
	var to: Vector2 = jump["to"][team]
	var eased: float = t * t * (3.0 - 2.0 * t)
	return from.lerp(to, eased) + Vector2(0.0, -float(TUNING.height) * 4.0 * t * (1.0 - t))
