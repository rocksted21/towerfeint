extends RefCounted
## board_ring_option.gd — UMA opção do anel: placa de canto suave (o mesmo dos
## botões do jogo), ícone em escala inteira (64 sai 1x, 32 sai 2x) e o preço
## numa plaquinha própria embaixo, com respiro. Nasce SEM receber toque:
## a vista liga o clique no fim da entrada (ver BoardRingView.open).
## ver docs/notas/ui__board_ring__board_ring.md#opcao
const UIKit := preload("res://scripts/ui/kit/ui_kit.gd")
const GameLogo := preload("res://scripts/ui/kit/game_logo.gd")
## Trancada = cinza (o mesmo dessaturar do cenário); o preço fica de fora e segue vermelho.
const DESATURATE = preload("res://shaders/adorno_desatura.gdshader")

## `opt`: {id, icon, glyph, price, enabled, accent, small, short}. Ver BoardRingOptions.
static func build(opt: Dictionary, tuning) -> Button:
	var side: float = tuning.small_option_size if bool(opt.get("small", false)) else tuning.option_size
	var accent: Color = opt.get("accent", tuning.build_accent)
	var btn := Button.new()
	btn.name = "RingOption"
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.clip_contents = false
	btn.custom_minimum_size = Vector2(side, side)
	btn.size = Vector2(side, side)
	btn.set_meta("ring_id", str(opt.get("id", "")))
	btn.set_meta("ring_enabled", bool(opt.get("enabled", true)))
	# Opção que o OURO destrava: quanto falta (o cofre do meio do anel acompanha).
	if opt.has("short"):
		btn.set_meta("ring_short", int(opt.get("short", 0)))
		btn.set_meta("ring_cost", int(opt.get("cost", 0)))
	btn.pivot_offset = Vector2(side, side) * 0.5
	for state in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
		btn.add_theme_stylebox_override(state, _plate(state, side, accent, tuning))
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	if bool(tuning.disabled_grey):
		var mat := ShaderMaterial.new()
		mat.shader = DESATURATE
		btn.material = mat
	_add_face(btn, opt, side, tuning)
	var price: String = str(opt.get("price", ""))
	if price != "":
		_add_price(btn, price, side, tuning, opt.get("price_color", tuning.price_color))
	set_locked(btn, not bool(opt.get("enabled", true)), tuning)
	return btn


## Trancada ou livre: CINZA opaca (`disabled_grey`) ou o alfa baixo antigo.
static func set_locked(btn: Button, locked: bool, tuning) -> void:
	if bool(tuning.disabled_grey) and btn.material is ShaderMaterial:
		btn.modulate = Color.WHITE
		set_grey(btn, 1.0 if locked else 0.0, tuning)
		return
	btn.modulate = Color(1, 1, 1, tuning.disabled_alpha if locked else 1.0)


## Quanto da opção está cinza (1 = trancada, 0 = cor cheia) — a ignição anima isto.
static func set_grey(btn: Button, amount: float, tuning) -> void:
	var mat := btn.material as ShaderMaterial
	if mat == null:
		return
	var k: float = clampf(amount, 0.0, 1.0)
	mat.set_shader_parameter("saturacao", lerpf(1.0, float(tuning.locked_saturation), k))
	mat.set_shader_parameter("brilho", lerpf(1.0, float(tuning.locked_brightness), k))


## Altura extra que o preço ocupa embaixo da placa (respiro + plaquinha) —
## a vista usa pra não deixar o número sair da tela.
static func price_band(tuning) -> float:
	return tuning.price_gap + _chip_height(tuning)


static func _chip_height(tuning) -> float:
	return float(tuning.price_font_size) + 10.0


static func _plate(state: String, side: float, accent: Color, tuning) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.set_corner_radius_all(int(tuning.option_corner))
	style.set_border_width_all(int(tuning.plate_border))
	style.anti_aliasing = true
	style.bg_color = tuning.plate_color
	style.border_color = accent
	style.shadow_color = Color(0, 0, 0, 0.45)
	style.shadow_size = 4
	match state:
		"hover":
			style.bg_color = tuning.plate_color.lightened(0.12)
			style.shadow_color = Color(accent.r, accent.g, accent.b, 0.55)
			style.shadow_size = 9
		"pressed", "hover_pressed":
			style.bg_color = tuning.plate_color.darkened(0.3)
			style.border_color = accent.lightened(0.35)
	return style


## Ícone (PNG em escala inteira) ou glifo pixel (o "!" do EMOTE).
static func _add_face(btn: Button, opt: Dictionary, side: float, tuning) -> void:
	var glyph: String = str(opt.get("glyph", ""))
	if glyph != "":
		var height: float = side * 0.52
		var word := PixelWordFont.build(glyph, opt.get("glyph_color", tuning.build_accent), height)
		word.mouse_filter = Control.MOUSE_FILTER_IGNORE
		word.position = (Vector2(side, side) - word.size) * 0.5
		# Cinza da trancada vale pro glifo também (letra a letra são filhos dele).
		word.use_parent_material = true
		for letter in word.get_children():
			if letter is CanvasItem:
				letter.use_parent_material = true
		btn.add_child(word)
		return
	var path: String = str(opt.get("icon", ""))
	if path == "" or not ResourceLoader.exists(path):
		return
	var tex: Texture2D = load(path)
	var icon := TextureRect.new()
	icon.name = "IconFace"
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.texture = tex
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var px: float = _icon_side(tex, minf(tuning.icon_px, side - 10.0))
	icon.size = Vector2(px, px)
	icon.position = (Vector2(side, side) - icon.size) * 0.5
	# Cinza da trancada pega o ícone junto (o preço NÃO: ele segue vermelho).
	icon.use_parent_material = true
	btn.add_child(icon)


## Maior lado inteiro (1x, 2x, 3x...) que cabe em `room`; arte maior que o
## espaço encolhe inteira (raro: a família de botões é 32 ou 64).
static func _icon_side(tex: Texture2D, room: float) -> float:
	var native: float = maxf(float(tex.get_width()), float(tex.get_height()))
	if native <= 0.0:
		return room
	if native > room:
		return room
	return native * floorf(room / native)


static func _add_price(btn: Button, text: String, side: float, tuning, color: Color) -> void:
	var label := Label.new()
	label.name = "Price"
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.text = UIKit.fold_accents(text)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var font: Font = GameLogo.pixel_font()
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", tuning.price_font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_constant_override("outline_size", 5)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	# Plaquinha escura só do tamanho do número, SEPARADA da placa pelo respiro:
	# o número não disputa mais espaço com o ícone.
	var chip := StyleBoxFlat.new()
	chip.bg_color = tuning.price_backdrop
	chip.set_corner_radius_all(6)
	label.add_theme_stylebox_override("normal", chip)
	var text_w: float = font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, tuning.price_font_size).x
	var width: float = maxf(text_w + 16.0, 40.0)
	label.size = Vector2(width, _chip_height(tuning))
	label.position = Vector2((side - width) * 0.5, side + tuning.price_gap)
	btn.add_child(label)
