extends RefCounted
## ult_strike_arqueiros.gd — ARQUEIROS (Aldran, 2026-10-05): ele ergue a espada e uma CHUVA DE
## FLECHAS cai nos inimigos da lane, vinda de trás dele. Alvos, flechas (gravadas pro cliente)
## e dano saem do host. ver docs/notas/heroes__ult_strikes.md#arqueiros

const Kit = preload("res://scripts/heroes/ult_strikes/ult_strike_kit.gd")
const TUNING = preload("res://tuning/hero_ult_entry_tuning.tres")
const ARROW := preload("res://scenes/effects/ult/ArrowFallFX.tscn")
const STUCK := preload("res://scenes/effects/ult/ArrowStuckFX.tscn")
## De onde a flecha cai, em relação ao alvo (x vira pro lado de trás do Aldran).
const FROM := Vector2(-60.0, -170.0)
## Entre uma flecha e a próxima no mesmo alvo.
const ARROW_GAP := 0.07


static func cast(game: Node2D, team: String, hero: Dictionary, at: Vector2, host: bool) -> void:
	if not host:
		return
	var lean := Kit.forward(team)
	var per: int = maxi(TUNING.arqueiros_arrows_per_target, 1)
	var targets := Kit.lane_enemies(game, team, hero, TUNING.arqueiros_max_targets)
	if targets.is_empty():
		# Lane vazia: a saraivada cai na frente dele mesmo assim.
		for i in 5:
			var spot := at + Vector2(lean * float(game.CELL) * (1.0 + 0.8 * float(i)), randf_range(-6.0, 6.0))
			Kit.after(game, 0.06 * float(i), func() -> void: _arrow(game, spot, lean, {}, 0.0))
		return
	var pct: float = TUNING.arqueiros_damage_pct / float(per)
	for i in targets.size():
		var troop: Dictionary = targets[i]
		for k in per:
			Kit.after(game, TUNING.arqueiros_stagger_seconds * float(i) + ARROW_GAP * float(k), func() -> void:
				if game.troop_system._group_count(troop) <= 0:
					return
				var spot := Kit.troop_pos(game, troop) + Vector2(randf_range(-5.0, 5.0), randf_range(-3.0, 3.0))
				_arrow(game, spot, lean, troop, pct))


## Uma flecha: cai de trás/de cima até `spot`, crava no chão e (se tem alvo) fere.
static func _arrow(game: Node2D, spot: Vector2, lean: float, troop: Dictionary, pct: float) -> void:
	var fall: float = TUNING.arqueiros_fall_seconds
	Kit.travel(game, ARROW, spot + Vector2(FROM.x * lean, FROM.y), spot, fall, 6)
	Kit.after(game, fall, func() -> void:
		Kit.spawn_net(game, STUCK, spot, 2, 1.0, {"lean": lean})
		if not troop.is_empty() and pct > 0.0:
			Kit.hit_pct(game, troop, pct)
			Kit.purge(game))
