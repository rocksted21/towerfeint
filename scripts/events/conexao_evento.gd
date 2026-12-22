extends Node2D
class_name ConexaoEvento
## conexao_evento.gd — arco elétrico que liga o marcador de um evento de mapa
## (RELÍQUIA / Célula de Atributo) ao herói que está parado ao lado dele
## (pedido do usuário 2026-08-30: o herói chegava na célula do evento e
## ficava plantado ali sem nenhum sinal de que estava "puxando" o prêmio).
## ver docs/notas/events__conexao_evento.md#cabecalho

## Meia-largura (eixo X local) em que os emissores foram calibrados no .tscn…
## ver docs/notas/events__conexao_evento.md#base-half-length
const BASE_HALF_LENGTH := 58.0

## Recuo de cada ponta (px). As faíscas têm comprimento próprio (a textura é
## um risco reto) e passavam do herói / do marcador; encolher o vão de
## emissão nisto aqui mantém o raio DENTRO das duas pontas.
const END_INSET := 24.0

## Cor do arco. map_event_system reatribui todo frame — fica vermelho na
## corda do P2 durante a disputa (ver _update_links). O setter joga direto
## em modulate; a piscada de brilho usa self_modulate, então as duas somam.
var tint: Color = Color.WHITE:
	set(value):
		tint = value
		modulate = value

## Ponta do marcador: normalmente o Area2D "conexao" dentro de
## EventMarker.tscn / AttributeCell.tscn. É um nó de verdade, então basta
## seguir o global_position dele (acompanha até o pulso do marcador).
var from_node: Node2D = null

## Ponta do herói: um Callable() -> Vector2 (coordenada de mundo).
## ver docs/notas/events__conexao_evento.md#to-point
var to_point: Callable = Callable()

var _emitters: Array[CPUParticles2D] = []
## base_extent_x / base_amount por emissor, lidos uma vez do .tscn.
var _base_extent: Array[float] = []
var _base_amount: Array[int] = []

func _ready() -> void:
	for child in get_children():
		if child is CPUParticles2D:
			_emitters.append(child)
			_base_extent.append(child.emission_rect_extents.x)
			_base_amount.append(child.amount)

func _process(_delta: float) -> void:
	if from_node == null or not is_instance_valid(from_node) or not to_point.is_valid():
		return
	var a: Vector2 = from_node.global_position
	var b: Vector2 = to_point.call()
	var delta_vec := b - a
	var dist := delta_vec.length()

	global_position = (a + b) * 0.5
	global_rotation = delta_vec.angle()

	# metade da distância real vira o extents.x de cada emissor (piso pequeno
	# pra não sumir quando herói e marcador quase se encostam).
	var half := maxf(dist * 0.5 * 0.88 - END_INSET, 4.0)
	var ratio := half / BASE_HALF_LENGTH
	for i in _emitters.size():
		var emitter := _emitters[i]
		emitter.emission_rect_extents.x = _base_extent[i] * ratio
		# densidade constante: nº de partículas acompanha o comprimento. Só
		# reatribui quando muda de verdade — setar `amount` realoca os buffers
		# do sistema (daria um "pop" a cada frame se fosse cego).
		var want := maxi(int(round(_base_amount[i] * ratio)), 4)
		if emitter.amount != want:
			emitter.amount = want

	# corrente instável: o brilho todo balança de leve a cada frame.
	self_modulate.a = randf_range(0.82, 1.0)
