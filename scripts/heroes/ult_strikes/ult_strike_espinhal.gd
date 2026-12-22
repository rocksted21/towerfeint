extends RefCounted
## ult_strike_espinhal.gd — ESPINHAL (Mykora, 2026-10-05): ela crava o cajado e uma ONDA DE
## ESPINHOS corre pela lane pra frente; quem está no caminho é furado quando a onda passa.
## Os espinhos não prendem ninguém (furam e somem). A onda é local (sai do pé dela, mesmo
## relógio nos dois lados); o dano só no host. ver docs/notas/heroes__ult_strikes.md#espinhal

const Kit = preload("res://scripts/heroes/ult_strikes/ult_strike_kit.gd")
const TUNING = preload("res://tuning/hero_ult_entry_tuning.tres")
const THORN := preload("res://scenes/effects/ult/ThornBurstFX.tscn")


static func cast(game: Node2D, team: String, hero: Dictionary, at: Vector2, host: bool) -> void:
	var dir := Kit.forward(team)
	var step: float = maxf(TUNING.espinhal_step_cells, 0.1)
	var speed: float = maxf(TUNING.espinhal_speed_cells, 0.1)
	var reach: float = TUNING.espinhal_range_cells
	for i in int(reach / step):
		var dist := step * float(i + 1)
		var spot := at + Vector2(dir * dist * float(game.CELL), 0.0)
		Kit.after(game, dist / speed, func() -> void: Kit.spawn_local(game, THORN, spot, 3))
	if not host:
		return
	var hero_x := float(hero.get("x", 0.0))
	for troop in Kit.lane_enemies(game, team, hero):
		var ahead := (float(troop.x) - hero_x) * dir
		if ahead < -0.5 or ahead > reach + 0.5:
			continue
		Kit.after(game, maxf(ahead, 0.0) / speed, func() -> void:
			Kit.hit_pct(game, troop, TUNING.espinhal_damage_pct)
			Kit.purge(game))
