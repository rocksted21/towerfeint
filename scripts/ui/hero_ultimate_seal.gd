extends RefCounted
class_name HeroUltimateSeal
## hero_ultimate_seal.gd — o SELO do botão de ultimate: a moldura dourada que
## racha e o contador "1/1". Só isso; o brilho/pulso/partículas do botão são
## do HeroUltimateButtonFx e a regra é do HeroUltimateSystem. Arquivo próprio
## pra não engordar mais o MatchUI.gd (mesmo motivo do FX).
## ver docs/notas/ui__hero_ultimate_seal.md#cabecalho

const GOLD := Color("ffd36b")
const SPENT := Color(0.45, 0.42, 0.40)
const GameLogo = preload("res://scripts/ui/kit/game_logo.gd")
## Geometria do chip do contador, centralizado no botão. CRESCEU em
## 2026-09-20 (pedido dele: "esse número do ultimate tá meio apagado e
## pequeno, é um jogo pra celular"): antes eram 30x22 com a fonte padrão do
## tema em corpo 15 — no celular virava um borrão. Agora é a fonte pixel do
## jogo em corpo 18, e o chip é do tamanho que "1/1" pede.
const STOCK_FONT := 18
const CHIP_RECT := Rect2(-31, -17, 62, 26)

## A moldura. Panel com StyleBoxFlat de fundo transparente — só borda. Entra
## acima do ícone e da tarja de nome, abaixo dos rótulos.
static func _frame(btn: Button) -> Panel:
	var frame := btn.get_node_or_null("UltFrame") as Panel
	if frame == null:
		frame = Panel.new()
		frame.name = "UltFrame"
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0, 0, 0, 0)
		box.set_border_width_all(3)
		box.border_color = GOLD
		box.set_corner_radius_all(4)
		frame.add_theme_stylebox_override("panel", box)
		btn.add_child(frame)
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.offset_left = 1
	frame.offset_top = 1
	frame.offset_right = -1
	frame.offset_bottom = -1
	btn.move_child(frame, mini(3, btn.get_child_count() - 1))
	return frame

## O contador. Chip escuro + rótulo, no centro do botão.
static func _counter(btn: Button) -> Label:
	var chip := btn.get_node_or_null("UltStockChip") as ColorRect
	if chip == null:
		chip = ColorRect.new()
		chip.name = "UltStockChip"
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.color = Color(0, 0, 0, 0.72)
		btn.add_child(chip)
	var label := btn.get_node_or_null("UltStock") as Label
	if label == null:
		label = Label.new()
		label.name = "UltStock"
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_font_override("font", GameLogo.pixel_font())
		label.add_theme_font_size_override("font_size", STOCK_FONT)
		label.add_theme_constant_override("outline_size", 5)
		label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
		btn.add_child(label)
	for node in [chip, label]:
		node.anchor_left = 0.5
		node.anchor_right = 0.5
		node.anchor_top = 0.5
		node.anchor_bottom = 0.5
		node.offset_left = CHIP_RECT.position.x
		node.offset_right = CHIP_RECT.position.x + CHIP_RECT.size.x
		node.offset_top = CHIP_RECT.position.y
		node.offset_bottom = CHIP_RECT.position.y + CHIP_RECT.size.y
	btn.move_child(label, btn.get_child_count() - 1)
	return label

## O rompimento: 8 cacos dourados saindo da borda + a moldura sumindo.
## ver docs/notas/ui__hero_ultimate_seal.md#crack
static func _crack(btn: Button, frame: Panel) -> void:
	var parent := btn.get_parent()
	if parent == null:
		return
	var origin: Vector2 = btn.position
	var size: Vector2 = btn.size
	for i in range(8):
		var shard := ColorRect.new()
		shard.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shard.color = GOLD
		shard.size = Vector2(randf_range(6.0, 16.0), 3.0)
		shard.pivot_offset = shard.size * 0.5
		shard.z_index = 6
		# Nasce EM CIMA da borda: sorteia um ponto do perímetro do botão.
		var t := randf()
		var edge := i % 4
		var point := Vector2.ZERO
		match edge:
			0: point = Vector2(size.x * t, 0.0)
			1: point = Vector2(size.x, size.y * t)
			2: point = Vector2(size.x * t, size.y)
			_: point = Vector2(0.0, size.y * t)
		shard.position = origin + point - shard.size * 0.5
		shard.rotation = (point - size * 0.5).angle()
		parent.add_child(shard)
		# ...e cai pra FORA, girando, apagando.
		var away := (point - size * 0.5).normalized() * randf_range(18.0, 40.0)
		var tween := shard.create_tween().set_parallel(true)
		tween.tween_property(shard, "position", shard.position + away + Vector2(0, 26), 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.tween_property(shard, "rotation", shard.rotation + randf_range(-2.5, 2.5), 0.55)
		tween.tween_property(shard, "modulate:a", 0.0, 0.55)
		tween.chain().tween_callback(shard.queue_free)
	var fade := frame.create_tween()
	fade.tween_property(frame, "modulate:a", 0.0, 0.25)

## Chamada 1x por frame por MatchUI._update_hero_skill_button, DEPOIS do
## HeroUltimateButtonFx (ele mexe em btn.modulate; o contador precisa
## sobreviver àquilo, por isso o rótulo usa cor própria com contorno).
static func update(btn: Button, used: bool, clock: float, left: int = -1) -> void:
	var frame := _frame(btn)
	var label := _counter(btn)
	# Com o BAÚ DA ULTIMATE o estoque pode passar de 1: "2/2" (ver UltChest).
	label.text = ("%d/%d" % [left, maxi(1, left)]) if left > 1 else ("0/1" if used else "1/1")
	label.add_theme_color_override("font_color", SPENT if used else GOLD)

	var was_used: bool = btn.get_meta("_ult_seal_used", false)
	if used and not was_used:
		_crack(btn, frame)
	elif not used and was_used:
		# Só acontece em recomeço de partida com o mesmo botão em cena.
		frame.modulate.a = 1.0
	btn.set_meta("_ult_seal_used", used)

	if used:
		return
	# Disponível: a moldura respira devagar. Devagar de propósito — o pulso
	# nervoso é do FX quando está pronto pra usar; isto aqui é só o "eu existo"
	# que dura a partida inteira e não pode cansar.
	frame.modulate.a = 0.72 + 0.28 * (0.5 + 0.5 * sin(clock * 2.2))
