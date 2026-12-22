extends Control
class_name ActionButtonAccent
## action_button_accent.gd — o ANEL DE COR e o SELO DE FORMA dos quatro botões
## de ação do dock direito (2026-09-05, pedido do usuário: "os ícones não dão a
## entender o que eles realmente são... tô pensando em ícones genéricos tipo X
## pra interromper").
## ver docs/notas/ui__action_button_accent.md#cabecalho

const TUNING: ActionButtonTuning = preload("res://tuning/action_button_tuning.tres")

## Altura da tarja preta do nome no rodapé do botão — o selo tem que parar ACIMA dela…
## ver docs/notas/ui__action_button_accent.md#name-band-h
const NAME_BAND_H := 25.0
const BADGE_MARGIN := 5.0

enum Glyph { MASK, FLAG, SEAL, CROSS, GATHER }

## action (chave de TowerStats.ACTION_ICONS / MatchUI.action_nodes) -> glifo.
const ACTION_GLYPH := {
	"feint": Glyph.MASK,
	"capture": Glyph.FLAG,
	"profane": Glyph.SEAL,
	"interrupt": Glyph.CROSS,
	"hold": Glyph.GATHER,
	# -1 = sem selo (os selos estão desligados desde 2026-09-05 e estes dois
	# nasceram depois disso).
	"upgrade": -1,
	"send": -1,
}

var accent: Color = Color.WHITE
var glyph: int = Glyph.CROSS


## Cor do verbo. Fora daqui ninguém precisa saber que existe um .tres no meio.
static func color_for(action: String) -> Color:
	match action:
		"feint": return TUNING.feint_color
		"capture": return TUNING.capture_color
		"profane": return TUNING.profane_color
		"interrupt": return TUNING.interrupt_color
		"hold": return TUNING.hold_color
		"upgrade": return TUNING.upgrade_color
		"send": return TUNING.send_color
	return Color.WHITE


## Cria (ou reaproveita) o acento dentro do botão. Chamado 1x por botão, na
## cauda de MatchUI._apply_action_icon — DEPOIS do _style_dock_button, pra
## entrar como último filho e desenhar por cima do ícone e da tarja.
static func apply(btn: Button, action: String) -> void:
	var node := btn.get_node_or_null("Accent") as ActionButtonAccent
	if node == null:
		node = ActionButtonAccent.new()
		node.name = "Accent"
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(node)
	btn.move_child(node, btn.get_child_count() - 1)
	node.set_anchors_preset(Control.PRESET_FULL_RECT)
	node.offset_left = 0.0
	node.offset_top = 0.0
	node.offset_right = 0.0
	node.offset_bottom = 0.0
	node.accent = color_for(action)
	node.glyph = int(ACTION_GLYPH.get(action, Glyph.CROSS))
	node.queue_redraw()
	_tint_name(btn, "ActionName", node.accent)


## Mesmo anel, no dock ESQUERDO (2026-09-05, pedido do usuário: "padronizar, pro…
## ver docs/notas/ui__action_button_accent.md#apply-swatch
static func apply_swatch(btn: Button) -> void:
	var swatch := btn.get_node_or_null("Swatch") as ColorRect
	if swatch == null:
		return
	var node := btn.get_node_or_null("Accent") as ActionButtonAccent
	if node == null:
		node = ActionButtonAccent.new()
		node.name = "Accent"
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(node)
	btn.move_child(node, btn.get_child_count() - 1)
	node.set_anchors_preset(Control.PRESET_FULL_RECT)
	node.offset_left = 0.0
	node.offset_top = 0.0
	node.offset_right = 0.0
	node.offset_bottom = 0.0
	node.accent = swatch.color
	# Sem glifo: o selo saiu dos quatro botões de ação em 2026-09-05 por excesso
	# de informação, e nascer aqui seria trazer de volta o que acabou de sair.
	node.glyph = -1
	node.queue_redraw()
	_tint_name(btn, "NameLabel", node.accent)


## O nome do botão na cor do anel. É o mesmo par cor+palavra repetido duas vezes
## no mesmo botão — é isso que gruda a associação depois de duas partidas.
static func _tint_name(btn: Button, node_name: String, accent: Color) -> void:
	var name_label := btn.get_node_or_null(node_name) as Label
	if name_label != null:
		name_label.add_theme_color_override("font_color", accent)


func _draw() -> void:
	_draw_ring()
	# glyph < 0 = este botão nunca quis selo (ver apply_swatch); badge_enabled =
	# o interruptor global, hoje desligado.
	if glyph >= 0 and TUNING.badge_enabled:
		_draw_badge()


## Anel por DENTRO da borda (o rect encolhe meia espessura de cada lado, senão
## o traço nasce metade fora do botão e o clip_contents come ele).
func _draw_ring() -> void:
	var w: float = TUNING.ring_width
	var rect := Rect2(Vector2(w * 0.5, w * 0.5), size - Vector2(w, w))
	draw_rect(rect, accent, false, w)


func _draw_badge() -> void:
	var s: float = TUNING.badge_size
	var origin := Vector2(
		size.x - s - BADGE_MARGIN,
		size.y - NAME_BAND_H - s - BADGE_MARGIN * 0.5
	)
	var box := Rect2(origin - Vector2(2, 2), Vector2(s + 4, s + 4))
	draw_rect(box, Color(0.02, 0.01, 0.05, TUNING.badge_backdrop_alpha), true)
	draw_rect(box, Color(accent.r, accent.g, accent.b, 0.55), false, 1.0)
	match glyph:
		Glyph.MASK: _glyph_mask(origin, s)
		Glyph.FLAG: _glyph_flag(origin, s)
		Glyph.SEAL: _glyph_seal(origin, s)
		Glyph.GATHER: _glyph_gather(origin, s)
		_: _glyph_cross(origin, s)


## Duas diagonais grossas. O "X genérico" que o usuário pediu, e o único glifo
## dos quatro que já é lido sem contexto nenhum.
func _glyph_cross(o: Vector2, s: float) -> void:
	var w: float = maxf(2.0, s * 0.18)
	var m: float = s * 0.15
	draw_line(o + Vector2(m, m), o + Vector2(s - m, s - m), accent, w)
	draw_line(o + Vector2(s - m, m), o + Vector2(m, s - m), accent, w)


## Mastro + galhardete. Bandeira fincada = território tomado — é o desenho que
## lê "capturar" sem depender do ícone de trás.
func _glyph_flag(o: Vector2, s: float) -> void:
	var w: float = maxf(2.0, s * 0.14)
	var pole_x: float = o.x + s * 0.26
	draw_line(Vector2(pole_x, o.y + s * 0.10), Vector2(pole_x, o.y + s * 0.92), accent, w)
	draw_colored_polygon(PackedVector2Array([
		Vector2(pole_x + w * 0.4, o.y + s * 0.14),
		Vector2(o.x + s * 0.88, o.y + s * 0.32),
		Vector2(pole_x + w * 0.4, o.y + s * 0.52),
	]), accent)


## Dois círculos concêntricos com uma cruz dentro: um SELO carimbado. Casa com
## a mecânica de verdade — profanar SELA a torre por N viradas (ver
## arcane_feint_match, PROFANAR_BEATS), o glifo conta a regra.
func _glyph_seal(o: Vector2, s: float) -> void:
	var c := o + Vector2(s * 0.5, s * 0.5)
	var w: float = maxf(1.5, s * 0.11)
	draw_arc(c, s * 0.40, 0.0, TAU, 24, accent, w)
	draw_arc(c, s * 0.20, 0.0, TAU, 16, accent, maxf(1.0, w * 0.7))
	draw_line(c - Vector2(s * 0.40, 0), c + Vector2(s * 0.40, 0), accent, w * 0.6)
	draw_line(c - Vector2(0, s * 0.40), c + Vector2(0, s * 0.40), accent, w * 0.6)


## Duas pontas de seta apontando UMA PRA OUTRA, com a barra no meio: o que
## vinha dos dois lados parou e está encostado. Junta agora, sai depois.
func _glyph_gather(o: Vector2, s: float) -> void:
	var mid: float = o.y + s * 0.5
	var w: float = maxf(2.0, s * 0.16)
	draw_colored_polygon(PackedVector2Array([
		Vector2(o.x + s * 0.08, mid - s * 0.26),
		Vector2(o.x + s * 0.36, mid),
		Vector2(o.x + s * 0.08, mid + s * 0.26),
	]), accent)
	draw_colored_polygon(PackedVector2Array([
		Vector2(o.x + s * 0.92, mid - s * 0.26),
		Vector2(o.x + s * 0.64, mid),
		Vector2(o.x + s * 0.92, mid + s * 0.26),
	]), accent)
	draw_line(Vector2(o.x + s * 0.5, o.y + s * 0.18), Vector2(o.x + s * 0.5, o.y + s * 0.82), accent, w)


## Rosto cheio com dois vazios de olho: máscara. Universal pra blefe, e é o
## único dos quatro que precisa ser desenhado CHEIO (contorno vira "cara", não
## "máscara").
func _glyph_mask(o: Vector2, s: float) -> void:
	draw_colored_polygon(PackedVector2Array([
		o + Vector2(s * 0.12, s * 0.18),
		o + Vector2(s * 0.88, s * 0.18),
		o + Vector2(s * 0.78, s * 0.72),
		o + Vector2(s * 0.50, s * 0.94),
		o + Vector2(s * 0.22, s * 0.72),
	]), accent)
	var hole := Color(0.02, 0.01, 0.05, 1.0)
	draw_rect(Rect2(o + Vector2(s * 0.24, s * 0.36), Vector2(s * 0.18, s * 0.14)), hole, true)
	draw_rect(Rect2(o + Vector2(s * 0.58, s * 0.36), Vector2(s * 0.18, s * 0.14)), hole, true)
	draw_rect(Rect2(o + Vector2(s * 0.40, s * 0.62), Vector2(s * 0.20, s * 0.08)), hole, true)
