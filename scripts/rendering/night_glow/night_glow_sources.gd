extends RefCounted
## night_glow_sources.gd — ONDE há luz na Noite: caldeirão, núcleo e torres
## (lista refeita a cada scan_seconds) e o herói (lido por quadro, porque anda).
## ver docs/notas/rendering__night_glow__night_glow_sources.md#cabecalho
const CoreGate = preload("res://scripts/rendering/core_gate.gd")
const HeroBase = preload("res://scripts/heroes/base/hero_base.gd")
const Affordable = preload("res://scripts/ui/board_ring/invite/invite_affordable.gd")

const TEAMS := ["blue", "red"]


## As luzes paradas agora: [{preset, team, pos}]. Herói fica de fora (ver hero_pos).
static func fixed(game: Node2D, tuning) -> Array:
	var out: Array = []
	for team in TEAMS:
		if _on(tuning.cauldron) and game.hero_prepare != null and game.hero_prepare.on():
			out.append({"preset": tuning.cauldron, "team": team, "pos": HeroBase.cauldron_pos(game, team)})
		if _on(tuning.core):
			out.append({"preset": tuning.core, "team": team, "pos": CoreGate.core_world(game, team)})
	if _on(tuning.tower):
		for cell in _lit_towers(game, int(tuning.towers_mode)):
			out.append({"preset": tuning.tower, "team": str(game.towers[cell]), "pos": Affordable._footprint_rect(game, cell).get_center()})
	return out


## Onde o herói está sendo desenhado (a mesma posição interpolada do corpo).
static func hero_pos(game: Node2D, team: String) -> Vector2:
	return HeroMotion.draw_pos(game, team)


## Torres acesas: 1 = só as suas que o ouro evolui/toma (o mesmo do convite), 2 = todas.
static func _lit_towers(game: Node2D, mode: int) -> Array:
	var out: Array = []
	if mode == 1:
		var invite = game.board_ring.invite if game.board_ring != null else null
		if invite == null or not invite.calling():
			return out
		for cell in invite.evolvable:
			out.append(cell)
		for cell in invite.capturable:
			if not out.has(cell):
				out.append(cell)
	elif mode == 2:
		for cell in game.towers:
			if game.tower_march == null or not game.tower_march.away(cell):
				out.append(cell)
	return out.filter(func(c): return game.towers.has(c))


static func _on(preset) -> bool:
	return preset != null and bool(preset.enabled)
