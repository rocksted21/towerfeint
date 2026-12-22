extends Control
class_name InterruptChargeDockPips
## interrupt_charge_dock_pips.gd — os SELOS DE CARGA dentro do botão
## INTERROMPER do dock, no lugar onde vivia o chip de custo em ouro.
## ver docs/notas/ui__interrupt_charge_dock_pips.md#cabecalho
const TUNING: ActionButtonTuning = preload("res://tuning/action_button_tuning.tres")
const ActionAccent = preload("res://scripts/ui/action_button_accent.gd")
const GameLogo = preload("res://scripts/ui/kit/game_logo.gd")
## Corpo do "2/2". Grande de propósito: é a única leitura do estoque no celular.
const STOCK_FONT := 20

var charges := 0
var slots := 0
var beats_done := 0
var beats_total := 0
var pip_flash := 0.0
var ready_flash := 0.0

## Cria/atualiza o overlay do botão. Chamado toda vez que a HUD se redesenha
## (ver MatchUI._dress_interrupt_button) — barato, e é o que mantém o selo em dia
## com a carga sem ninguém precisar assinar sinal nenhum.
static func apply(btn: Button, ammo: InterruptCharges, team: String) -> void:
	var overlay_parent := btn.get_parent()
	if overlay_parent == null:
		return
	var cost_row := btn.get_node_or_null("ActionCost") as Control
	var node_name := "InterruptChargePipsOverlay"
	var node := overlay_parent.get_node_or_null(node_name) as InterruptChargeDockPips
	if ammo == null or not ammo.tuning.enabled:
		# Sistema desligado: devolve o chip de ouro (número E tarja) e some com
		# os selos — o botão volta a ser o de antes sem nenhum outro ajuste.
		if cost_row != null:
			cost_row.visible = true
		var gold_chip := btn.get_node_or_null("CostChip") as Control
		if gold_chip != null:
			gold_chip.visible = true
		if node != null:
			node.visible = false
		return
	if cost_row != null:
		cost_row.visible = false
	if node == null:
		node = InterruptChargeDockPips.new()
		node.name = node_name
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
		overlay_parent.add_child(node)
	# IRMÃO do botão, não filho: a tonalidade cinza de botão desabilitado não
	# deve apagar a leitura do estoque. Reposiciona todo quadro para acompanhar
	# a geometria da dock e fica por cima dos controles do botão.
	node.anchor_left = 0.0
	node.anchor_top = 0.0
	node.anchor_right = 0.0
	node.anchor_bottom = 0.0
	node.offset_left = btn.position.x
	node.offset_top = btn.position.y
	node.offset_right = btn.position.x + btn.size.x
	node.offset_bottom = btn.position.y + btn.size.y
	if node.get_index() != overlay_parent.get_child_count() - 1:
		overlay_parent.move_child(node, overlay_parent.get_child_count() - 1)
	# A arte fica alinhada ao botão para desenhar a recarga no topo e as cargas
	# disponíveis no rodapé, acima da faixa do nome.
	var gap := 3.0
	# A TARJA PRETA do chip de preço (o ColorRect "CostChip" que MatchUI cria)
	# some junto com o número: ela tem o tamanho do preço e, sem nada dentro,
	# vira um buraco preto no canto do botão.
	var chip := btn.get_node_or_null("CostChip") as Control
	if chip != null:
		chip.visible = false
	# O ícone mantém o espaço da régua superior; o novo contador fica embaixo,
	# acima do nome, sem deslocar nem cobrir o rótulo.
	var icon := btn.get_node_or_null("IconFace") as Control
	if icon != null:
		icon.offset_top = gap + TUNING.charge_meter_height + 1.0
	node.visible = true
	node.charges = ammo.charges(team)
	node.slots = ammo.tuning.max_charges
	# Medidor em viradas INTEIRAS, igual ao da placa (ver InterruptChargePips)…
	# ver docs/notas/ui__interrupt_charge_dock_pips.md#left
	var left: int = ammo.cooldown_left(team)
	node.beats_total = maxi(1, ammo.tuning.recharge_beats)
	node.beats_done = node.beats_total if left <= 0 else clampi(node.beats_total - left, 0, node.beats_total)
	node.pip_flash = ammo.pip_flash(team)
	node.ready_flash = ammo.ready_flash(team)
	node.queue_redraw()

func _draw() -> void:
	if beats_total <= 0 or size.x <= 0.0:
		return
	# Cor do recurso, a mesma do anel do botão e dos selos da plaquinha — é ela que diz…
	# ver docs/notas/ui__interrupt_charge_dock_pips.md#bloco-5
	var accent: Color = InterruptChargePips.mark_color()
	var meter_on: Color = accent
	# Os espaços ainda por preencher precisam continuar visíveis quando a ação
	# está bloqueada; usa-se vermelho escuro sólido em vez de baixar a opacidade.
	var meter_off: Color = accent.darkened(0.48)
	var inset := 3.0
	var meter_top := 3.0
	draw_rect(Rect2(Vector2(inset, meter_top), Vector2(size.x - inset * 2.0, TUNING.charge_meter_height)), Color(0, 0, 0, 0.9), true)
	InterruptChargePips.draw_meter(self, inset + 1.0, meter_top + 1.0, size.x - inset * 2.0 - 2.0, TUNING.charge_meter_height - 2.0, beats_done, beats_total, meter_on, meter_off, pip_flash, ready_flash)
	_draw_stock_pips(accent)


## O ESTOQUE, em número: "2/2" grande, na fonte do jogo (2026-09-20, pedido
## dele: "não dá pra ser visto direito do celular, tira esse desenho e coloca
## 2/2 bem legível e grande"). Os pontinhos morreram aqui — eram 13px de
## diâmetro num botão que se olha de relance, com o celular na mão.
func _draw_stock_pips(accent: Color) -> void:
	if slots <= 0:
		return
	var font: Font = GameLogo.pixel_font()
	var text := "%d/%d" % [charges, slots]
	var text_w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, STOCK_FONT).x
	var plaque := Rect2(
		Vector2((size.x - text_w - 10.0) * 0.5, size.y - ActionAccent.NAME_BAND_H - STOCK_FONT - 8.0),
		Vector2(text_w + 10.0, STOCK_FONT + 8.0))
	draw_rect(plaque, Color(0.0, 0.0, 0.0, 0.82), true)
	var edge := accent
	edge.a = 0.88
	draw_rect(plaque, edge, false, 1.0)
	# Sem carga = o número apaga junto com a ação; a última acesa PISCA branco
	# no instante em que volta (o mesmo ready_flash dos pontinhos antigos).
	var ink: Color = accent.lerp(Color.WHITE, 0.55) if charges > 0 else accent.darkened(0.35)
	if ready_flash > 0.0:
		ink = ink.lerp(Color.WHITE, 0.8 * ready_flash)
	var baseline := Vector2(plaque.position.x + 5.0, plaque.position.y + STOCK_FONT + 1.0)
	draw_string_outline(font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1, STOCK_FONT, 4, Color(0, 0, 0, 0.95))
	draw_string(font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1, STOCK_FONT, ink)
