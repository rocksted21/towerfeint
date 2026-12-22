extends RefCounted
class_name AccountDoorGuest
## door_guest.gd — porta CONVIDADO. Não fala com ninguém: inventa um id de
## aparelho na primeira vez e guarda. É o piso de tudo (PC, web, sem rede) e
## o que o LootLocker recebe como player_identifier.
## ver docs/notas/account__doors.md#convidado

## Id do APARELHO, não do jogador: reinstalou, virou outro convidado. É por
## isso que conta de verdade é a porta do Google.
static func device_uid(config: ConfigFile) -> String:
	var saved := str(config.get_value("conta", "uid_convidado", ""))
	if not saved.is_empty():
		return saved
	return "c_" + Crypto.new().generate_random_bytes(12).hex_encode()

static func available() -> bool:
	return true
