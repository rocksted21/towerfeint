extends Control
## hero_anim_lab.gd — BANCADA DE ANIMAÇÃO DOS HERÓIS.
## ver docs/notas/tools__hero_anim_lab.md#cabecalho

const UIKit := preload("res://scripts/ui/kit/ui_kit.gd")
const ImpactFrames := preload("res://scripts/data/impact_frames.gd")

## Mesmo ritmo do jogo (game.SPRITE_FPS).
const FPS := 12.0
const HERO_FRAMES := {
	"orc": {"title": "GORLAS", "path": "res://scenes/herois/Orc/spritesnovos/orc_frames.tres"},
	"infernal": {"title": "ZARAK", "path": "res://scenes/herois/Infernal/sprites/infernal_frames.tres"},
	"vampire": {"title": "VELARA", "path": "res://scenes/herois/Vampire/sprites/vampire_frames.tres"},
	"slime": {"title": "SLIME", "path": "res://scenes/herois/slime/sprites/slime_frames.tres"},
	"religiosos": {"title": "VOSSAN", "path": "res://scenes/herois/Religiosos/sprites/religiosos_frames.tres"},
}
## A tira embaixo mostra a folha inteira; este é o lado de cada miniatura.
const THUMB := 74.0
const STAGE_SCALE := 5

var _hero := "orc"
var _anim := "attack_side"
var _frames: SpriteFrames = null
var _frame := 0
var _playing := true
var _clock := 0.0

var _stage: TextureRect
var _anim_row: HBoxContainer
var _strip: HBoxContainer
var _info: Label
var _paste: Label
var _play_button: Button

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.055, 0.045, 0.09)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var column := VBoxContainer.new()
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.add_theme_constant_override("separation", 10)
	column.offset_left = 18.0
	column.offset_right = -18.0
	column.offset_top = 14.0
	column.offset_bottom = -14.0
	add_child(column)

	var heroes := HBoxContainer.new()
	heroes.add_theme_constant_override("separation", 8)
	column.add_child(heroes)
	for key in HERO_FRAMES:
		var title := str(HERO_FRAMES[key].title)
		heroes.add_child(UIKit.pill_button(title, UIKit.TINT_IDLE, Vector2(150, 44), 15, _select_hero.bind(str(key))))

	_anim_row = HBoxContainer.new()
	_anim_row.add_theme_constant_override("separation", 6)
	column.add_child(_anim_row)

	_stage = TextureRect.new()
	_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_stage.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_stage.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	column.add_child(_stage)

	_info = UIKit.label("", 18, UIKit.TINT_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	column.add_child(_info)

	var strip_scroll := ScrollContainer.new()
	strip_scroll.custom_minimum_size = Vector2(0, THUMB + 34.0)
	strip_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(strip_scroll)
	_strip = HBoxContainer.new()
	_strip.add_theme_constant_override("separation", 4)
	strip_scroll.add_child(_strip)

	var controls := HBoxContainer.new()
	controls.add_theme_constant_override("separation", 8)
	column.add_child(controls)
	controls.add_child(UIKit.pill_button("◀", UIKit.TINT_SELECTED, Vector2(76, 46), 18, _step.bind(-1)))
	_play_button = UIKit.pill_button("PAUSAR", UIKit.TINT_SELECTED, Vector2(150, 46), 15, _toggle_play)
	controls.add_child(_play_button)
	controls.add_child(UIKit.pill_button("▶", UIKit.TINT_SELECTED, Vector2(76, 46), 18, _step.bind(1)))
	controls.add_child(UIKit.pill_button("ESTE É O HIT", UIKit.TINT_GOLD, Vector2(230, 46), 15, _mark_hit))

	_paste = UIKit.label("", 15, Color(0.72, 0.98, 0.78), HORIZONTAL_ALIGNMENT_CENTER)
	column.add_child(_paste)

	_select_hero(_hero)

func _select_hero(key: String) -> void:
	_hero = key
	_frames = load(str(HERO_FRAMES[key].path)) as SpriteFrames
	_paste.text = ""
	_rebuild_anim_row()
	# Cai no ataque de lado sempre que existir: é a animação que a tabela do
	# hit descreve (ver ImpactFrames) e a única que precisa ser conferida
	# quadro a quadro.
	_select_anim("attack_side" if _frames != null and _frames.has_animation("attack_side") else _first_anim())

func _first_anim() -> String:
	if _frames == null:
		return ""
	var names := _frames.get_animation_names()
	return str(names[0]) if names.size() > 0 else ""

func _rebuild_anim_row() -> void:
	for child in _anim_row.get_children():
		child.queue_free()
	if _frames == null:
		return
	# `anim_name`, não `name`: dentro de um script de Node, `name` é a
	# propriedade do próprio nó — a variável de laço sombrearia ela.
	for anim_name in _frames.get_animation_names():
		var tint: Color = UIKit.TINT_GOLD if str(anim_name).begins_with("attack") else UIKit.TINT_IDLE
		_anim_row.add_child(UIKit.pill_button(str(anim_name).to_upper(), tint, Vector2(168, 40), 13, _select_anim.bind(str(anim_name))))

func _select_anim(name: String) -> void:
	_anim = name
	_frame = 0
	_clock = 0.0
	_paste.text = ""
	_rebuild_strip()
	_refresh()

func _frame_count() -> int:
	if _frames == null or _anim.is_empty() or not _frames.has_animation(_anim):
		return 0
	return _frames.get_frame_count(_anim)

## O quadro do hit ANOTADO HOJE, contado como o artista conta (começa em 1).
## Mesma conta de match_renderer._hero_attack_impact_frame: tabela primeiro,
## senão o padrão da casa (3/4 da folha).
func _hit_frame() -> int:
	var total := _frame_count()
	if total <= 0:
		return 0
	var fallback: int = maxi(int(round(float(total) * ImpactFrames.HERO_ATTACK_IMPACT_RATIO)), 1)
	return int(ImpactFrames.HERO_ATTACK_IMPACT_FRAMES.get(_hero, fallback))

func _is_attack() -> bool:
	return _anim.begins_with("attack")

func _rebuild_strip() -> void:
	for child in _strip.get_children():
		child.queue_free()
	var total := _frame_count()
	for i in range(total):
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", 2)
		var panel := PanelContainer.new()
		panel.name = "Panel%d" % i
		var thumb := TextureRect.new()
		thumb.texture = _frames.get_frame_texture(_anim, i)
		thumb.custom_minimum_size = Vector2(THUMB, THUMB)
		thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		thumb.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		panel.add_child(thumb)
		cell.add_child(panel)
		# Numerado a partir de 1 — é como impact_frames.gd conta e como um artista conta…
		# ver docs/notas/tools__hero_anim_lab.md#bloco-2
		cell.add_child(UIKit.label(str(i + 1), 15, Color(0.85, 0.82, 0.95), HORIZONTAL_ALIGNMENT_CENTER))
		var button := UIKit.ghost_button(Vector2(THUMB, THUMB + 22.0))
		button.pressed.connect(_goto.bind(i))
		panel.add_child(button)
		_strip.add_child(cell)

func _goto(index: int) -> void:
	_frame = index
	_playing = false
	_play_button.text = "TOCAR"
	_refresh()

func _step(delta_frames: int) -> void:
	var total := _frame_count()
	if total <= 0:
		return
	_playing = false
	_play_button.text = "TOCAR"
	_frame = posmod(_frame + delta_frames, total)
	_refresh()

func _toggle_play() -> void:
	_playing = not _playing
	_play_button.text = "PAUSAR" if _playing else "TOCAR"

func _mark_hit() -> void:
	if not _is_attack():
		_paste.text = "O hit só vale pra animação de ATAQUE — escolha attack_side."
		return
	var line := '\t"%s": %d,' % [_hero, _frame + 1]
	DisplayServer.clipboard_set(line)
	_paste.text = "COPIADO — cole em scripts/data/impact_frames.gd:   %s" % line.strip_edges()

func _process(delta: float) -> void:
	if not _playing:
		return
	var total := _frame_count()
	if total <= 0:
		return
	_clock += delta
	var step := 1.0 / FPS
	while _clock >= step:
		_clock -= step
		_frame = (_frame + 1) % total
		_refresh()

func _refresh() -> void:
	var total := _frame_count()
	if total <= 0:
		_stage.texture = null
		_info.text = "sem animação"
		return
	_stage.texture = _frames.get_frame_texture(_anim, _frame)
	_stage.custom_minimum_size = Vector2(64, 64) * STAGE_SCALE
	var hit := _hit_frame()
	var human := _frame + 1
	if _is_attack():
		var mark := "  ◀ ESTE É O HIT ANOTADO" if human == hit else ""
		_info.text = "%s  ·  quadro %d de %d  ·  hit anotado: %d%s" % [_anim.to_upper(), human, total, hit, mark]
	else:
		_info.text = "%s  ·  quadro %d de %d" % [_anim.to_upper(), human, total]
	_paint_strip(hit)

## Moldura de cada miniatura: quadro atual em azul, quadro do hit em ouro, o
## resto apagado. É a leitura que responde a pergunta da bancada de relance —
## "o machado encosta no quadro que está anotado?".
func _paint_strip(hit: int) -> void:
	for i in range(_strip.get_child_count()):
		var cell := _strip.get_child(i) as VBoxContainer
		if cell == null:
			continue
		var panel := cell.get_child(0) as PanelContainer
		if panel == null:
			continue
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.09, 0.075, 0.15)
		box.set_border_width_all(3)
		box.set_corner_radius_all(4)
		if i == _frame:
			box.border_color = UIKit.TINT_SELECTED
		elif _is_attack() and i + 1 == hit:
			box.border_color = UIKit.TINT_GOLD
		else:
			box.border_color = Color(0.2, 0.17, 0.3)
		panel.add_theme_stylebox_override("panel", box)
