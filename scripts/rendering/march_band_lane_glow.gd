extends RefCounted
## march_band_lane_glow.gd — A LANE ACESA da dica de construção (2026-10-01,
## pedido dele: "mudar a cor do tile da lane... numa cor mais viva e apagando a
## outra"). Com o anel de construção aberto, o CHÃO da metade que a torre vai
## alimentar fica vivo e o da outra apaga.
##
## É shader no próprio chão, não um véu por cima: torre, tropa e adorno ficam
## iguais. Cada dupla de heróis cai num mapa diferente (terra, caverna,
## cemitério, futurista...) e cada um chama a camada da lane de um jeito, então
## o shader vai em TODO pedaço de chão do terreno e é ELE que recorta a lane
## pela posição (fileiras do campo, ver _apply). Mesmo padrão de pendurar e
## devolver o material do ground_desaturate.gd (o chão sem cor da janela).
## Números: grupo "Lane acesa" do tuning/march_band_tuning.tres.
## ver docs/notas/troops__march_band.md#lane-acesa
const TUNING: MarchBandTuning = preload("res://tuning/march_band_tuning.tres")
const SHADER: Shader = preload("res://shaders/march_band_lane_glow.gdshader")

var _material: ShaderMaterial = null
## Pedaços de chão que estavam SEM material (ganham o deste módulo e voltam a null).
var _plain: Array = []
## 0 = chão normal, 1 = efeito cheio. Relógio de PAREDE (o congelamento zera o delta).
var _amount := 0.0
var _last_ms := 0
## Última metade pedida — guardada pra o apagar (fade-out) não trocar de lado.
var _lit_south := true


## Um passo por quadro. `cell` = a casa da dica agora ((-1,-1) = nenhuma).
func tick(game: Node2D, cell: Vector2i) -> void:
	var want: bool = TUNING.lane_glow_enabled and cell.x >= 0
	if not want and _amount <= 0.0:
		_last_ms = 0
		return
	var now: int = Time.get_ticks_msec()
	var step: float = 0.0 if _last_ms == 0 else clampf(float(now - _last_ms) / 1000.0, 0.0, 0.1)
	_last_ms = now
	if want:
		_lit_south = MarchBand.band_for_cell(game, cell) >= 0.5
	var target: float = 1.0 if want else 0.0
	var seconds: float = TUNING.lane_glow_fade_in if want else TUNING.lane_glow_fade_out
	_amount = target if seconds <= 0.0 else move_toward(_amount, target, step / seconds)
	if _amount <= 0.0:
		if _material != null:
			_release()
		return
	if _material == null:
		_capture(game)
	_apply(game, now)


## Pega os pedaços de chão AGORA (o terreno pode ter mudado desde o último anel).
func _capture(game: Node2D) -> void:
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	for root_name in TurnZeroLaneDim.TERRAIN_NODES:
		# Adorno fica de fora: tem o material de saturação dele (adorno_tint.gd).
		if str(root_name).begins_with("Adorno"):
			continue
		var root := game.get_node_or_null(NodePath(root_name))
		if root != null:
			_collect(root)


## Tudo que DESENHA chão: camada de tile e os retângulos dos mapas que pintam
## o piso com ColorRect (a caverna do Slime, o chão futurista).
func _collect(node: Node) -> void:
	for child in node.get_children():
		if child is TileMapLayer or child is ColorRect or child is TextureRect or child is Sprite2D or child is Polygon2D:
			var item := child as CanvasItem
			if item.material == null:
				item.material = _material
				_plain.append(item)
		_collect(child)


## Anel fechou e o fade acabou: o chão volta ao que era (sem shader à toa).
func _release() -> void:
	for item in _plain:
		if is_instance_valid(item) and item.material == _material:
			item.material = null
	_plain.clear()
	_material = null


func _apply(game: Node2D, now: int) -> void:
	var team: String = game._local_build_team()
	var team_color: Color = game.RED if team == "red" else game.BLUE
	var cell_size := float(game.CELL)
	# A lane são as fileiras do campo (FIELD_LANE..+FIELD_SPAN) de ponta a ponta
	# das colunas — o shader recorta por aqui, não pelo nome da camada.
	var top: float = game.ORIGIN.y + (MarchBand.row_for_band(game, 0.0) - 0.5) * cell_size
	var bottom: float = game.ORIGIN.y + (MarchBand.row_for_band(game, 1.0) + 0.5) * cell_size
	var left: float = game.ORIGIN.x - 0.5 * cell_size
	var right: float = game.ORIGIN.x + (float(game.COLS) - 0.5) * cell_size
	var split: float = (top + bottom) * 0.5 + TUNING.lane_glow_split_offset
	var xform: Transform2D = game.get_global_transform()
	var top_left: Vector2 = xform * Vector2(left, top)
	var bottom_right: Vector2 = xform * Vector2(right, bottom)
	_material.set_shader_parameter("amount", _amount)
	_material.set_shader_parameter("lit_south", 1.0 if _lit_south else 0.0)
	_material.set_shader_parameter("split_y", (xform * Vector2(0.0, split)).y)
	_material.set_shader_parameter("top_y", top_left.y)
	_material.set_shader_parameter("bottom_y", bottom_right.y)
	_material.set_shader_parameter("left_x", top_left.x)
	_material.set_shader_parameter("right_x", bottom_right.x)
	_material.set_shader_parameter("edge_soft", TUNING.lane_glow_edge_soft)
	_material.set_shader_parameter("feather", TUNING.lane_glow_feather)
	_material.set_shader_parameter("lit_gain", TUNING.lane_glow_lit_gain)
	_material.set_shader_parameter("lit_saturation", TUNING.lane_glow_lit_saturation)
	_material.set_shader_parameter("dim_gain", TUNING.lane_glow_dim_gain)
	_material.set_shader_parameter("dim_saturation", TUNING.lane_glow_dim_saturation)
	_material.set_shader_parameter("rim_color", team_color)
	_material.set_shader_parameter("rim_width", TUNING.lane_glow_rim_width)
	_material.set_shader_parameter("rim_strength", TUNING.lane_glow_rim_strength)
	_material.set_shader_parameter("flow_dir", -1.0 if team == "red" else 1.0)
	_material.set_shader_parameter("flow_clock", float(now % 3600000) / 1000.0)
	_material.set_shader_parameter("flow_strength", TUNING.lane_glow_flow_strength)
	_material.set_shader_parameter("flow_period", TUNING.lane_glow_flow_period)
	_material.set_shader_parameter("flow_speed", TUNING.lane_glow_flow_speed)
	_material.set_shader_parameter("flow_color", TUNING.lane_glow_flow_color)
