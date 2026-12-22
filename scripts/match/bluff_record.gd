extends RefCounted
class_name BluffRecord
## bluff_record.gd — A FICHA DO RIVAL (2026-09-23): quantas MENTIRAS de cada
## time já se resolveram NESTA partida. Só conta blefe RESOLVIDO — o que está
## de pé nunca entra. As obras de verdade não contam: já estão no campo.
## ver docs/notas/match__bluff_record.md#cabecalho

var game: Node2D
var _lie := {"blue": 0, "red": 0}
## Beat em que cada time revelou um blefe. Mantém a regra OU BLEFA, OU
## INTERROMPE até o fim da virada, mesmo se o feint foi mordido e removido.
var _last_lie_beat := {"blue": -1, "red": -1}
## Célula da ÚLTIMA mentira de cada time: é de lá que a máscara voa pra dock
## (ver feint_tally_fx.gd).
var _last_cell := {"blue": Vector2i(-1, -1), "red": Vector2i(-1, -1)}


func _init(match_node: Node2D) -> void:
	game = match_node


func lies(team: String) -> int:
	return int(_lie.get(team, 0))


func last_cell(team: String) -> Vector2i:
	return _last_cell.get(team, Vector2i(-1, -1))


## Um blefe se revelou: ignorado, abandonado ou mordido.
func on_lie(team: String, cell: Vector2i = Vector2i(-1, -1)) -> void:
	if not _lie.has(team):
		return
	_last_cell[team] = cell
	_lie[team] = lies(team) + 1
	_last_lie_beat[team] = int(game.beat) if game != null else -1


func lied_this_beat(team: String) -> bool:
	return int(_last_lie_beat.get(team, -1)) == int(game.beat) if game != null else false


## ─────────────────────────── ONLINE ───────────────────────────
## Estado que só o host escreve (padrão 1 da checklist do CLAUDE.md). A célula
## vai plana: Vector2i não atravessa o pacote.
func net_state() -> Dictionary:
	var blue_cell := last_cell("blue")
	var red_cell := last_cell("red")
	return {
		"br_bl": lies("blue"), "br_rl": lies("red"),
		"br_bc": [blue_cell.x, blue_cell.y], "br_rc": [red_cell.x, red_cell.y],
		"br_bb": int(_last_lie_beat["blue"]), "br_rb": int(_last_lie_beat["red"]),
	}


func load_net_state(snap: Dictionary) -> void:
	# A célula ANTES do número: quem vê o número subir já acha a origem certa.
	_last_cell["blue"] = _cell_from(snap.get("br_bc", null), last_cell("blue"))
	_last_cell["red"] = _cell_from(snap.get("br_rc", null), last_cell("red"))
	_lie["blue"] = int(snap.get("br_bl", lies("blue")))
	_lie["red"] = int(snap.get("br_rl", lies("red")))
	_last_lie_beat["blue"] = int(snap.get("br_bb", _last_lie_beat["blue"]))
	_last_lie_beat["red"] = int(snap.get("br_rb", _last_lie_beat["red"]))


static func _cell_from(flat: Variant, fallback: Vector2i) -> Vector2i:
	if typeof(flat) != TYPE_ARRAY or (flat as Array).size() < 2:
		return fallback
	return Vector2i(int(flat[0]), int(flat[1]))
