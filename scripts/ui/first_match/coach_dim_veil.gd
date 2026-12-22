extends Control
class_name CoachDimVeil
## coach_dim_veil.gd — o VÉU ESCURO da aula do combate (2026-09-13). Nasceu
## dentro da CombatCallPlaque e saiu no mesmo dia: desenhado junto com a placa,
## ele ficava POR CIMA do filminho e da setona, e apagava justamente o que a
## aula manda olhar (relato do usuário: "o ícone do núcleo sumiu, o filminho
## sumiu de escurecimento").
##
## Agora é o PRIMEIRO filho do layer da guia — tudo da aula desenha por cima —
## e ainda abre FURO nos recortes apontados (o alvo da setona no mundo, o botão
## do dock). O que escurece é o resto da tela.
##
## SEM VÉU nas etapas "watch" (FASE DE COMBATE) e "feint" (MENTIR): essas
## etapas só comentam o que já está rodando na tela. O ELE CAIU ganhou véu em
## 2026-09-25 — ele para o mundo e recorta a plaquinha dele.
## ver docs/notas/ui__first_match__coach_dim_veil.md#cabecalho

const TUNING: FirstMatchCoachTuning = preload("res://tuning/first_match_coach_tuning.tres")
const CoachChromeRef = preload("res://scripts/ui/first_match/coach_chrome.gd")

## Etapas sem véu escuro (ver cabeçalho).
const NO_DIM_STAGES := ["watch", "feint"]

var coach = null

var _amount := 0.0
var _last_ms := 0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Mesma fade da placa, no relógio de PAREDE (a aula roda com time_scale 0).
func _process(_delta: float) -> void:
	if coach == null:
		return
	var now := Time.get_ticks_msec()
	var step := clampf(float(now - _last_ms) / 1000.0, 0.0, 0.1)
	_last_ms = now
	# A etapa MENTIR "começou" quando a barra VERDADE/MENTIRA sobe (uma torre
	# armada na dock) — o MENTIR saiu da dock em 2026-09-23.
	var feint_started: bool = coach.combat_stage() == "feint" \
		and coach.game != null and coach.game.selected_action in ["tower", "feint_tower"]
	var target := 1.0 if (coach.combat_call_active() and coach.combat_stage() not in NO_DIM_STAGES \
		and not feint_started) else 0.0
	var seconds: float = TUNING.call_fade_in if target > _amount else TUNING.call_fade_out
	if seconds <= 0.0:
		_amount = target
	else:
		_amount = move_toward(_amount, target, step / seconds)
	visible = _amount > 0.001
	if visible:
		queue_redraw()


## Os recortes POUPADOS, em coordenadas de tela.
func _holes() -> Array:
	var out: Array = []
	var game = coach.game
	if game == null or not game.is_inside_tree():
		return out
	if coach.marker_active():
		var world: Rect2 = coach.marker_world_rect()
		if world.size.x > 0.0:
			var xform: Transform2D = game.get_global_transform_with_canvas()
			var box := Rect2(xform * world.position, world.size * xform.get_scale().abs())
			out.append(box.grow(TUNING.dim_hole_pad))
	# O MENU DE CONTEXTO DA TORRE entra no furo (2026-09-13): a etapa EVOLUIR
	# manda tocar na torre, e o quadrado que abre — com o botão de upgrade —
	# ficava no escuro junto com o resto.
	if game.tower_menu != null and game.tower_menu.visible:
		out.append(game.tower_menu.get_global_rect().grow(TUNING.dim_hole_pad))
	# A BARRA DO MEIO (2026-09-23) substituiu o menu na etapa EVOLUIR: tocar na
	# torre sobe a barra, e ela não pode ficar no escuro.
	if game.verb_bar != null:
		var bar: Rect2 = game.verb_bar.bar_rect()
		if bar.size.x > 0.0:
			out.append(bar.grow(TUNING.dim_hole_pad))
	var button: Rect2 = coach.marker_button_rect()
	if button.size.x > 0.0:
		out.append(button.grow(TUNING.dim_hole_pad))
	# O ANEL NO TABULEIRO (2026-09-24): aberto numa etapa da aula, ele não pode
	# ficar no escuro (a opção que a setona pulsa mora nele).
	if game.board_ring != null and game.board_ring.is_open():
		var ring: Rect2 = game.board_ring.ring_rect()
		if ring.size.x > 0.0:
			out.append(ring.grow(TUNING.dim_hole_pad))
	return out


func _draw() -> void:
	if _amount <= 0.001 or coach == null:
		return
	CoachChromeRef.draw_dim(self, Rect2(Vector2.ZERO, get_viewport_rect().size), _amount, _holes())
