extends RefCounted
## (sem class_name de propósito: quem usa faz preload — ver o consumidor.
## class_name depende do cache de classes globais do editor ter varrido o
## arquivo, e um arquivo NOVO só entra nesse cache depois de uma varredura;
## até lá o editor acusa "Identifier not declared" em quem chama.)
## net_stream_debug.gd — só diagnóstico do stream online (host -> cliente).
## ver docs/notas/net__net_stream_debug.md#cabecalho

## Quantas chaves mais pesadas do pacote listar.
const _TOP_KEYS := 3

## "chave=bytes" das _TOP_KEYS chaves mais gordas do pacote, medidas no texto cru…
## ver docs/notas/net__net_stream_debug.md#heaviest-keys
static func heaviest_keys(packet: Dictionary) -> String:
	var sizes: Array = []
	for key in packet:
		sizes.append([var_to_str(packet[key]).length(), str(key)])
	sizes.sort_custom(func(a, b): return a[0] > b[0])
	var parts: PackedStringArray = []
	for i in range(mini(_TOP_KEYS, sizes.size())):
		parts.append("%s=%dB" % [sizes[i][1], sizes[i][0]])
	return " ".join(parts)

## DENTRO de "troops_changed": quais CAMPOS de tropa pesam, somados por todas as…
## ver docs/notas/net__net_stream_debug.md#heaviest-troop-fields
static func heaviest_troop_fields(packet: Dictionary, top: int = 3) -> String:
	var entries: Array = packet.get("troops_changed", [])
	if entries.is_empty():
		return ""
	var sizes: Dictionary = {}
	var fresh := 0
	for entry in entries:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var fields: Dictionary = entry
		# Tropa que nasceu agora vem com o dicionário inteiro; um diferencial
		# normal traz meia dúzia de campos.
		if fields.size() > 8:
			fresh += 1
		for key in fields:
			var name := str(key)
			sizes[name] = int(sizes.get(name, 0)) + var_to_str(fields[key]).length() + name.length() + 4
	var ranked: Array = []
	for name in sizes:
		ranked.append([int(sizes[name]), str(name)])
	ranked.sort_custom(func(a, b): return a[0] > b[0])
	var parts: PackedStringArray = ["n=%d novas=%d" % [entries.size(), fresh]]
	for i in range(mini(top, ranked.size())):
		parts.append("%s=%dB" % [ranked[i][1], ranked[i][0]])
	return " ".join(parts)

## RTT + monitores que a própria Fusion registra no Performance. Devolve ""
## se a extensão não estiver disponível (roda em qualquer build sem quebrar).
static func fusion_report() -> String:
	if not Engine.has_singleton("Fusion"):
		return ""
	var parts: PackedStringArray = []
	var fusion: Object = Engine.get_singleton("Fusion")
	if fusion.has_method("get_rtt"):
		parts.append("rtt=%.0fms" % float(fusion.call("get_rtt")))
	for monitor in Performance.get_custom_monitor_names():
		var name := str(monitor)
		if not name.begins_with("Fusion/"):
			continue
		parts.append("%s=%.0f" % [name.trim_prefix("Fusion/"), float(Performance.get_custom_monitor(monitor))])
	return " ".join(parts)
