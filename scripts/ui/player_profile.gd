extends Node
## Perfil local mostrado nas salas online.

signal name_changed(player_name: String)

const PROFILE_PATH := "user://player_profile.cfg"
const NAME_MAX_LENGTH := 20

var player_name := ""

func _ready() -> void:
	var config := ConfigFile.new()
	if config.load(PROFILE_PATH) == OK:
		player_name = _clean_name(str(config.get_value("profile", "name", "")))

func save_name(value: String) -> bool:
	var clean := _clean_name(value)
	if clean.is_empty():
		return false
	player_name = clean
	var config := ConfigFile.new()
	config.set_value("profile", "name", player_name)
	config.save(PROFILE_PATH)
	name_changed.emit(player_name)
	return true

## O NOME É A CONTA (2026-09-17): ranking e placar entre rivais usam esta chave.
## "Lucian" e "LUCIAN" são a mesma pessoa. Vazio = sem conta.
static func account_key(value: String) -> String:
	return value.strip_edges().to_lower()

## Garante um apelido sem perguntar nada. Quem entra com o Google recebe o
## nome de lá; o convidado ganha um sorteado e troca depois no botão NOME.
## Formulário de nome não existe mais — ver docs/notas/ui__google_prompt.md#onde-perguntar
func ensure_name() -> String:
	if not player_name.strip_edges().is_empty():
		return player_name
	save_name("JOGADOR %d" % (randi() % 9000 + 1000))
	return player_name

func my_account_key() -> String:
	return account_key(player_name)

func _clean_name(value: String) -> String:
	return value.strip_edges().substr(0, NAME_MAX_LENGTH)
