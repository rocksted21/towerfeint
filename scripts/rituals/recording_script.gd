extends RefCounted
## recording_script.gd — ROTEIRO DE GRAVAÇÃO do primeiro vídeo (2026-09-26).
## Contra a IA: ela nunca cancela antes de TUNING.first_bite_beat; dali em
## diante morde todo ritual azul, um por virada, real ou blefe.
## ver docs/notas/rituals__recording_script.md#cabecalho

const Tuning := preload("res://scripts/rituals/recording_script_tuning.gd")
const TUNING: Tuning = preload("res://tuning/recording_script_tuning.tres")

var game: Node2D

var _beat := -1
## Segundos de jogo com o ritual azul à vista / desde que o herói dela saiu.
## Contados em delta (não em relógio de parede): pausa e congelamento não gastam.
var _seen_s := 0.0
var _ordered := false
var _ordered_s := 0.0
var _target := Vector2i(-1, -1)
var _done := false


func _init(match_node: Node2D) -> void:
	game = match_node


## Ligado pelo APK de gravação (feature "gravacao", ver build_apk.sh) ou pela
## chave ROTEIRO GRAVAÇÃO nas Opções → DEBUG. Nunca no online nem na aula.
static func active() -> bool:
	if MatchConfig.mode != MatchConfig.Mode.AI or MatchConfig.first_match_coached:
		return false
	return OS.has_feature("gravacao") or MatchDebug.recording_script


## A IA blefa? Consultado pelo AIBrain.
static func ai_may_bluff() -> bool:
	return not active() or TUNING.ai_bluffs


## Chamado pelo AIInterruptWatch no lugar da decisão normal dela.
func tick(delta: float) -> void:
	if game.turn_phase != null and game.turn_phase.deciding():
		return
	if not game.capture_contest.is_empty():
		return
	if int(game.beat) < TUNING.first_bite_beat:
		return
	if int(game.beat) != _beat:
		_beat = int(game.beat)
		_seen_s = 0.0
		_ordered = false
		_ordered_s = 0.0
		_target = Vector2i(-1, -1)
		_done = false
	if _done:
		return
	var project: Dictionary = game.ritual_system._project("blue")
	if _ordered:
		# O ritual azul sumiu (ou trocou de alvo): o golpe já caiu.
		if project.is_empty() or project.get("target", Vector2i(-1, -1)) != _target:
			_done = true
			return
		_ordered_s += delta
		if _ordered_s >= TUNING.fallback_seconds:
			_force_resolve()
		return
	if project.is_empty():
		_seen_s = 0.0
		return
	_seen_s += delta
	if _seen_s < TUNING.bite_delay_seconds:
		return
	var order := _bite_order(project)
	if order.is_empty():
		return
	game.red_active = order
	if not game.ritual_system._begin_order(order, "red"):
		game.red_active = {}
		return
	_target = order["target"]
	_ordered = true


## Mesma receita da mordida da aula (TeachingPuppet.forced_bite): carga e ouro
## garantidos, senão o golpe sai como ordem e morre em silêncio na resolução.
func _bite_order(project: Dictionary) -> Dictionary:
	if not game.ritual_system._pending_interrupt("red").is_empty():
		return {}
	var target: Vector2i = project.get("target", Vector2i(-1, -1))
	if target.x < 0:
		return {}
	var ammo: InterruptCharges = game.interrupt_charges
	if ammo != null and not ammo.can_spend("red"):
		ammo._grant("red", 1)
	var cost: int = ammo.gold_cost("red") if ammo != null else int(game.INTERRUPT_COST)
	if game.red_gold < cost:
		game.red_gold = cost
	return {"type": "interrupt", "target": target, "cost": cost}


func _force_resolve() -> void:
	_done = true
	var order := {"type": "interrupt", "target": _target, "cost": 0}
	if not game.ritual_progress._try_resolve_interrupt("red", order, true):
		return
	game.ritual_system._set_pending_interrupt("red", {})
	if str(game.red_active.get("type", "")) == "interrupt":
		game.red_active = {}
