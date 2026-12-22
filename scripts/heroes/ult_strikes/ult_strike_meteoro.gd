extends RefCounted
## ult_strike_meteoro.gd — METEORO (Zarak, 2026-10-05): ele voa em chamas e o POUSO é a
## explosão — quem está em volta queima. Rastro e estouro são locais (mesmo relógio nos dois
## lados); o dano só no host. ver docs/notas/heroes__ult_strikes.md#meteoro

const Kit = preload("res://scripts/heroes/ult_strikes/ult_strike_kit.gd")
const TUNING = preload("res://tuning/hero_ult_entry_tuning.tres")
const LazyArt := preload("res://scripts/data/lazy_art.gd")
const PUFF := preload("res://scenes/effects/ult/FlamePuffFX.tscn")
const BURST_PATH := "res://scenes/Projectiles/ExplosaoFogo.tscn"
const SCORCH_PATH := "res://scenes/Tropas/Lich/FirePillarEffect.tscn"
const BOOM_SFX := "Tropas/Infernal/Alcance/Rojao_Impacto"


## Rastro do voo: uma labareda onde o corpo está agora (local).
static func trail(game: Node2D, at: Vector2) -> void:
	Kit.spawn_local(game, PUFF, at, 4)


## O POUSO: estouro + chão queimado nos dois lados; o dano só no host.
static func land(game: Node2D, team: String, at: Vector2, host: bool) -> void:
	Kit.spawn_local(game, LazyArt.scene(BURST_PATH), at, 3, TUNING.meteoro_burst_size)
	Kit.spawn_local(game, LazyArt.scene(SCORCH_PATH), at, 1, TUNING.meteoro_burst_size)
	AudioManager.play_profile(BOOM_SFX, true, "SFX", false)
	if not host:
		return
	for troop in Kit.enemies_near(game, team, at, TUNING.meteoro_radius_cells * float(game.CELL)):
		Kit.hit_pct(game, troop, TUNING.meteoro_damage_pct)
	Kit.purge(game)


## A pose depois do pouso é só a festa dele (o golpe já saiu no impacto).
static func cast(_game: Node2D, _team: String, _hero: Dictionary, _at: Vector2, _host: bool) -> void:
	pass
