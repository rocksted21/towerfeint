extends RefCounted
class_name HeroUltimateStage
## hero_ultimate_stage.gd — a DIREÇÃO DE CENA do ultimate de herói: câmera
## (zoom + seguir o herói), tremor de tela, tarjas de cinema e a faixa com o
## nome do golpe. Nada de regra de jogo aqui — dano, alvo e cadência moram em
## scripts/heroes/hero_ultimate_system.gd, e o que cada herói FAZ mora em
## scripts/heroes/ultimates/*.gd.
## ver docs/notas/heroes__hero_ultimate_stage.md#cabecalho

## Dessatura tudo menos um círculo em volta do herói — o MESMO shader do véu da…
## ver docs/notas/heroes__hero_ultimate_stage.md#spotlight-shader
const SPOTLIGHT_SHADER := preload("res://shaders/event_spotlight.gdshader")
## O compasso da música do herói — o cartão de apresentação usa os pulsos da
## intro como marcação (ver hero_ultimate_card.gd).
const BEAT_TUNING: HeroUltimateBeatTuning = preload("res://tuning/hero_ultimate_beat_tuning.tres")
## A MOLDURA DA CENA (zoom/véu/tarja/holofote/tremor) — virou Resource em
## 2026-09-18 junto do recorte por FAIXA, e já veio mais contida.
## ver docs/notas/heroes__hero_ultimate_stage_tuning.md#cabecalho
const STAGE_TUNING: HeroUltimateStageTuning = preload("res://tuning/hero_ultimate_stage_tuning.tres")

## Faixa com o nome do golpe — mesmo estouro do "WASTED" dos emotes (ver
## EmoteSystem._show_popup), só que animado à mão aqui porque Tween anda no
## tempo do motor e a faixa precisa aparecer COM A TELA PARADA.
const BANNER_HEIGHT := 46.0
const BANNER_POP := 0.16
const BANNER_SETTLE := 0.1
const BANNER_HOLD := 1.5
const BANNER_FADE := 0.4

## Velocidades das transições (por segundo). WEIGHT é o quanto a câmera saiu
## do repouso rumo ao herói, FACTOR é o zoom em si, MIX é o véu.
const WEIGHT_SPEED := 2.6
const FACTOR_LERP := 5.0
const MIX_SPEED := 1.8
const FOLLOW_LERP := 9.0

## Tremor: quanto some por segundo e o teto (em pixel de MUNDO — 32 = uma
## célula inteira, então 7 já é um soco pesado sem virar enjoo).
const SHAKE_DECAY := 26.0

var game: Node2D

## Duas camadas, e não uma: o VÉU precisa ficar ABAIXO da HUD (layer 5, ver…
## ver docs/notas/heroes__hero_ultimate_stage.md#layer
var _layer: CanvasLayer = null
var _front_layer: CanvasLayer = null
var _veil: ColorRect = null
var _bar_top: ColorRect = null
var _bar_bottom: ColorRect = null
var _banner: Control = null
var _banner_age := 0.0
## O CARTÃO DE APRESENTAÇÃO (2026-09-07, ver hero_ultimate_card.gd). Quando ele
## existe, é ele quem mostra o nome do golpe e a faixa de nome antiga não é
## nem construída — dois tratamentos do mesmo nome competiam na mesma cena.
var _card: HeroUltimateCard = null
## Material compartilhado pelos glifos da faixa e a cor pedida (ver
## _set_banner_alpha — o `modulate` do Control sozinho não é confiável aqui).
var _banner_material: ShaderMaterial = null
var _banner_color := Color.WHITE

var _running := false
var _closing := false
var _last_ms := 0
## Segundos REAIS desde que a cena abriu. É o único relógio que anda durante o
## congelamento da entrada, então é ele que a chegada do herói usa pra se
## animar com o mundo parado (ver HeroUltimateSystem._entry_progress).
var _age := 0.0
var _shake := 0.0
## 0 = câmera no repouso, 1 = câmera inteira em cima do herói.
var _weight := 0.0
var _target_weight := 0.0
var _factor := 1.0
var _target_factor := 1.0
var _mix := 0.0
var _target_mix := 0.0
var _focus := Vector2.ZERO
var _focus_target := Vector2.ZERO

func _init(match_node: Node2D) -> void:
	game = match_node

## Segundos REAIS desde a abertura da cena (ver _age).
func age() -> float:
	return _age

## A câmera está nas mãos desta classe agora? Lido por quem mais quiser mexer
## no Camera2D pra não brigar (ninguém mexe hoje — MatchUI sai fora sozinha
## pelo kind "ultimate" —, mas a pergunta precisa ter uma resposta pública).
func owns_camera() -> bool:
	return _running

## Sobe a cena: tarjas entram, véu acende, câmera vai pro herói e o nome do golpe…
## ver docs/notas/heroes__hero_ultimate_stage.md#open
func open(title: String, color: Color, focus_world: Vector2, hero_id: String = "", entry_seconds: float = 0.0) -> void:
	_teardown()
	_running = true
	_closing = false
	_last_ms = Time.get_ticks_msec()
	_age = 0.0
	_shake = 0.0
	_weight = 0.0
	_target_weight = 1.0
	_factor = 1.0
	_target_factor = STAGE_TUNING.zoom_entry
	_mix = 0.0
	_target_mix = STAGE_TUNING.veil_entry
	_focus = game.camera_base_position
	_focus_target = focus_world
	_banner_age = 0.0
	_build_overlay(title, color, hero_id, entry_seconds)

## Fim da chegada, começo do golpe: a câmera SAI do zoom e volta pro enquadramento…
## ver docs/notas/heroes__hero_ultimate_stage.md#settle
func settle() -> void:
	if not _running:
		return
	_target_weight = 0.0
	_target_factor = 1.0
	_target_mix = STAGE_TUNING.veil_show

## Câmera segue o herói enquanto ele avança pela lane (ver
## HeroUltimateSystem._advance).
func set_focus(world_position: Vector2) -> void:
	_focus_target = world_position

## Um soco: soma tremor (com teto). Chamada pelas receitas via
## HeroUltimateFx.shake a cada golpe.
func punch(amount: float) -> void:
	_shake = minf(_shake + amount, STAGE_TUNING.shake_max)

## Baixa a cena. Não desmonta na hora: a câmera ainda tem que VOLTAR pro
## repouso e as tarjas têm que sair — o desmonte real acontece em process()
## quando tudo chegou a zero.
func close() -> void:
	if not _running:
		return
	_closing = true
	_target_weight = 0.0
	_target_factor = 1.0
	_target_mix = 0.0

## Um frame de encenação, em TEMPO REAL (ver o cabeçalho: durante o
## congelamento o delta do motor chega zerado e isto aqui não pode parar).
func process() -> void:
	if not _running:
		return
	var now := Time.get_ticks_msec()
	# Teto no delta: um engasgo de carregamento não pode fazer a câmera dar um
	# salto de meio segundo de uma vez.
	var delta: float = clampf(float(now - _last_ms) / 1000.0, 0.0, 0.1)
	_last_ms = now
	_age += delta
	# Fim de partida no meio do golpe: a tela de vitória/derrota não pode
	# nascer com a câmera presa em cima do herói.
	if game.game_over and not _closing:
		close()
	_weight = move_toward(_weight, _target_weight, delta * WEIGHT_SPEED)
	_mix = move_toward(_mix, _target_mix, delta * MIX_SPEED)
	_factor = lerpf(_factor, _target_factor, clampf(delta * FACTOR_LERP, 0.0, 1.0))
	_focus = _focus.lerp(_focus_target, clampf(delta * FOLLOW_LERP, 0.0, 1.0))
	_shake = maxf(_shake - delta * SHAKE_DECAY, 0.0)
	_update_letterbox(delta)
	# O cartão SUBSTITUI a faixa quando existe (ver _build_overlay).
	if _card != null and is_instance_valid(_card):
		if not _card.tick(delta):
			_card = null
	else:
		_update_banner(delta)
	_apply_camera()
	_apply_veil()
	if _closing and _weight <= 0.001 and _mix <= 0.001:
		_teardown()

# ─── câmera ───

func _apply_camera() -> void:
	if game.world_camera == null:
		return
	var zoom: Vector2 = game.camera_base_zoom.lerp(game.camera_base_zoom * _factor, _weight)
	var center: Vector2 = game.camera_base_position.lerp(_framed_focus(zoom), _weight)
	if _shake > 0.0:
		center += Vector2(randf_range(-_shake, _shake), randf_range(-_shake, _shake))
	game.world_camera.zoom = zoom
	game.world_camera.position = center
	if _closing and _weight <= 0.001:
		# Último frame antes do desmonte: volta EXATA ao repouso.
		# ver docs/notas/heroes__hero_ultimate_stage.md#bloco-7
		game.world_camera.zoom = game.camera_base_zoom
		game.world_camera.position = game.camera_base_position

## O herói é o alvo da câmera, mas o tabuleiro é que manda no enquadramento: com o…
## ver docs/notas/heroes__hero_ultimate_stage.md#framed-focus
func _framed_focus(zoom: Vector2) -> Vector2:
	var view: Vector2 = game.get_viewport().get_visible_rect().size
	var half: Vector2 = Vector2(view.x / (zoom.x * 2.0), view.y / (zoom.y * 2.0))
	var half_cell: float = game.CELL * 0.5
	var board_min := Vector2(game.ORIGIN.x - half_cell, game.ORIGIN.y - half_cell)
	var board_max := Vector2(
		game.ORIGIN.x + float(game.COLS - 1) * game.CELL + half_cell,
		game.ORIGIN.y + float(game.ROWS - 1) * game.CELL + half_cell
	)
	return Vector2(
		_fit_axis(_focus.x, board_min.x + half.x, board_max.x - half.x, game.camera_base_position.x),
		_fit_axis(_focus.y, board_min.y + half.y, board_max.y - half.y, game.camera_base_position.y)
	)

## Eixo já mais largo que o tabuleiro (a moldura inteira cabe): não há o que
## enquadrar, fica no repouso. Senão, prende o alvo entre as bordas.
func _fit_axis(value: float, low: float, high: float, fallback: float) -> float:
	if low > high:
		return fallback
	return clampf(value, low, high)

# ─── overlay (véu, tarjas, faixa) ───

func _build_overlay(title: String, color: Color, hero_id: String = "", entry_seconds: float = 0.0) -> void:
	# layer 4: acima do mundo (implícito 0) e do véu da relíquia (2), abaixo da
	# HUD (5). layer 6: acima de tudo, menos da tela de fim de jogo (10, ver
	# MatchUI._show_game_over_screen).
	_layer = CanvasLayer.new()
	_layer.name = "HeroUltimateStage"
	_layer.layer = 4
	game.add_child(_layer)
	_front_layer = CanvasLayer.new()
	_front_layer.name = "HeroUltimateStageFront"
	_front_layer.layer = 6
	game.add_child(_front_layer)
	_veil = ColorRect.new()
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# ColorRect nasce BRANCO OPACO no Godot 4 — quem pinta é o shader, a cor
	# do nó precisa ser transparente por via das dúvidas (mesma armadilha
	# documentada em MatchUI._make_event_dim_overlay).
	_veil.color = Color(1, 1, 1, 0)
	var material := ShaderMaterial.new()
	material.shader = SPOTLIGHT_SHADER
	_veil.material = material
	_layer.add_child(_veil)
	_bar_top = _make_bar(true)
	_bar_bottom = _make_bar(false)
	# CARTÃO: a apresentação do herói (faixa inclinada com riscos de velocidade,
	# a arte dele estourando pela direita e o nome do golpe). Ele já traz o
	# nome, então a faixa antiga não é construída neste caminho.
	if not hero_id.is_empty():
		_card = HeroUltimateCard.spawn(
			_front_layer, hero_id, title, color,
			maxf(entry_seconds, HeroUltimateSystem.FREEZE_SECONDS),
			BEAT_TUNING.beat_of(hero_id)
		)
		return
	_banner = PixelWordFont.build(title, color, BANNER_HEIGHT)
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.anchor_left = 0.5
	_banner.anchor_right = 0.5
	_banner.anchor_top = 0.5
	_banner.anchor_bottom = 0.5
	_banner.offset_left = -_banner.size.x / 2.0
	_banner.offset_right = _banner.size.x / 2.0
	# Um pouco ACIMA do meio: o centro exato é onde o herói está (a câmera
	# acabou de ir pra cima dele) e a faixa taparia justamente ele.
	_banner.offset_top = -BANNER_HEIGHT * 2.4
	_banner.offset_bottom = -BANNER_HEIGHT * 1.4
	_banner.pivot_offset = Vector2(_banner.size.x / 2.0, BANNER_HEIGHT / 2.0)
	_banner_color = color
	# Os glifos da faixa são SILHUETA preta recolorida por shader, e esse shader ESCREVE…
	# ver docs/notas/heroes__hero_ultimate_stage.md#bloco-9
	if _banner.get_child_count() > 0:
		var glyph := _banner.get_child(0) as CanvasItem
		if glyph != null:
			_banner_material = glyph.material as ShaderMaterial
	_set_banner_alpha(0.0)
	_front_layer.add_child(_banner)

func _make_bar(top: bool) -> ColorRect:
	var bar := ColorRect.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.color = Color(0.02, 0.015, 0.04, 1.0)
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
	bar.offset_top = 0.0
	bar.offset_bottom = 0.0
	_front_layer.add_child(bar)
	return bar

func _update_letterbox(delta: float) -> void:
	if _bar_top == null or _bar_bottom == null:
		return
	if not is_instance_valid(_bar_top) or not is_instance_valid(_bar_bottom):
		return
	var full: float = game.get_viewport().get_visible_rect().size.y * STAGE_TUNING.letterbox_ratio
	var target: float = 0.0 if _closing else full
	var step: float = full / maxf(STAGE_TUNING.letterbox_slide, 0.001) * delta
	var height: float = move_toward(_bar_top.offset_bottom, target, step)
	_bar_top.offset_bottom = height
	_bar_bottom.offset_top = -height

func _update_banner(delta: float) -> void:
	if _banner == null or not is_instance_valid(_banner):
		return
	_banner_age += delta
	# Estouro (nasce pequena, passa do tamanho, acomoda), segura, some. Mesma
	# curva do popup de emote — ali é Tween, aqui é na mão porque Tween anda no
	# tempo do motor e esta faixa nasce com o tempo parado.
	if _banner_age < BANNER_POP:
		var t: float = _banner_age / BANNER_POP
		_banner.scale = Vector2.ONE * lerpf(0.45, 1.14, ease(t, 0.35))
		_set_banner_alpha(minf(t * 2.0, 1.0))
		return
	if _banner_age < BANNER_POP + BANNER_SETTLE:
		var t: float = (_banner_age - BANNER_POP) / BANNER_SETTLE
		_banner.scale = Vector2.ONE * lerpf(1.14, 1.0, t)
		_set_banner_alpha(1.0)
		return
	_banner.scale = Vector2.ONE
	var held: float = _banner_age - BANNER_POP - BANNER_SETTLE
	if held < BANNER_HOLD:
		return
	var fade: float = clampf((held - BANNER_HOLD) / BANNER_FADE, 0.0, 1.0)
	_set_banner_alpha(1.0 - fade)
	if fade >= 1.0:
		_banner.queue_free()
		_banner = null
		_banner_material = null

## Ver a nota em _build_overlay: quem manda no sumiço da faixa é o alfa do…
## ver docs/notas/heroes__hero_ultimate_stage.md#set-banner-alpha
func _set_banner_alpha(alpha: float) -> void:
	if _banner == null or not is_instance_valid(_banner):
		return
	_banner.modulate = Color(1, 1, 1, alpha)
	if _banner_material != null:
		_banner_material.set_shader_parameter("word_color", Color(_banner_color.r, _banner_color.g, _banner_color.b, alpha))

func _apply_veil() -> void:
	if _veil == null or not is_instance_valid(_veil):
		return
	_veil.visible = _mix > 0.001
	if not _veil.visible:
		return
	# Centro/raio do círculo colorido em PIXEL DE TELA: a câmera está se movendo e dando…
	# ver docs/notas/heroes__hero_ultimate_stage.md#canvas-xform
	var canvas_xform := game.get_viewport().get_canvas_transform()
	# _focus, e não a posição da câmera: passado o zoom da chegada a câmera
	# volta pro repouso, mas o facho continua colado no herói andando.
	var screen_pos: Vector2 = canvas_xform * _focus
	var px_per_world: float = canvas_xform.get_scale().x
	var material: ShaderMaterial = _veil.material
	material.set_shader_parameter("spotlight_center_px", screen_pos)
	material.set_shader_parameter("spotlight_radius_px", STAGE_TUNING.spotlight_radius * px_per_world)
	material.set_shader_parameter("edge_softness_px", STAGE_TUNING.spotlight_edge * px_per_world)
	material.set_shader_parameter("mix_amount", _mix)

func _teardown() -> void:
	_running = false
	_closing = false
	_weight = 0.0
	_mix = 0.0
	_shake = 0.0
	if game.world_camera != null:
		game.world_camera.zoom = game.camera_base_zoom
		game.world_camera.position = game.camera_base_position
	if _layer != null and is_instance_valid(_layer):
		_layer.queue_free()
	if _front_layer != null and is_instance_valid(_front_layer):
		_front_layer.queue_free()
	_layer = null
	_front_layer = null
	_veil = null
	_banner_material = null
	if _card != null and is_instance_valid(_card):
		_card.dismiss()
	_card = null
	_bar_top = null
	_bar_bottom = null
	_banner = null
