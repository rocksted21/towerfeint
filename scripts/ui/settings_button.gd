extends Button
## Botão de engrenagem reaproveitado em Title/HeroSelect/MatchHUD — abre
## Options.tscn como overlay solto na raiz da árvore (ver #cabecalho).
##
## O ÍCONE É DESENHADO (2026-09-09): o glifo "⚙" (U+2699) não existe na fonte
## pixel do jogo e no CELULAR virava tofu / número de codepoint. Agora é um cog
## vetorial em _draw() — sem fonte, sem asset, nítido em qualquer tamanho e
## escala com o botão (cada cena define o custom_minimum_size).
## ver docs/notas/ui__settings_button.md#cabecalho

## Quanto do lado menor do botão o cog ocupa (raio das pontas dos dentes).
const FILL := 0.94
## Dentes.
const TEETH := 8
## Cor do ícone — clarinha, alto contraste com o fundo escuro do dock/menu.
const INK := Color(0.93, 0.94, 0.98, 0.95)

func _ready() -> void:
	pressed.connect(_on_pressed)
	UISound.wire_button(self)
	# Sem texto: o cog é desenhado. Um "⚙" aqui só reapareceria como tofu.
	text = ""
	resized.connect(queue_redraw)
	queue_redraw()

func _on_pressed() -> void:
	MenuHotkey.toggle_options()

func _draw() -> void:
	var c: Vector2 = size * 0.5
	var r: float = minf(size.x, size.y) * 0.5 * FILL
	if r <= 1.0:
		return
	var r_tip: float = r                 # ponta do dente
	var r_root: float = r * 0.74         # base do dente / borda do corpo
	var r_ring_in: float = r * 0.40      # furo central
	# DENTES: um trapézio por dente, girando em volta do centro.
	var half_w: float = deg_to_rad(360.0 / float(TEETH)) * 0.30
	for i in TEETH:
		var a: float = TAU * float(i) / float(TEETH)
		var poly := PackedVector2Array([
			c + Vector2(cos(a - half_w), sin(a - half_w)) * r_root,
			c + Vector2(cos(a - half_w * 0.6), sin(a - half_w * 0.6)) * r_tip,
			c + Vector2(cos(a + half_w * 0.6), sin(a + half_w * 0.6)) * r_tip,
			c + Vector2(cos(a + half_w), sin(a + half_w)) * r_root,
		])
		draw_colored_polygon(poly, INK)
	# CORPO: anel grosso (deixa o furo no meio sem precisar "furar" o fundo).
	var body_w: float = r_root - r_ring_in
	draw_arc(c, (r_root + r_ring_in) * 0.5, 0.0, TAU, 48, INK, body_w, true)
