extends RefCounted
## room_emotes.gd — EMOTE na sala de amigo (2026-09-25). O botão EMOTE abre os
## 4 equipados (os mesmos da partida); o escolhido estoura no meio da sala,
## nas duas telas, no lugar do nome/código. Rede: MSG_EMOTE de sempre.
## ver docs/notas/ui__lobby__room_emotes.md#cabecalho

## Espera entre dois emotes meus (a partida usa EmoteTuning, 6s; aqui é papo).
const COOLDOWN_MS := 2000
## Altura máxima da palavra (o bloco do meio tem ~3 linhas de texto).
const WORD_MAX_H := 72.0

## Abre/fecha a fileira dos 4.
static func toggle(ui: Dictionary) -> void:
	var row: HBoxContainer = ui.get("emote_row")
	if row == null:
		return
	if row.visible:
		row.visible = false
		return
	for child in row.get_children():
		child.queue_free()
	for id in Progression.equipped_emotes():
		var emote := EmoteCatalog.by_id(str(id))
		if emote.is_empty():
			continue
		var button: RailButton = RailButton.build({
			"text": str(emote.text),
			"tint": EmoteCatalog.color_of(str(id)),
			"size": Vector2(0, 52),
			"font_size": 18,
		})
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var emote_id := str(id)
		button.pressed.connect(func() -> void: fire(ui, emote_id))
		row.add_child(button)
	row.visible = true

static func fire(ui: Dictionary, emote_id: String) -> void:
	var row: Control = ui.get("emote_row")
	if row != null:
		row.visible = false
	if not NetManager.has_remote_peer():
		return
	var now := Time.get_ticks_msec()
	if now - int(ui.get("emote_at", -COOLDOWN_MS)) < COOLDOWN_MS:
		return
	ui["emote_at"] = now
	AudioManager.play_ui("Clique")
	NetManager.send_emote(emote_id)
	_pop(ui, emote_id, true)

static func receive(ui: Dictionary, emote_id: String) -> void:
	_pop(ui, emote_id, false)

## O emote estoura NO MEIO da sala, no lugar do nome/código/estado, que somem
## enquanto ele está no ar e voltam quando ele sai.
static func _pop(ui: Dictionary, emote_id: String, _mine: bool) -> void:
	var emote := EmoteCatalog.by_id(emote_id)
	var info: Control = ui.get("room_info")
	if emote.is_empty() or info == null or not info.is_inside_tree():
		return
	var old = ui.get("emote_word")
	if old != null and is_instance_valid(old):
		old.queue_free()
	var text := str(emote.text)
	var rect := info.get_global_rect()
	var h := PixelWordFont.fit_height(text, rect.size.x * 0.95, WORD_MAX_H)
	var word := PixelWordFont.build(text, EmoteCatalog.color_of(emote_id), h)
	word.mouse_filter = Control.MOUSE_FILTER_IGNORE
	word.top_level = true
	word.z_index = 20
	# Irmão do bloco (e não filho): o bloco vai a alpha 0 e levaria a palavra junto.
	info.get_parent().add_child(word)
	ui["emote_word"] = word
	word.global_position = rect.get_center() - word.size * 0.5
	word.pivot_offset = word.size * 0.5
	word.scale = Vector2.ONE * 0.4
	word.modulate = Color(1, 1, 1, 0)
	info.modulate.a = 0.0
	var tween := word.create_tween()
	tween.tween_property(word, "scale", Vector2.ONE * 1.15, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(word, "modulate", Color(1, 1, 1, 1), 0.1)
	tween.tween_property(word, "scale", Vector2.ONE, 0.08)
	tween.tween_interval(1.4)
	tween.tween_property(word, "modulate", Color(1, 1, 1, 0), 0.3)
	tween.tween_callback(func() -> void:
		if ui.get("emote_word") == word:
			ui.erase("emote_word")
			if is_instance_valid(info):
				info.create_tween().tween_property(info, "modulate:a", 1.0, 0.2)
		word.queue_free())
