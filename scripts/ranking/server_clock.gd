extends RefCounted
class_name ServerClock
## server_clock.gd — a HORA DO SERVIDOR, tirada do cabeçalho Date de toda
## resposta do LootLocker. Adiantar o relógio do celular não vira temporada.
## ver docs/notas/ranking__season.md#relogio-do-servidor

const MESES := ["Jan", "Feb", "Mar", "Apr", "May", "Jun",
	"Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]

## Servidor UTC menos aparelho UTC, em segundos. Só vale se `_known`.
static var _offset := 0
static var _known := false

## Já ouviu o servidor nesta sessão do app?
static func known() -> bool:
	return _known

## UTC de verdade: o do servidor se já ouviu, senão o do aparelho.
static func utc_now() -> int:
	return int(Time.get_unix_time_from_system()) + (_offset if _known else 0)

## Lê o "Date: Wed, 23 Sep 2026 17:20:00 GMT" de uma resposta HTTP.
static func absorb(headers: PackedStringArray) -> void:
	for header in headers:
		if not header.to_lower().begins_with("date:"):
			continue
		var utc := _parse_http_date(header.substr(5).strip_edges())
		if utc > 0:
			_offset = utc - int(Time.get_unix_time_from_system())
			_known = true
		return

static func _parse_http_date(text: String) -> int:
	var parts := text.split(" ", false)
	if parts.size() < 5:
		return 0
	var mes := MESES.find(parts[2]) + 1
	var hora := parts[4].split(":")
	if mes <= 0 or hora.size() < 3 or not parts[1].is_valid_int() or not parts[3].is_valid_int():
		return 0
	return int(Time.get_unix_time_from_datetime_dict({
		"year": int(parts[3]), "month": mes, "day": int(parts[1]),
		"hour": int(hora[0]), "minute": int(hora[1]), "second": int(hora[2]),
	}))
