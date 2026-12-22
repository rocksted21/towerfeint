extends RefCounted
class_name DamageNumbers
## damage_numbers.gd — o DANO SUBINDO da cabeça da tropa, igual RPG (pedido do
## usuário 2026-09-13: "preciso que apareça realmente o dano caindo das
## tropas"). Guarda a lista de números vivos, funde golpes seguidos na mesma
## tropa e desenha tudo na camada damage_number_layer.gd.
## O ÚNICO ponto de entrada é TroopCombatDamage._damage_group — todo dano do
## jogo (tropa, torre, projétil, queimadura, ultimate) passa por lá.
## ver docs/notas/troops__damage_numbers.md#cabecalho

const TUNING: DamageNumberTuning = preload("res://tuning/damage_number_tuning.tres")

const KIND_HIT := "hit"
const KIND_FOGO := "fogo"
const KIND_ACIDO := "acido"
const KIND_CURA := "cura"

## QUEM BATEU (2026-09-17): cada fonte tem chave própria nas Opções e um tom
## próprio — tropa mais ESCURO, torre mais CLARO — pra dar pra separar os dois
## com as duas chaves ligadas. Ver docs/notas/troops__damage_numbers.md#source
const SOURCE_TROPA := "tropa"
const SOURCE_TORRE := "torre"
## Carimbo de "o próximo golpe é de TORRE": TowerDamage._tower_damage marca
## o quadro, e o funil de dano consome na entrada (vale um golpe só).
static var _tower_stamp_frame := -1

## Referência ao número que esta tropa tem no ar agora, pra fusão (ver _merge).
const MERGE_REF_FIELD := "dmg_number_ref"

var game: Node2D
var _items: Array = []


func _init(match_node: Node2D) -> void:
	game = match_node


func active() -> bool:
	return TUNING.enabled and (HealthBarSettings.show_damage_troops or HealthBarSettings.show_damage_towers)


static func mark_tower_hit() -> void:
	_tower_stamp_frame = Engine.get_process_frames()


## Consome o carimbo: torre se ele é deste quadro, senão tropa.
static func take_source() -> String:
	if _tower_stamp_frame == Engine.get_process_frames():
		_tower_stamp_frame = -1
		return SOURCE_TORRE
	return SOURCE_TROPA


static func source_shown(source: String) -> bool:
	if source == SOURCE_TORRE:
		return HealthBarSettings.show_damage_towers
	return HealthBarSettings.show_damage_troops


func has_any() -> bool:
	return not _items.is_empty()


func clear() -> void:
	for item in _items:
		item["alive"] = false
	_items.clear()


## `raw_amount` está na escala INTERNA (já multiplicada por DAMAGE_SCALE) — é o
## mesmo inteiro que sai do HP dos membros. A conversão pra texto é no desenho.
func push_troop(troop: Dictionary, raw_amount: int, kind: String = KIND_HIT, source: String = SOURCE_TROPA) -> void:
	if not active() or raw_amount <= 0 or not source_shown(source):
		return
	var world: Vector2 = game.troop_system._troop_world_position(troop)
	if _merge(troop, raw_amount, kind, world, source):
		return
	var item := {
		"pos": world + Vector2(0.0, TUNING.spawn_offset_y),
		"amount": raw_amount,
		"kind": kind,
		"age": 0.0,
		"drift": randf_range(-TUNING.drift_pixels, TUNING.drift_pixels),
		"alive": true,
		# De QUEM é a tropa que apanhou — a cor sai daqui (ver _color_of).
		"team": str(troop.get("team", "")),
		"source": source,
	}
	troop[MERGE_REF_FIELD] = item
	_items.append(item)
	_trim()


## Golpe na MESMA tropa dentro da janela: soma no número que já está no ar e
## faz ele estourar de novo, em vez de abrir um segundo número por cima.
func _merge(troop: Dictionary, raw_amount: int, kind: String, world: Vector2, source: String) -> bool:
	if TUNING.merge_seconds <= 0.0:
		return false
	var ref: Variant = troop.get(MERGE_REF_FIELD, null)
	if typeof(ref) != TYPE_DICTIONARY:
		return false
	var item: Dictionary = ref
	# "alive" em vez de _items.has(item): Dictionary compara por VALOR, então
	# dois números iguais no ar dariam falso positivo. O dono do número apaga a
	# bandeira quando ele sai da lista.
	if not bool(item.get("alive", false)):
		return false
	if str(item.kind) != kind or float(item.age) > TUNING.merge_seconds:
		return false
	# Tropa e torre não se somam: cada fonte tem tom e chave próprios.
	if str(item.get("source", SOURCE_TROPA)) != source:
		return false
	item["amount"] = int(item.amount) + raw_amount
	# Volta pro começo do estouro: a soma precisa ser VISTA acontecendo.
	item["age"] = 0.0
	item["pos"] = world + Vector2(0.0, TUNING.spawn_offset_y)
	return true


func _trim() -> void:
	var ceiling: int = TUNING.max_active if PerformanceGovernor.quality_level == 0 else TUNING.max_active_low_end
	while _items.size() > maxi(ceiling, 1):
		var dropped: Dictionary = _items[0]
		dropped["alive"] = false
		_items.pop_front()


func update(delta: float) -> void:
	if _items.is_empty():
		return
	var index := _items.size() - 1
	while index >= 0:
		var item: Dictionary = _items[index]
		item["age"] = float(item.age) + delta
		if float(item.age) >= TUNING.life_seconds:
			item["alive"] = false
			_items.remove_at(index)
		index -= 1


func draw(canvas: CanvasItem) -> void:
	if _items.is_empty():
		return
	var font: Font = GameLogo.pixel_font()
	if font == null:
		font = ThemeDB.fallback_font
	for item in _items:
		_draw_item(canvas, font, item)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_item(canvas: CanvasItem, font: Font, item: Dictionary) -> void:
	var kind := str(item.kind)
	var life: float = maxf(TUNING.life_seconds, 0.01)
	var t: float = clampf(float(item.age) / life, 0.0, 1.0)
	var alpha: float = 1.0
	if t > TUNING.fade_start:
		alpha = 1.0 - (t - TUNING.fade_start) / maxf(1.0 - TUNING.fade_start, 0.01)
	alpha = clampf(alpha, 0.0, 1.0)
	if alpha <= 0.0:
		return
	# Sobe desacelerando (o pulo do RPG): rápido no começo, parando no fim.
	var rise: float = TUNING.rise_pixels * (1.0 - pow(1.0 - t, 2.2))
	var pos: Vector2 = Vector2(item.pos) + Vector2(float(item.drift) * t, -rise)
	# ESTOURO: zoom de transform, nunca font_size animado (vaza atlas de glifo).
	var pop: float = 1.0
	if TUNING.pop_seconds > 0.0 and float(item.age) < TUNING.pop_seconds:
		var p: float = float(item.age) / TUNING.pop_seconds
		pop = lerpf(TUNING.pop_scale, 1.0, p * p)
	var size: int = TUNING.font_size
	var text := _text_of(item)
	var color := _color_of(item)
	color.a = alpha
	var outline := TUNING.color_outline
	outline.a = alpha
	var measured: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size)
	var anchor := Vector2(-measured.x * 0.5, font.get_ascent(size) * 0.5)
	canvas.draw_set_transform(pos, 0.0, Vector2(pop, pop))
	if TUNING.outline_size > 0:
		canvas.draw_string_outline(font, anchor, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, TUNING.outline_size, outline)
	canvas.draw_string(font, anchor, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


func _text_of(item: Dictionary) -> String:
	var shown: int = maxi(roundi(float(int(item.amount)) * TUNING.display_scale), 1)
	if str(item.kind) == KIND_CURA:
		return "+" + str(shown)
	return str(shown)


## Uma cor por TIME (pedido do usuário 2026-09-13: quatro cores de dano no ar
## viraram bagunça). O tipo do golpe continua contado pelo VFX no corpo; aqui
## só interessa de quem é a tropa que apanhou. Cura fica fora do esquema nos
## dois modos — ela não é dano.
## ver docs/notas/troops__damage_numbers.md#color-by-team
func _color_of(item: Dictionary) -> Color:
	var kind := str(item.kind)
	if kind == KIND_CURA:
		return TUNING.color_cura
	var base: Color
	if not TUNING.color_by_team:
		match kind:
			KIND_FOGO: base = TUNING.color_fogo
			KIND_ACIDO: base = TUNING.color_acido
			_: base = TUNING.color_hit
	else:
		base = TUNING.color_p1 if str(item.get("team", "")) == "blue" else TUNING.color_p2
	# QUEM BATEU: torre clareia, tropa escurece (ver #source na nota).
	if str(item.get("source", SOURCE_TROPA)) == SOURCE_TORRE:
		return base.lightened(TUNING.tower_lighten)
	return base.darkened(TUNING.troop_darken)
