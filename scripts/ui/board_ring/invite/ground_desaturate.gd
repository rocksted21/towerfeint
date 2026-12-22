extends Node
## ground_desaturate.gd — CHÃO SEM COR NA JANELA (2026-09-25): o terreno perde
## cor e sobra cor pro que é peça (torres, heróis, núcleo, grid azul). É o shader
## dos adornos pendurado nas camadas de chão só enquanto a janela está aberta.
## ver docs/notas/ui__board_ring__invite__ground_desaturate.md#cabecalho
const TUNING = preload("res://tuning/invite_tuning.tres")
const SHADER: Shader = preload("res://shaders/adorno_desatura.gdshader")

var game: Node2D
var invite = null
## 0 = chão com a cor de sempre, 1 = sem cor cheio. Relógio de parede.
var _amount := 0.0
var _last_ms := 0
## Camadas que estavam SEM material (ganham o deste módulo e voltam a null).
var _plain: Array = []
## Material de adorno (compartilhado pelos dois lados) -> [saturacao, brilho] de fábrica.
var _adorno: Dictionary = {}
var _material: ShaderMaterial = null


func _process(_delta: float) -> void:
	if invite == null:
		return
	var target: float = 1.0 if (TUNING.ground_enabled and invite.on() and invite.window_open()) else 0.0
	if _amount <= 0.0 and target <= 0.0:
		_last_ms = 0
		return
	var now: int = Time.get_ticks_msec()
	var step: float = 0.0 if _last_ms == 0 else clampf(float(now - _last_ms) / 1000.0, 0.0, 0.1)
	_last_ms = now
	var seconds: float = TUNING.ground_fade_in if target > _amount else TUNING.ground_fade_out
	_amount = target if seconds <= 0.0 else move_toward(_amount, target, step / seconds)
	if _amount <= 0.0:
		if _material != null:
			_release()
		return
	if _material == null:
		_capture()
	_apply()


## Pega as camadas de chão AGORA (a cada janela: o terreno pode ter mudado).
func _capture() -> void:
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	for root_name in TurnZeroLaneDim.TERRAIN_NODES:
		var root := game.get_node_or_null(NodePath(root_name))
		if root == null:
			continue
		for layer in AdornoTint._all_layers(root):
			var mat := layer.material as ShaderMaterial
			if mat != null and mat.shader == SHADER:
				if not _adorno.has(mat):
					_adorno[mat] = [_param(mat, "saturacao"), _param(mat, "brilho")]
			elif layer.material == null:
				layer.material = _material
				_plain.append(layer)


func _apply() -> void:
	var sat: float = lerpf(1.0, TUNING.ground_saturation, _amount)
	var bri: float = lerpf(1.0, TUNING.ground_brightness, _amount)
	_material.set_shader_parameter("saturacao", sat)
	_material.set_shader_parameter("brilho", bri)
	for mat: ShaderMaterial in _adorno:
		mat.set_shader_parameter("saturacao", float(_adorno[mat][0]) * sat)
		mat.set_shader_parameter("brilho", float(_adorno[mat][1]) * bri)


## Valor de fábrica do adorno (1.0 se o parâmetro nunca foi escrito).
static func _param(mat: ShaderMaterial, key: String) -> float:
	var value = mat.get_shader_parameter(key)
	return float(value) if value != null else 1.0


## Janela fechou e o fade acabou: tudo volta ao que era (sem shader à toa).
func _release() -> void:
	for layer in _plain:
		if is_instance_valid(layer) and layer.material == _material:
			layer.material = null
	for mat: ShaderMaterial in _adorno:
		mat.set_shader_parameter("saturacao", float(_adorno[mat][0]))
		mat.set_shader_parameter("brilho", float(_adorno[mat][1]))
	_plain.clear()
	_adorno.clear()
	_material = null
