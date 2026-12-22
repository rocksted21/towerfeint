extends RefCounted
## board_ring_options.gd — O QUE cada anel oferece, sem desenho nenhum: as
## listas de opções (id, ícone, preço, se vale agora) de CONSTRUIR, TORRE SUA,
## FORJA e HERÓI. As regras são as mesmas que a dock usava.
## ver docs/notas/ui__board_ring__board_ring.md#opcoes
const TUNING = preload("res://tuning/board_ring_tuning.tres")
## HERÓI ATACA TORRE: ícone/custo do ATACAR (ver tower_assault.gd).
const ASSAULT_TUNING = preload("res://tuning/tower_assault_tuning.tres")
## Preço em MANA sai na cor da barra de mana, nunca no dourado do ouro.
const SIDE_HUD_TUNING = preload("res://tuning/side_resources_hud_tuning.tres")
## 1 ESPECIAL POR HERÓI: a segunda sai apagada (ver special_tower_cap.gd).
const SpecialTowerCap = preload("res://scripts/towers/special_tower_cap.gd")
## SEM OURO (2026-10-01): o ouro que conta é o do PAINEL (já sem a ordem selada).
const PlateMetrics = preload("res://scripts/heroes/hero_plate_metrics.gd")
const GoldMine = preload("res://scripts/towers/gold_mine.gd")

## Mesma ordem da dock esquerda (e das diagonais em TUNING.build_angles).
const BUILD_SLOTS := ["melee_base", "melee_especial", "alcance", "especial"]
## As 4 torres do herói + a MINA DE OURO (10-02, igual pra todos) quando ligada.
static func build_slots(game: Node2D) -> Array:
	var out: Array = BUILD_SLOTS.duplicate()
	if GoldMine.enabled(game):
		out.append(GoldMine.SLOT)
	return out

## Mesma ordem de TUNING.tower_angles.
const TOWER_VERBS := ["upgrade", "send", "sell"]


## CONSTRUIR na célula `raw`: um cartão por arquétipo; apagado o que não cabe ali
## e, desde 2026-10-01, o que o ouro não paga (preço vermelho, "short" = quanto falta).
static func build(game: Node2D, raw: Vector2i, team: String) -> Array:
	var out: Array = []
	for slot in build_slots(game):
		var anchor: Vector2i = game.tower_system._resolve_tower_anchor(slot, raw, team)
		var fits: bool = anchor.x >= 0 and game.tower_system._is_tower_footprint_free(anchor, slot)
		var ok: bool = fits and not game.coach_slot_locked(slot) and SpecialTowerCap.allows(game, team, slot)
		var cost: int = game.tower_system._tower_cost_for_slot(slot)
		var missing: int = gold_short(game, team, cost, "tower") if ok else 0
		var held: bool = ok and meditating(game, team)
		out.append({
			"id": "build:" + slot,
			"icon": ProgressionCatalog.archetype_icon_path(slot),
			"price": "%d" % cost,
			"price_color": SIDE_HUD_TUNING.refuse_missing_color if missing > 0 else TUNING.price_color,
			"enabled": ok and missing == 0 and not held,
			"held": held,
			"short": missing,
			"cost": cost,
			"accent": TUNING.build_accent,
		})
	return out


## Quanto OURO falta pra pagar `cost` agora (0 = paga, ou a ordem pode esperar o ouro).
static func gold_short(game: Node2D, team: String, cost: int, order_type: String) -> int:
	if MatchConfig.can_schedule_without_gold(order_type):
		return 0
	return maxi(cost - PlateMetrics.spendable_gold(game, team), 0)


## Algum arquétipo cabe em `raw`? Sem nenhum, o anel nem abre. Apagado só por OURO
## conta: o anel abre pra mostrar o preço em vermelho.
static func any_enabled(options: Array) -> bool:
	for opt in options:
		if bool(opt.get("enabled", false)) or int(opt.get("short", 0)) > 0 or bool(opt.get("held", false)):
			return true
	return false


## +MANA PRESO (10-02): meditando, CONSTRUIR/EVOLUIR/ENVIAR/VENDER/ATACAR saem cinza; o toque
## dá "Erro" e treme o MEDITANDO (mesmo padrão do sem ouro). ver heroes__base__hero_home_task.md#preso
static func meditating(game: Node2D, team: String) -> bool:
	return game.hero_home_task != null and game.hero_home_task.locked(team)


## A opção `id` está cinza por causa da meditação?
static func held_of(options: Array, id: String) -> bool:
	for opt in options:
		if str(opt.get("id", "")) == id:
			return bool(opt.get("held", false))
	return false


## Quanto de OURO falta pra opção `id` de `options` (0 = não é o ouro que trava).
static func short_of(options: Array, id: String) -> int:
	for opt in options:
		if str(opt.get("id", "")) == id:
			return int(opt.get("short", 0))
	return 0


## TORRE SUA: EVOLUIR, ENVIAR e o VENDER pequeno embaixo.
static func tower(game: Node2D, cell: Vector2i, team: String) -> Array:
	var planning = game.order_planning
	var coached_sell: bool = game.sell_coached_out()
	var up_ok: bool = planning.is_valid_target("upgrade", cell)
	var up_price := ""
	var up_short := 0
	var up_cost := 0
	if up_ok:
		var level: int = game.tower_system._tower_upgrade_effective_level(cell, team)
		up_cost = game.tower_system._tower_upgrade_cost(cell, level)
		up_price = "%d" % up_cost
		up_short = gold_short(game, team, up_cost, "upgrade")
	var send_ok: bool = planning.is_valid_target("send", cell) and not coached_sell
	var sell_ok: bool = planning.is_valid_target("sell", cell) and not coached_sell
	var held: bool = meditating(game, team)
	return [
		{"id": "verb:upgrade", "icon": str(game.ACTION_ICONS.get("upgrade", "")), "price": up_price,
			"price_color": SIDE_HUD_TUNING.refuse_missing_color if up_short > 0 else TUNING.price_color,
			"enabled": up_ok and up_short == 0 and not held, "held": held and up_ok, "short": up_short, "cost": up_cost,
			"accent": ActionButtonAccent.color_for("upgrade")},
		{"id": "verb:send", "icon": str(game.ACTION_ICONS.get("send", "")),
			"price": ("%d" % game.tower_march.send_cost(cell)) if send_ok else "",
			"enabled": send_ok and not held, "held": held and send_ok, "accent": ActionButtonAccent.color_for("send")},
		{"id": "verb:sell", "icon": str(game.ACTION_ICONS.get("sell", "")),
			"price": ("+%d" % TowerSell.refund_for(game, cell)) if sell_ok else "",
			"enabled": sell_ok and not held, "held": held and sell_ok, "accent": TUNING.price_color, "small": true},
	]


## Tira a opção `id` e o ângulo dela juntos: as outras não mudam de lugar.
## Devolve [opções, ângulos].
static func without(options: Array, angles: PackedFloat32Array, id: String) -> Array:
	var opts: Array = []
	var degs := PackedFloat32Array()
	for i in options.size():
		if str(options[i].get("id", "")) == id:
			continue
		opts.append(options[i])
		degs.append(angles[i] if i < angles.size() else -90.0)
	return [opts, degs]


## TORRE DO RIVAL: ATACAR (o herói vai lá bater). Custo em mana.
static func assault(game: Node2D, team: String) -> Array:
	var mana: Color = SIDE_HUD_TUNING.mana_color
	return [{"id": "assault:go", "icon": str(ASSAULT_TUNING.attack_icon),
		"price": "%d" % game.tower_assault.cost(), "price_color": mana,
		"enabled": game.tower_assault.can_afford(team) and not meditating(game, team),
		"held": meditating(game, team),
		"accent": ActionButtonAccent.color_for("interrupt")}]


## FORJA (ou a neutra que o rival tomou): CAPTURAR.
static func capture(game: Node2D) -> Array:
	return [{"id": "verb:capture", "icon": str(game.ACTION_ICONS.get("capture", "")),
		"price": "%d" % int(game.CAPTURE_COST), "enabled": true,
		"accent": ActionButtonAccent.color_for("capture")}]


## HERÓI: ULTIMATE (só no combate, como sempre) e EMOTE.
static func hero(game: Node2D, team: String) -> Array:
	var hus = game.hero_ultimate_system
	var ult_ok: bool = hus != null and not hus.in_preparation() and hus.is_available(team)
	return [
		{"id": "hero:ultimate", "icon": hus.button_icon(team) if hus != null else "",
			"price": "", "enabled": ult_ok, "accent": TUNING.build_accent},
		{"id": "hero:emote", "glyph": "!", "glyph_color": game.GOLD,
			"price": "", "enabled": not game.game_over, "accent": TUNING.build_accent},
	]


## BASE: os três preparos (ver HeroPrepare). O número é o que cada um DÁ.
static func prepare(game: Node2D, team: String) -> Array:
	var prep = game.hero_prepare
	var icons := {
		"sharpen": str(game.ACTION_ICONS.get("interrupt", "")),
		"recruit": "res://ui/icones/maiores/tropas.png",
		"save": "res://ui/icones/moeda.png",
	}
	var accents := {
		"sharpen": ActionButtonAccent.color_for("interrupt"),
		"recruit": TUNING.build_accent,
		"save": TUNING.price_color,
	}
	var out: Array = []
	for recipe in prep.recipes():
		out.append({"id": "prep:" + recipe, "icon": icons[recipe], "price": prep.preview(team, recipe),
			"enabled": prep.available(team, recipe), "accent": accents[recipe]})
	return out
