# vampire.gd
extends "res://scripts/player.gd"
class_name Vampire
## vampire.gd — classe Vampiro (jogável). Mecânica: furtividade/evasão —
## sobrevive evitando perigo, não aguentando mais golpe (sem cura, sem
## dano bônus, ver conversa sobre classes).
##
## CENA: Vampire.tscn instancia Scenes/Player.tscn e troca o script e o
## AnimatedSprite2D — recortado do set "Vampires1" (ver
## Tilesets/enemys/vampire-4-direction-pixel-character-sprite-pack/PNG/
## Vampires1/<Categoria>/Vampires1_<Categoria>_full.png). idle/walk/
## attack/hurt/death x down/up/side, mesmo esquema do Orc/Beholder.

@export var class_name_label: String = "Vampiro"


func _ready() -> void:
	super._ready()
	level_room_type = MapManager.RoomType.GREAT_HALL   # sobe no Salão Principal


## --- Lvl 1 (sempre ativo) — "Passos Silenciosos": não deixa ruído de
## SAÍDA na sala que ele acabou de sair (ver BoardManager.try_move). A
## entrada na sala nova continua gerando ruído normal — só a saída é
## silenciosa.
func silences_room_exit() -> bool:
	return true


## --- Lvl 2 — "Sangue Frio": enquanto ele estiver numa sala sem
## monstro, a ameaça crescente do castelo (menace, ver
## TurnManager._start_world_turn) não conta na checagem de Atenção do
## Castelo daquela sala — só o ruído já acumulado importa. Passivo,
## sempre ativo a partir do nível 2, sem gastar HP nem PA.
func calms_ambient_menace() -> bool:
	return level >= 2


## --- Lvl 3 — "Sombra entre os Salões" (uso único no jogo todo): move
## pra uma sala vizinha sem gastar PA e sem gerar ruído nenhum (nem
## saída nem entrada) — ver BoardManager.move_player_silently. Também
## foge de um monstro na sala atual sem sofrer o golpe da fuga normal
## (BoardManager.try_move/_flee_then_enter_room não entra nesse
## caminho) — é um escape "fantasma" de verdade, não só um atalho.
var _shadow_step_used: bool = false


func get_skill_actions() -> Array:
	if level < 3 or _shadow_step_used:
		return []
	var room_data: MapManager.RoomData = MapManager.get_room(current_room)
	if room_data == null:
		return []

	var actions: Array = []
	for dir in room_data.connections.keys():
		var target: Vector2i = room_data.connections[dir]
		var dir_label: String = MapManager.DIR_LABEL.get(dir, "?")
		actions.append({
			"label": "Sombra: %s" % dir_label,
			"callback": func(): _do_shadow_step(dir),
		})
	return actions


## Texto curto pros cards de "Nível" do HudSidePanel (ver player.gd).
func get_level_perk_text(target_level: int) -> String:
	if target_level == 2:
		return "Sangue Frio — a Atenção do Castelo ignora a ameaça crescente na sala dele (passivo)."
	if target_level == 3:
		return "Sombra entre os Salões — move pra uma sala vizinha sem PA nem perigo, mesmo fugindo (uso único)."
	return ""


func _do_shadow_step(dir: int) -> void:
	if _shadow_step_used:
		return
	if not await BoardManager.move_player_silently(self, current_room, dir):
		return
	_shadow_step_used = true
