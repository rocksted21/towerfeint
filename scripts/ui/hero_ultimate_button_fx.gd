extends RefCounted
class_name HeroUltimateButtonFx
## hero_ultimate_button_fx.gd — VFX do botão de ULTIMATE no dock esquerdo
## (LeftDock/Slot_HeroSkill). Só a APARÊNCIA do botão conforme carrega; a
## carga MORREU em 2026-09-06 (o ultimate virou um uso por partida liberado o
## jogo inteiro, ver HeroUltimateSystem.BUTTON_TITLE): sobraram DISPONÍVEL e
## GASTO — e, desde 2026-09-06, DORMINDO (tenho o uso, mas a janela dele é o
## ver docs/notas/ui__hero_ultimate_button_fx.md#cabecalho

## Textura de partícula: um pingo redondo com fade radial, gerado em código
## (GradientTexture2D) — sem depender de nenhum PNG novo no projeto. Cacheada
## 1x; toda partícula deste arquivo reusa a mesma instância.
static var _dot_texture: GradientTexture2D = null

static func release_cache() -> void:
	_dot_texture = null

static func _dot() -> GradientTexture2D:
	if _dot_texture != null:
		return _dot_texture
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1, 1, 1, 1))
	gradient.set_color(1, Color(1, 1, 1, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = gradient
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 24
	tex.height = 24
	_dot_texture = tex
	return _dot_texture

## Anel de brilho atrás do ícone (ver MatchUI._style_dock_button — o ícone mora no…
## ver docs/notas/ui__hero_ultimate_button_fx.md#glow
static func _glow(btn: Button) -> TextureRect:
	var glow := btn.get_node_or_null("UltGlow") as TextureRect
	if glow == null:
		glow = TextureRect.new()
		glow.name = "UltGlow"
		glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		glow.texture = _dot()
		glow.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		glow.material = mat
		glow.modulate.a = 0.0
		btn.add_child(glow)
		btn.move_child(glow, 0)
		glow.set_anchors_preset(Control.PRESET_FULL_RECT)
	return glow

## Partículas ambiente que vazam da dock enquanto o ultimate está PRONTO — nascem no…
## ver docs/notas/ui__hero_ultimate_button_fx.md#leak-emitter
static func _leak_emitter(btn: Button) -> CPUParticles2D:
	var parent := btn.get_parent()
	var emitter := parent.get_node_or_null("UltLeakParticles") as CPUParticles2D
	if emitter == null:
		emitter = CPUParticles2D.new()
		emitter.name = "UltLeakParticles"
		emitter.texture = _dot()
		emitter.emitting = false
		emitter.z_index = 5
		emitter.amount = 14
		emitter.lifetime = 1.1
		emitter.preprocess = 0.4
		emitter.explosiveness = 0.0
		emitter.randomness = 0.6
		emitter.direction = Vector2(0.6, -1.0).normalized()
		emitter.spread = 35.0
		emitter.gravity = Vector2(0, -18)
		emitter.initial_velocity_min = 14.0
		emitter.initial_velocity_max = 34.0
		emitter.scale_amount_min = 0.35
		emitter.scale_amount_max = 0.9
		emitter.color = Color("ffd36b")
		var fade := Gradient.new()
		fade.set_color(0, Color(1, 1, 1, 1))
		fade.set_color(1, Color(1, 1, 1, 0))
		emitter.color_ramp = fade
		parent.add_child(emitter)
	emitter.position = btn.position + btn.size * 0.5
	return emitter

## Estouro de 1x no instante em que a carga bate 100% — partículas radiais fortes num…
## ver docs/notas/ui__hero_ultimate_button_fx.md#burst
static func _burst(btn: Button) -> void:
	var parent := btn.get_parent()
	var burst := CPUParticles2D.new()
	burst.texture = _dot()
	burst.z_index = 6
	burst.one_shot = true
	burst.emitting = false
	burst.amount = 28
	burst.lifetime = 0.55
	burst.explosiveness = 0.95
	burst.direction = Vector2.RIGHT
	burst.spread = 180.0
	burst.gravity = Vector2.ZERO
	burst.initial_velocity_min = 60.0
	burst.initial_velocity_max = 150.0
	burst.scale_amount_min = 0.5
	burst.scale_amount_max = 1.3
	burst.color = Color("ffe8a8")
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 1))
	fade.set_color(1, Color(1, 1, 1, 0))
	burst.color_ramp = fade
	burst.position = btn.position + btn.size * 0.5
	parent.add_child(burst)
	burst.emitting = true
	burst.finished.connect(burst.queue_free)

	# get_meta sem chave loga erro no Godot 4; o primeiro burst de cada botão
	# naturalmente ainda não tem tween. Consultar has_meta evita poluir o
	# Output (e evita trabalho de exceção) justamente no começo da partida.
	var prev_tween: Tween = btn.get_meta("_ult_burst_tween") as Tween if btn.has_meta("_ult_burst_tween") else null
	if prev_tween != null and prev_tween.is_valid():
		prev_tween.kill()
	btn.pivot_offset = btn.size / 2.0
	btn.scale = Vector2.ONE * 1.45
	var tween := btn.create_tween()
	btn.set_meta("_ult_burst_tween", tween)
	tween.tween_property(btn, "scale", Vector2.ONE * 1.06, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

## Desliga TUDO sem tocar no estado: usada quando o botão sai de cena (a tela de…
## ver docs/notas/ui__hero_ultimate_button_fx.md#sleep
static func sleep(btn: Button) -> void:
	_glow(btn).modulate.a = 0.0
	btn.scale = Vector2.ONE
	btn.modulate = Color.WHITE
	var emitter := btn.get_parent().get_node_or_null("UltLeakParticles") as CPUParticles2D
	if emitter != null:
		emitter.emitting = false
	# O botão volta "novo" quando a preparação acabar: sem isto o _burst da
	# primeira disponibilidade já teria sido gasto na tela onde ninguém viu.
	btn.set_meta("_ult_fx_was_ready", false)

## Chamada 1x por frame por MatchUI._update_hero_skill_button.
## ver docs/notas/ui__hero_ultimate_button_fx.md#update
static func update(btn: Button, is_ready: bool, used: bool, clock: float) -> void:
	var glow := _glow(btn)
	if used:
		# Apagado de vez — sem brilho, sem pulso, sem partícula. A moldura
		# rachando e o contador em 0/1 são do HeroUltimateSeal; aqui só
		# desliga o resto e deixa o ícone cinza.
		btn.scale = Vector2.ONE
		btn.modulate = Color(0.42, 0.42, 0.48)
		glow.modulate.a = 0.0
		var used_emitter := btn.get_parent().get_node_or_null("UltLeakParticles") as CPUParticles2D
		if used_emitter != null:
			used_emitter.emitting = false
		btn.set_meta("_ult_fx_was_ready", false)
		return

	var was_ready: bool = btn.get_meta("_ult_fx_was_ready", false)
	if is_ready and not was_ready:
		_burst(btn)
	btn.set_meta("_ult_fx_was_ready", is_ready)

	if is_ready:
		# DISPONÍVEL: pulso cheio em âmbar + glow acompanhando + as partículas
		# vazando pra fora da dock.
		var pulse: float = 0.5 + 0.5 * sin(clock * 6.0)
		btn.pivot_offset = btn.size / 2.0
		btn.scale = Vector2.ONE * (1.0 + 0.06 * pulse)
		btn.modulate = Color.WHITE.lerp(Color("ffd36b"), 0.35 + 0.65 * pulse)
		glow.modulate = Color("ffd36b")
		glow.modulate.a = 0.55 + 0.35 * pulse
		_leak_emitter(btn).emitting = true
	else:
		# AINDA TENHO O USO, MAS NÃO É A HORA: fase de decisão (o ultimate só acende no…
		# ver docs/notas/ui__hero_ultimate_button_fx.md#bloco-7
		btn.scale = Vector2.ONE
		btn.modulate = Color(0.52, 0.55, 0.66)
		glow.modulate.a = 0.0
		var busy_emitter := btn.get_parent().get_node_or_null("UltLeakParticles") as CPUParticles2D
		if busy_emitter != null:
			busy_emitter.emitting = false
