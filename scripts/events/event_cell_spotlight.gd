extends RefCounted
class_name EventCellSpotlight
## event_cell_spotlight.gd — O BRILHO da célula do evento (2026-09-09).
## ver docs/notas/events__event_cell_spotlight.md#cabecalho

const SCENE := preload("res://scenes/events/destaque.tscn")

## Uma casa ABAIXO do ícone do evento: o brilho é o chão da célula, o ícone é a
## coisa em cima dele. Somado ao z do marcador, nunca chapado num valor fixo.
const Z_BELOW_EVENT := -1

## Nó vivo do brilho enquanto uma célula de evento está no mapa; null quando não há.
var node: Node2D = null


## Acende (ou remaneja) o brilho na posição da célula.
## `event_z` é o z_index do ícone do evento — o brilho entra logo abaixo dele.
func show_at(game: Node2D, world_position: Vector2, event_z: int) -> void:
	if node == null or not is_instance_valid(node):
		node = SCENE.instantiate() as Node2D
		node.name = "EventCellSpotlight"
		_preload_particles(node)
		game.add_child(node)
	node.z_index = event_z + Z_BELOW_EVENT
	node.position = world_position
	node.visible = true


## O evento nasce COM O MUNDO PARADO (ver EventStage.begin: Engine.time_scale = 0),
## e com delta zero um CPUParticles2D nunca emite a primeira partícula — o brilho
## sairia invisível justo na janela que manda "CORRA PRO BRILHO!". `preprocess`
## simula o tempo de uma vida inteira no instante em que a emissão começa, então o
## campo de partículas já nasce cheio. Mesma armadilha de [[feedback_frozen_block_wall_clock]].
func _preload_particles(root: Node2D) -> void:
	for child in root.get_children():
		var particles := child as CPUParticles2D
		if particles != null:
			particles.preprocess = maxf(particles.preprocess, particles.lifetime)


## Apaga o brilho.
func hide() -> void:
	if node != null and is_instance_valid(node):
		node.queue_free()
	node = null
