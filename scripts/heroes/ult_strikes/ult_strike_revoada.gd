extends RefCounted
## ult_strike_revoada.gd — REVOADA (Velara, 2026-10-05): ela vira um bando de morcegos (some
## do campo), um morcego morde cada inimigo da lane e ela volta a ser ela LÁ NA FRENTE.
## O sumiço sai do relógio da entrada (hero_ult_entry.hidden); morcegos e mordidas, do host.
## ver docs/notas/heroes__ult_strikes.md#revoada

const Kit = preload("res://scripts/heroes/ult_strikes/ult_strike_kit.gd")
const TUNING = preload("res://tuning/hero_ult_entry_tuning.tres")
const LazyArt := preload("res://scripts/data/lazy_art.gd")
const BAT := preload("res://scenes/effects/ult/BatFlyFX.tscn")
const SWARM := preload("res://scenes/effects/ult/BatSwarmFX.tscn")
const BITE_PATH := "res://scenes/Projectiles/Vampire_hit1.tscn"
## Altura do peito (o morcego sai do corpo, não do pé).
const CHEST := Vector2(0.0, -14.0)
## Lane vazia: ela ainda voa pra frente, com uns morcegos de enfeite.
const EMPTY_LANE_BATS := 3


## Nos dois lados, no golpe: o corpo explode em morcegos. No host, eles saem pra morder.
static func cast(game: Node2D, team: String, hero: Dictionary, at: Vector2, host: bool) -> void:
	Kit.spawn_local(game, SWARM, at + CHEST, 6, 1.0, {"gather": false})
	if host:
		_send_bats(game, team, hero, at + CHEST)


## Nos dois lados, no fim do sumiço: o bando se junta e ela reaparece (já no lugar novo).
static func back(game: Node2D, at: Vector2) -> void:
	Kit.spawn_local(game, SWARM, at + CHEST, 6, 1.0, {"gather": true})


static func _send_bats(game: Node2D, team: String, hero: Dictionary, from: Vector2) -> void:
	var targets := Kit.lane_enemies(game, team, hero, TUNING.revoada_max_bites)
	var from_x := float(hero.get("intro_walk_target_x", hero.get("x", 0.0)))
	var to_x := clampf(from_x + Kit.forward(team) * TUNING.revoada_advance_cells, 0.5, float(game.COLS) - 1.5)
	# Ela some agora: a marcha da entrada já passou do voo, então trocar o alvo põe o x
	# lá na frente na hora (TroopMovement, walking_in) — ninguém vê, ela é morcego.
	hero["intro_walk_target_x"] = to_x
	var meet := from + Vector2((to_x - from_x) * float(game.CELL), 0.0)
	var fly: float = TUNING.revoada_fly_seconds
	var home: float = maxf(TUNING.revoada_away_seconds - 0.35, fly + 0.2)
	if targets.is_empty():
		for i in EMPTY_LANE_BATS:
			Kit.after(game, 0.08 * float(i), func() -> void: Kit.travel(game, BAT, from, meet, home, 6))
		return
	for i in targets.size():
		var troop: Dictionary = targets[i]
		var delay := 0.05 * float(i)
		Kit.after(game, delay, func() -> void: _bite(game, troop, from, meet, fly, maxf(home - delay - fly, 0.2)))


## Um morcego: vai até o inimigo, morde (dano) e voa pro ponto onde ela vai reaparecer.
static func _bite(game: Node2D, troop: Dictionary, from: Vector2, meet: Vector2, fly: float, home: float) -> void:
	if game.troop_system._group_count(troop) <= 0:
		Kit.travel(game, BAT, from, meet, fly + home, 6)
		return
	var to := Kit.troop_pos(game, troop) + CHEST
	Kit.travel(game, BAT, from, to, fly, 6)
	Kit.after(game, fly, func() -> void:
		HeroUltimateFx.spawn(game, LazyArt.scene(BITE_PATH), to, HeroUltimateFx.Z_HIT, 1.0)
		Kit.hit_pct(game, troop, TUNING.revoada_damage_pct)
		Kit.purge(game)
		Kit.travel(game, BAT, to, meet, home, 6))
