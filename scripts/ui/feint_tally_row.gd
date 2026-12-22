extends RefCounted
## feint_tally_row.gd — a FICHA DO RIVAL na dock (2026-09-23): a 2ª linha da
## caixa do relógio, máscara + quantas MENTIRAS de cada time já se resolveram.
## Seu lado à esquerda, o dele à direita, número na cor do time.
## ver docs/notas/ui__feint_tally_row.md#cabecalho

const NameplateText = preload("res://scripts/ui/nameplate_text.gd")
const TUNING = preload("res://tuning/feint_tally_tuning.tres")
## A máscara do MENTIR — a mesma da barra do meio (VerbBar.LIE_ICON_PATH).
const MASK := preload("res://ui/icones/botoes_ui/acao_feint.png")
const FONT_SIZE := 17
const ICON_PX := 18.0
## Respiro entre a máscara e o número dela.
const ICON_GAP := 3.0


## Desenha a linha dentro de `rect` (coordenada local do `canvas`). `fx` é o
## feint_tally_fx.gd: segura o número até a máscara pousar e diz o pulso.
static func draw(canvas: CanvasItem, game: Node2D, rect: Rect2, fx = null) -> void:
	var record = game.bluff_record
	if record == null:
		return
	for team in ["blue", "red"]:
		var count: int = fx.shown(team) if fx != null else int(record.lies(team))
		var pulse: float = fx.pulse(team) if fx != null else -1.0
		_draw_cell(canvas, game, team, count, cell_rect(game, rect, team), pulse)


## A metade do time: a sua à esquerda, a dele à direita.
static func cell_rect(game: Node2D, rect: Rect2, team: String) -> Rect2:
	var half: float = rect.size.x * 0.5
	var x: float = 0.0 if team == game._local_build_team() else half
	return Rect2(rect.position + Vector2(x, 0.0), Vector2(half, rect.size.y))


## Centro da máscara do time dentro da metade dele (é onde o voo pousa).
static func icon_center(cell: Rect2, count: int) -> Vector2:
	return Vector2(_left(cell, count) + ICON_PX * 0.5, cell.position.y + cell.size.y * 0.5)


## Onde a máscara começa: máscara + número centrados JUNTOS na metade.
static func _left(cell: Rect2, count: int) -> float:
	var text_w: float = NameplateText.measure("%d" % count, FONT_SIZE)
	return cell.position.x + (cell.size.x - (ICON_PX + ICON_GAP + text_w)) * 0.5


## ver docs/notas/ui__feint_tally_row.md#pulso
static func _draw_cell(canvas: CanvasItem, game: Node2D, team: String, count: int, cell: Rect2, pulse: float) -> void:
	var text := "%d" % count
	var text_w: float = NameplateText.measure(text, FONT_SIZE)
	var text_h: float = NameplateText.font().get_height(FONT_SIZE)
	var left: float = _left(cell, count)
	var mid_y: float = cell.position.y + cell.size.y * 0.5
	# k: 1 no pouso, batendo `pulse_blinks` vezes e morrendo até o fim do pulso.
	var k: float = 0.0
	if pulse >= 0.0:
		k = (1.0 - pulse) * (0.5 + 0.5 * cos(pulse * TAU * float(TUNING.pulse_blinks)))
	var cyan: Color = ActionButtonAccent.color_for("feint")
	if k > 0.01:
		var glow := cyan
		glow.a = TUNING.pulse_glow_alpha * k
		canvas.draw_rect(cell.grow(-1.0), glow, true)
	var icon_side: float = ICON_PX * (1.0 + (TUNING.pulse_zoom - 1.0) * 0.4 * k)
	var icon_center := Vector2(left + ICON_PX * 0.5, mid_y)
	canvas.draw_texture_rect(MASK, Rect2(icon_center - Vector2(icon_side, icon_side) * 0.5, Vector2(icon_side, icon_side)), false)
	var team_color: Color = game.BLUE if team == "blue" else game.RED
	var ink: Color = team_color.lerp(Color.WHITE, k)
	var text_center := Vector2(left + ICON_PX + ICON_GAP + text_w * 0.5, mid_y)
	# O tamanho vira ZOOM (ScaledText): corpo de fonte animado vaza atlas de glifo.
	var zoom: float = 1.0 + (TUNING.pulse_zoom - 1.0) * k
	var origin: Vector2 = text_center - Vector2(text_w, text_h) * zoom * 0.5
	if k > 0.01:
		ScaledText.draw(canvas, text, FONT_SIZE, origin, zoom, Color(0.0, 0.0, 0.0, 0.9 * k), 2.0)
	ScaledText.draw(canvas, text, FONT_SIZE, origin, zoom, ink)
