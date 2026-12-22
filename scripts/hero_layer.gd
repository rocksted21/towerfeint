extends Node2D
## Camada só pros dois heróis (ver z_index no _ready de arcane_feint_match.gd)
## — pedido do usuário 2026-08-22: o herói nascia sempre no mesmo z_index do
## tabuleiro (0), então qualquer torre no caminho (z_index 1, ghost de
## colocação 5, projétil 3) desenhava POR CIMA dele. Mesmo truque do
## world_alert_overlay.gd: um CanvasItem à parte com z_index mais alto, que só
## ver docs/notas/hero_layer.md#cabecalho

const OUTLINE_SHADER := preload("res://shaders/hero_outline.gdshader")
const HERO_OUTLINE_LAYER_SCRIPT := preload("res://scripts/hero_outline_layer.gd")
## PLACA DE NOME (2026-09-03, ver scripts/heroes/hero_nameplate_layer.gd): mais dois…
## ver docs/notas/hero_layer.md#nameplate-shader
const NAMEPLATE_SHADER := preload("res://shaders/hero_nameplate.gdshader")
const HERO_NAMEPLATE_LAYER_SCRIPT := preload("res://scripts/heroes/hero_nameplate_layer.gd")
## BOTÃO DE PULAR A REVELAÇÃO (2026-09-07, ver scripts/ui/reveal_skip_button.gd):
## nasce aqui, e não no HUD, porque ele coroa a PLACA do herói do jogador — quem
## sabe onde a cabeça dele está é a placa, e ela mora nesta camada.
const REVEAL_SKIP_BUTTON_SCRIPT := preload("res://scripts/ui/reveal_skip_button.gd")

var match_node: Node2D = null
var _blue_layer: Node2D = null
var _red_layer: Node2D = null
## ATAQUE CARREGADO: aura atrás e partículas na frente, fora do shader de contorno.
const CHARGE_LAYER_SCRIPT := preload("res://scripts/rendering/assault_charge_layer.gd")
var _charge_back: Node2D = null
var _charge_front: Node2D = null
## +MANA/+OURO: aura/pó atrás e faíscas na frente, fora do shader (ver hero_home_task_layer.gd).
const HOME_TASK_LAYER_SCRIPT := preload("res://scripts/heroes/base/hero_home_task_layer.gd")
var _task_back: Node2D = null
var _task_front: Node2D = null

func _ready() -> void:
	# A ordem dos filhos é a ordem do desenho: aura, heróis, partículas, placas.
	_charge_back = _make_charge_layer(false)
	_task_back = _make_task_layer(false)
	_blue_layer = _make_team_layer("blue", match_node.BLUE if match_node else Color.WHITE)
	_red_layer = _make_team_layer("red", match_node.RED if match_node else Color.WHITE)
	_charge_front = _make_charge_layer(true)
	_task_front = _make_task_layer(true)
	var blue_plate := _make_nameplate_layer("blue")
	var red_plate := _make_nameplate_layer("red")
	# UM botão só, na cabeça de quem JOGA. No online o time local pode ser o
	# vermelho, então a pergunta é feita ao jogo (_local_build_team) em vez de
	# "blue" chumbado — a armadilha de sempre nesta base.
	var local: String = match_node._local_build_team() if match_node else "blue"
	_make_skip_button(red_plate if local == "red" else blue_plate)

func _make_team_layer(team: String, outline_color: Color) -> Node2D:
	var layer: Node2D = HERO_OUTLINE_LAYER_SCRIPT.new()
	layer.name = "Hero_%s" % team.capitalize()
	layer.match_node = match_node
	layer.team = team
	var material := ShaderMaterial.new()
	material.shader = OUTLINE_SHADER
	material.set_shader_parameter("outline_color", outline_color)
	layer.material = material
	add_child(layer)
	return layer

## A placa do nome se redesenha SOZINHA (ela tem animação própria — flutuação,
## onda por letra, brilho corrido — e precisa de todo frame, não só dos frames
## em que o mundo mudou). Por isso não entra em queue_redraw_heroes abaixo.
func _make_nameplate_layer(team: String) -> Node2D:
	var layer: Node2D = HERO_NAMEPLATE_LAYER_SCRIPT.new()
	layer.name = "HeroName_%s" % team.capitalize()
	layer.match_node = match_node
	layer.team = team
	layer.z_index = 1
	layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var material := ShaderMaterial.new()
	material.shader = NAMEPLATE_SHADER
	layer.material = material
	add_child(layer)
	return layer

## Chamado toda vez que o resto do jogo pedia hero_layer.queue_redraw() —
## agora precisa redesenhar os DOIS filhos, não a si mesma (esta camada não
## desenha nada direto desde a divisão acima).
func queue_redraw_heroes() -> void:
	if _blue_layer:
		_blue_layer.queue_redraw()
	if _red_layer:
		_red_layer.queue_redraw()
	# O brilho da carga anda junto com o herói (só desenha algo com carga ativa).
	if _charge_back:
		_charge_back.queue_redraw()
	if _charge_front:
		_charge_front.queue_redraw()
	if _task_back:
		_task_back.queue_redraw()
	if _task_front:
		_task_front.queue_redraw()


## Camada do brilho do ataque carregado: sem material (ver assault_charge_layer.gd).
func _make_charge_layer(is_front: bool) -> Node2D:
	var layer: Node2D = CHARGE_LAYER_SCRIPT.new()
	layer.name = "AssaultCharge_%s" % ("Front" if is_front else "Back")
	layer.match_node = match_node
	layer.front = is_front
	# A aura é um degradê: filtro liso pra não escadear quando cresce.
	layer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(layer)
	return layer


## Camada do efeito do +MANA/+OURO: sem material, filtro liso pra aura (ver hero_home_task_layer.gd).
func _make_task_layer(is_front: bool) -> Node2D:
	var layer: Node2D = HOME_TASK_LAYER_SCRIPT.new()
	layer.name = "HomeTask_%s" % ("Front" if is_front else "Back")
	layer.match_node = match_node
	layer.front = is_front
	# Atrás: aura em degradê (liso). Frente: barra, faíscas e o MEDITANDO (pixel, nítido).
	layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if is_front else CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(layer)
	return layer


## O botão não tem material próprio (nada de shader: é moldura e uma palavra) e fica…
## ver docs/notas/hero_layer.md#make-skip-button
func _make_skip_button(plate: Node2D) -> Node2D:
	if plate == null:
		return null
	var button: Node2D = REVEAL_SKIP_BUTTON_SCRIPT.new()
	button.name = "RevealSkipButton"
	button.match_node = match_node
	button.plate = plate
	add_child(button)
	return button
