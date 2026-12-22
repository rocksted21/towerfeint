extends RefCounted
## ult_strike_julgamento.gd — JULGAMENTO (Vossan, 2026-10-05): ele aponta e cai uma COLUNA DE
## LUZ em cada inimigo da lane, do mais perto pro mais longe. Tudo decidido no host (alvos,
## colunas gravadas pro cliente, dano). ver docs/notas/heroes__ult_strikes.md#julgamento

const Kit = preload("res://scripts/heroes/ult_strikes/ult_strike_kit.gd")
const TUNING = preload("res://tuning/hero_ult_entry_tuning.tres")
const PILLAR := preload("res://scenes/effects/ult/HolyPillarFX.tscn")
## A coluna leva isto pra tocar o chão (drop_seconds da cena); o dano entra junto.
const HIT_DELAY := 0.09
const Z := 6


static func cast(game: Node2D, team: String, hero: Dictionary, at: Vector2, host: bool) -> void:
	if not host:
		return
	var stagger: float = TUNING.julgamento_stagger_seconds
	var targets := Kit.lane_enemies(game, team, hero, TUNING.julgamento_max_targets)
	if targets.is_empty():
		# Lane vazia: duas colunas na frente dele, só pra não sair em vão.
		for i in 2:
			var spot := at + Vector2(Kit.forward(team) * float(game.CELL) * (1.5 + 1.5 * float(i)), 0.0)
			Kit.after(game, stagger * float(i), func() -> void: Kit.spawn_net(game, PILLAR, spot, Z))
		return
	for i in targets.size():
		var troop: Dictionary = targets[i]
		Kit.after(game, stagger * float(i), func() -> void: _smite(game, troop))


static func _smite(game: Node2D, troop: Dictionary) -> void:
	if game.troop_system._group_count(troop) <= 0:
		return
	Kit.spawn_net(game, PILLAR, Kit.troop_pos(game, troop), Z)
	Kit.after(game, HIT_DELAY, func() -> void:
		Kit.hit_pct(game, troop, TUNING.julgamento_damage_pct)
		Kit.purge(game))
