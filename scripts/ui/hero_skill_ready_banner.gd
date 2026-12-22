extends Control
## hero_skill_ready_banner.gd — o aviso "SKILL PRONTA" (2026-09-28): placa ao lado do botão de
## skill quando a recarga fecha. O herói animado dentro, aura na cor da skill pulsando atrás,
## faixa de luz no topo, brilho correndo, estrelas piscando nos cantos e o botão pulando com um
## estouro de estrelas. Feito no Godot até a arte do PixelLab. Uma instância por aviso (nasce e
## morre com prazo; tudo em tween do próprio nó). Criado por hero_skill_button.gd.
## ver docs/notas/ui__hero_skill_button.md#skill-pronta
const TUNING = preload("res://tuning/hero_skill_tuning.tres")
const AvatarArt = preload("res://scripts/data/hero_avatar_art.gd")
const STAR_PATH := "res://FX/kenney_particle_pack/star_06.png"
const GLOW_PATH := "res://FX/kenney_particle_pack/light_01.png"
## Nome da skill por módulo (hero_skills.BY_HERO).
const NAMES := {"drum": "TAMBOR", "charm": "ENCANTO", "call": "CHAMADO", "fuse": "FUSÃO", "martyr": "MÁRTIR", "bark": "CASCA", "royal": "ESCUDO"}
const PORTRAIT := 72.0

var _panel: Panel
var _style: StyleBoxFlat
var _shine: ColorRect
var _glow: TextureRect
var _stars: Array = []
var _button: Control
var _hero := ""


## Monta e dispara o aviso ao lado de `button`. `skill` = id do hero_skills.
static func show_for(hud: Node, button: Control, skill: String, hero_id: String) -> void:
	var banner = load("res://scripts/ui/hero_skill_ready_banner.gd").new()
	banner._button = button
	banner._hero = hero_id
	hud.add_child(banner)
	banner._build(skill)


static func color_of(skill: String) -> Color:
	match skill:
		"drum":
			return TUNING.aura_color.lightened(0.15)
		"charm":
			return TUNING.charm_color
		"call":
			return TUNING.call_color
		"fuse":
			return TUNING.fuse_color
		"martyr":
			return TUNING.martyr_color
		"bark":
			return TUNING.bark_color
		"royal":
			return TUNING.royal_color
	return UIKit.TINT_GOLD


func _build(skill: String) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var accent := color_of(skill)
	accent.a = 1.0
	# AURA atrás de tudo: luz macia na cor da skill.
	var glow_tex: Texture2D = load(GLOW_PATH) if ResourceLoader.exists(GLOW_PATH) else null
	if glow_tex != null:
		_glow = TextureRect.new()
		_glow.texture = glow_tex
		_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_glow.stretch_mode = TextureRect.STRETCH_SCALE
		_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_glow.modulate = Color(accent.r, accent.g, accent.b, 0.0)
		add_child(_glow)
	_panel = Panel.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.clip_contents = true
	_style = StyleBoxFlat.new()
	_style.bg_color = UIKit.INK.lerp(accent, 0.22)
	_style.border_color = accent.lightened(0.2)
	_style.set_border_width_all(4)
	_style.set_corner_radius_all(UIKit.BLOCK_CORNER)
	_style.shadow_color = Color(accent.r, accent.g, accent.b, 0.7)
	_style.shadow_size = 10
	_panel.add_theme_stylebox_override("panel", _style)
	add_child(_panel)
	# Faixa de luz no topo (reflexo de vidro), dentro da borda.
	var sheen := ColorRect.new()
	sheen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheen.color = Color(1, 1, 1, 0.10)
	_panel.add_child(sheen)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 14)
	row.add_child(_portrait(accent))
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 8)
	var title := UIKit.pixel_label(Lang.t("SKILL PRONTA"), 24, UIKit.TINT_GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	title.add_theme_constant_override("outline_size", 8)
	box.add_child(title)
	var sub := UIKit.pixel_label(Lang.t(str(NAMES.get(skill, "SKILL"))), 18, accent.lightened(0.35), HORIZONTAL_ALIGNMENT_LEFT)
	sub.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	sub.add_theme_constant_override("outline_size", 6)
	box.add_child(sub)
	row.add_child(box)
	_panel.add_child(row)
	# O brilho que corre pela placa: faixa clara inclinada, cortada pela própria placa.
	_shine = ColorRect.new()
	_shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shine.color = Color(1, 1, 1, 0.45)
	_shine.rotation = deg_to_rad(20.0)
	_panel.add_child(_shine)
	# Estrelas dos cantos (piscam em sequência, ver _play).
	var star_tex: Texture2D = load(STAR_PATH) if ResourceLoader.exists(STAR_PATH) else null
	if star_tex != null:
		for i in 3:
			var star := TextureRect.new()
			star.texture = star_tex
			star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			star.stretch_mode = TextureRect.STRETCH_SCALE
			star.mouse_filter = Control.MOUSE_FILTER_IGNORE
			star.size = Vector2(26, 26)
			star.pivot_offset = star.size * 0.5
			star.scale = Vector2.ZERO
			star.modulate = accent.lightened(0.5) if i != 1 else UIKit.TINT_GOLD
			add_child(star)
			_stars.append(star)
	# O tamanho sai do texto; os containers só medem no quadro seguinte.
	await get_tree().process_frame
	if not is_instance_valid(_panel):
		return
	var need := row.get_combined_minimum_size() + Vector2(40, 24)
	_panel.size = need
	row.position = Vector2(16, 12)
	row.size = need - Vector2(32, 24)
	sheen.position = Vector2(6, 5)
	sheen.size = Vector2(need.x - 12, need.y * 0.38)
	_shine.size = Vector2(34, need.y * 2.2)
	_shine.position = Vector2(-80, -need.y * 0.6)
	_place()
	_play(accent)


## O herói animado (folha de idle, que já está carregada na partida — nada de arte nova).
func _portrait(accent: Color) -> Control:
	var frame := Control.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.custom_minimum_size = Vector2(PORTRAIT, PORTRAIT)
	var disc := Panel.new()
	disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var round_style := StyleBoxFlat.new()
	round_style.bg_color = accent.darkened(0.45)
	round_style.border_color = accent.lightened(0.3)
	round_style.set_border_width_all(3)
	round_style.set_corner_radius_all(int(PORTRAIT * 0.5))
	disc.add_theme_stylebox_override("panel", round_style)
	disc.size = Vector2(PORTRAIT, PORTRAIT)
	frame.add_child(disc)
	var art: Dictionary = AvatarArt.base_art(_hero)
	var sheet: Texture2D = AvatarArt.sheet(_hero, "idle")
	if sheet == null or art.is_empty():
		return frame
	var cell := float(art.get("frame_size", 64))
	var count := int((art.get("frames", {}) as Dictionary).get("idle", 1))
	var atlas := AtlasTexture.new()
	atlas.atlas = sheet
	atlas.region = Rect2(0, 0, cell, cell)
	var face := TextureRect.new()
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.texture = atlas
	face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.size = Vector2(PORTRAIT, PORTRAIT) * 1.15
	face.position = (Vector2(PORTRAIT, PORTRAIT) - face.size) * 0.5 + Vector2(0, -4)
	frame.add_child(face)
	# Anima a folha: um quadro a cada 0,1 s, só enquanto a placa existir.
	if count > 1:
		var step := create_tween().set_loops()
		for i in count:
			var region := Rect2(cell * float(i), 0, cell, cell)
			step.tween_callback(func(): atlas.region = region)
			step.tween_interval(0.1)
	return frame


## À direita do botão (ele mora no canto esquerdo), centrada na altura dele.
func _place() -> void:
	if _button == null or not is_instance_valid(_button):
		return
	var rect := _button.get_global_rect()
	_panel.pivot_offset = Vector2(0.0, _panel.size.y * 0.5)
	_panel.position = Vector2(rect.end.x + 18.0, rect.get_center().y - _panel.size.y * 0.5)
	_decorate()


## Aura e estrelas seguem a placa.
func _decorate() -> void:
	var r := Rect2(_panel.position, _panel.size)
	if _glow != null:
		_glow.size = r.size * Vector2(1.5, 2.4)
		_glow.position = r.get_center() - _glow.size * 0.5
	var spots := [r.position + Vector2(-6, -8), Vector2(r.end.x - 8, r.position.y - 10), Vector2(r.end.x - 20, r.end.y - 14)]
	for i in _stars.size():
		(_stars[i] as Control).position = spots[i] - (_stars[i] as Control).size * 0.5


func _process(_delta: float) -> void:
	# O botão pode andar (troca de layout); a placa vai junto. Morre se o botão sumir.
	if _button == null or not is_instance_valid(_button) or not _button.is_visible_in_tree():
		queue_free()
		return
	if _panel != null and _panel.size.x > 0.0:
		var x := _panel.position.x
		_place()
		_panel.position.x = x


func _play(accent: Color) -> void:
	var hold := float(TUNING.ready_banner_seconds)
	var rest_x := _panel.position.x
	_panel.position.x = rest_x - 48.0
	_panel.scale = Vector2(0.5, 0.5)
	_panel.modulate.a = 0.0
	# Entrada: salta da borda do botão, passa um pouco e volta.
	var enter := create_tween().set_parallel(true)
	enter.tween_property(_panel, "position:x", rest_x, 0.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	enter.tween_property(_panel, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	enter.tween_property(_panel, "modulate:a", 1.0, 0.18)
	# Aura: acende forte e fica respirando.
	if _glow != null:
		var aura := create_tween()
		aura.tween_property(_glow, "modulate:a", 0.95, 0.25)
		aura.tween_property(_glow, "modulate:a", 0.45, 0.4)
		var breathe := create_tween().set_loops(int(ceil(hold / 1.65)))
		breathe.tween_interval(0.65)
		breathe.tween_property(_glow, "modulate:a", 0.75, 0.5).set_trans(Tween.TRANS_SINE)
		breathe.tween_property(_glow, "modulate:a", 0.4, 0.5).set_trans(Tween.TRANS_SINE)
	# Brilho atravessando, duas vezes.
	var shine := create_tween()
	shine.tween_interval(0.35)
	for i in 2:
		shine.tween_property(_shine, "position:x", _panel.size.x + 50.0, 0.5).from(-80.0).set_trans(Tween.TRANS_SINE)
		shine.tween_interval(0.6)
	# Borda respirando na cor da skill.
	var edge := create_tween().set_loops(int(ceil(hold / 0.9)))
	edge.tween_property(_style, "shadow_size", 24, 0.45).set_trans(Tween.TRANS_SINE)
	edge.tween_property(_style, "shadow_size", 8, 0.45).set_trans(Tween.TRANS_SINE)
	# Estrelas piscando em sequência, girando.
	for i in _stars.size():
		var star: Control = _stars[i]
		var blink := create_tween().set_loops(int(ceil(hold / 1.2)))
		blink.tween_interval(0.25 + 0.3 * float(i))
		blink.tween_property(star, "scale", Vector2.ONE * 1.2, 0.18).set_trans(Tween.TRANS_BACK)
		blink.parallel().tween_property(star, "rotation", PI * 0.5, 0.45).as_relative()
		blink.tween_property(star, "scale", Vector2.ZERO, 0.25)
		blink.tween_interval(0.8 - 0.3 * float(i))
	# O botão dá um pulo e estoura estrelas.
	if _button != null and is_instance_valid(_button):
		_button.pivot_offset = _button.size * 0.5
		var hop := _button.create_tween()
		hop.tween_property(_button, "scale", Vector2(1.2, 1.2), 0.12).set_trans(Tween.TRANS_BACK)
		hop.tween_property(_button, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_burst(_button.get_global_rect().get_center(), accent)
	AudioManager.play_ui("Sucesso")
	# Saída: some deslizando, e o nó morre junto.
	var leave := create_tween()
	leave.tween_interval(hold)
	leave.tween_property(self, "modulate:a", 0.0, 0.35)
	leave.parallel().tween_property(_panel, "position:x", rest_x - 28.0, 0.35).set_trans(Tween.TRANS_SINE)
	leave.tween_callback(queue_free)


## Estrelas que estouram do botão (uma leva só, some até alpha 0, nasce e morre com a placa).
func _burst(at: Vector2, accent: Color) -> void:
	var tex: Texture2D = load(STAR_PATH) if ResourceLoader.exists(STAR_PATH) else null
	if tex == null:
		return
	var burst := CPUParticles2D.new()
	burst.texture = tex
	burst.position = at
	burst.one_shot = true
	burst.explosiveness = 0.9
	burst.amount = 16
	burst.lifetime = 0.9
	burst.direction = Vector2.UP
	burst.spread = 180.0
	burst.gravity = Vector2(0, 140)
	burst.initial_velocity_min = 120.0
	burst.initial_velocity_max = 240.0
	burst.scale_amount_min = 0.07
	burst.scale_amount_max = 0.16
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 1))
	ramp.set_color(1, Color(accent.r, accent.g, accent.b, 0.0))
	burst.color_ramp = ramp
	add_child(burst)
	burst.emitting = true
