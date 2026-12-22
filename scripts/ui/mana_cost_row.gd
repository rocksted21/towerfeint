extends RefCounted
## mana_cost_row.gd — CUSTO NA BARRA DE MANA (2026-09-28): ícones de ATACAR/ESCUDO/
## INTERROMPER embaixo dos pips que pagam cada um (acendem quando a mana chega) e
## o "não" do toque sem mana (painel treme, pips que faltam em vermelho).
## ver docs/notas/ui__side_resources_hud.md#custos

const ASSAULT = preload("res://tuning/tower_assault_tuning.tres")
const SKILL = preload("res://tuning/hero_skill_tuning.tres")

## time -> {"ms": início, "have": pips cheios, "cost": custo recusado, "sec": duração}
var _refused: Dictionary = {}
var _groups: Array = []


## Grupos {cost, textures} em ordem de custo; custo repetido divide o mesmo vão.
func groups(game: Node2D) -> Array:
	if not _groups.is_empty():
		return _groups
	# Skill/ULT nascem depois do painel: só guarda a lista quando os dois já existem.
	var complete: bool = game.hero_skills != null and game.hero_ultimate_system != null
	var by_cost: Dictionary = {}
	var entries: Array = []
	if game.tower_assault != null and bool(ASSAULT.enabled):
		entries.append([int(ASSAULT.attack_cost), str(ASSAULT.attack_icon)])
		entries.append([int(ASSAULT.shield_cost), str(ASSAULT.shield_icon)])
	if game.hero_mana != null and not InterruptCharges.dormant():
		entries.append([int(game.hero_mana.tuning.interrupt_cost), str(game.ACTION_ICONS.get("interrupt", ""))])
	# SKILL e ULTIMATE com preço em mana (09-29): o ícone deles embaixo do pip que paga.
	var team: String = game._local_build_team()
	if game.hero_skills != null and game.hero_skills.mana_cost() > 0:
		entries.append([game.hero_skills.mana_cost(), str(SKILL.icon_for(game.hero_skills.skill_of(team)))])
	if game.hero_ultimate_system != null and game.hero_ultimate_system.mana_cost() > 0:
		entries.append([game.hero_ultimate_system.mana_cost(), game.hero_ultimate_system.button_icon(team)])
	for e in entries:
		if int(e[0]) <= 0 or str(e[1]) == "" or not ResourceLoader.exists(str(e[1])):
			continue
		if not by_cost.has(e[0]):
			by_cost[e[0]] = []
		by_cost[e[0]].append(load(str(e[1])))
	var costs: Array = by_cost.keys()
	costs.sort()
	var out: Array = []
	for c in costs:
		out.append({"cost": int(c), "textures": by_cost[c]})
	if complete:
		_groups = out
	return out


## Toque recusado por falta de mana: liga o tremor desse time.
func refuse(team: String, have: int, cost: int, seconds: float) -> void:
	_refused[team] = {"ms": Time.get_ticks_msec(), "have": have, "cost": cost, "sec": seconds}


func shaking() -> bool:
	for team in _refused.keys():
		if _age(team) < 0.0:
			_refused.erase(team)
	return not _refused.is_empty()


## Deslocamento do painel inteiro agora (0 fora do tremor).
func shake_offset(team: String, tuning: Resource) -> Vector2:
	var t: float = _age(team)
	if t < 0.0:
		return Vector2.ZERO
	var decay: float = 1.0 - t / maxf(float(_refused[team].sec), 0.01)
	return Vector2(roundf(sin(t * TAU * float(tuning.refuse_shake_hz)) * float(tuning.refuse_shake_px) * decay), 0.0)


## Pips que faltaram [have, cost), pintados por cima da fileira durante o tremor.
func missing(team: String) -> Vector2i:
	if _age(team) < 0.0:
		return Vector2i(-1, -1)
	return Vector2i(int(_refused[team].have), int(_refused[team].cost))


## Ícones embaixo da fileira: a fileira inteira fica centralizada no painel,
## mantendo a ordem e o estado de mana de cada ação.
func draw_icons(canvas: CanvasItem, game: Node2D, row: Rect2, slots: int, pips: int, top: float, tuning: Resource) -> void:
	var icons: Array[Dictionary] = []
	for g in groups(game):
		for tex in g.textures:
			icons.append({"texture": tex, "cost": mini(int(g.cost), slots)})
	if icons.is_empty():
		return
	var size: float = float(tuning.cost_icon_size)
	var gap := 4.0
	var total: float = size * float(icons.size()) + gap * float(icons.size() - 1)
	var x: float = roundf(row.get_center().x - total * 0.5)
	for icon in icons:
		var tint: Color = Color.WHITE if pips >= int(icon.cost) else tuning.cost_icon_off
		canvas.draw_texture_rect(icon.texture, Rect2(Vector2(x, top), Vector2.ONE * size), false, tint)
		x += size + gap


func _age(team: String) -> float:
	if not _refused.has(team):
		return -1.0
	var t: float = float(Time.get_ticks_msec() - int(_refused[team].ms)) / 1000.0
	return t if t <= float(_refused[team].sec) else -1.0
