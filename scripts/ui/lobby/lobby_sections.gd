extends RefCounted
class_name LobbySections
## lobby_sections.gd — quem está no ar na tela ONLINE.
##
## A tela tem DOIS assuntos que nunca aparecem juntos: a FILA (o cartaz da
## ranqueada) e a SALA DE AMIGO (criar/código/lista). Entrar numa sala apaga
## os dois e acende o painel da sala.
## ver docs/notas/ui__lobby__lobby_sections.md#cabecalho

const FILA := "fila"
const AMIGO := "amigo"

## As peças de cada lado, pelas chaves que o LobbyLayout guarda em `refs`.
const FILA_KEYS := ["banner", "fila_footer"]
const AMIGO_KEYS := ["friend"]

static func view(refs: Dictionary) -> String:
	return str(refs.get("view", FILA))

static func set_view(refs: Dictionary, novo: String) -> void:
	refs["view"] = novo
	apply(refs)

static func set_room(refs: Dictionary, state: String, is_host: bool) -> void:
	refs["room_state"] = state
	refs["room_host"] = is_host
	# Sala aberta ou cheia manda a tela de volta pro lado do amigo: é ele que
	# tem o painel da sala embaixo.
	if state != "livre":
		refs["view"] = AMIGO
	apply(refs)

## Nome com "sala" de propósito: `free` colidiria com Object.free().
static func sala_livre(refs: Dictionary) -> bool:
	return str(refs.get("room_state", "livre")) == "livre"

static func apply(refs: Dictionary) -> void:
	var livre := sala_livre(refs)
	var lado := view(refs)
	_show(refs, FILA_KEYS, livre and lado == FILA)
	_show(refs, AMIGO_KEYS, livre and lado == AMIGO)
	var current: Control = refs.get("current")
	if current != null:
		current.visible = not livre

static func _show(refs: Dictionary, keys: Array, on: bool) -> void:
	for key in keys:
		var node: Control = refs.get(key)
		if node != null:
			node.visible = on

## LISTA VIVA (2026-09-25): a vitrine só se pedia por 90s depois de aberta
## (RelayTuning.room_list_poll_window_seconds). Sala criada depois disso não
## aparecia pro amigo parado na lista. Enquanto a lista está na tela, renova.
static func keep_list_fresh(root: Node, refs: Dictionary, refresh: Callable) -> void:
	var timer := Timer.new()
	timer.wait_time = 30.0
	timer.autostart = true
	timer.timeout.connect(func() -> void:
		if view(refs) == AMIGO and sala_livre(refs):
			refresh.call())
	root.add_child(timer)
