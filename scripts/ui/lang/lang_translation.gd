extends Translation
## lang_translation.gd — o dicionário PT->EN que o Godot consulta pra TODO
## Label/Button (tradução automática do Control) e pro Lang.t() do texto
## desenhado à mão. Chave exata, depois sem acento/caixa, depois molde com
## %d/%s, depois linha a linha / fora do bbcode / entre separadores.
## ver docs/notas/ui__lang__lang_translation.md#cabecalho

## Acima disto o cache zera (texto que muda sozinho, tipo relógio, não enche a memória).
const CACHE_MAX := 2048
## Frase inteira que não é chave: tenta cada pedaço entre estes separadores.
const SEPARATORS := ["  •  ", " · ", " — "]
## Quantas vezes uma frase pode ser picada (molde dentro de molde, pedaço
## dentro de separador) antes de desistir.
const MAX_DEPTH := 3
## Buraco do molde: %d, %02d, %.1f, %s e {nome}.
const SLOT_PATTERN := "%[-+0-9.]*[dsfi]|\\{[a-z_]+\\}"
const REGEX_SPECIAL := "\\^$.|?*+()[]{}"
const FOLD := {
	"Á": "A", "À": "A", "Â": "A", "Ã": "A", "Ä": "A",
	"É": "E", "È": "E", "Ê": "E", "Ë": "E",
	"Í": "I", "Ì": "I", "Î": "I", "Ï": "I",
	"Ó": "O", "Ò": "O", "Ô": "O", "Õ": "O", "Ö": "O",
	"Ú": "U", "Ù": "U", "Û": "U", "Ü": "U",
	"Ç": "C", "Ñ": "N",
}

var _exact: Dictionary = {}
## chave normalizada -> [pt, en]
var _norm: Dictionary = {}
## {"re", "hint", "weight", "pt", "parts"}, o molde mais específico primeiro.
var _molds: Array = []
var _cache: Dictionary = {}
var _slot_re := RegEx.new()
var _letters_re := RegEx.new()
var _tag_re := RegEx.new()

func setup(table: Dictionary) -> void:
	locale = "en"
	_slot_re.compile(SLOT_PATTERN)
	_letters_re.compile("[A-Za-zÀ-ÿ]")
	_tag_re.compile("\\[[^\\]]*\\]")
	for pt in table:
		var en := str(table[pt])
		_exact[str(pt)] = en
		if _slot_re.search(str(pt)) != null:
			_add_mold(str(pt), en)
		else:
			_norm[_normalize(str(pt))] = [str(pt), en]
	_molds.sort_custom(_more_specific)

## Mais letra fixa primeiro; empate = menos buracos ("%s a torre" antes de "EVOLUIR %s%s").
func _more_specific(a: Dictionary, b: Dictionary) -> bool:
	if int(a.weight) != int(b.weight):
		return int(a.weight) > int(b.weight)
	return (a.parts as PackedStringArray).size() < (b.parts as PackedStringArray).size()

## Vazio = não achou (o TranslationServer devolve o texto original).
func _get_message(src_message: StringName, _context: StringName) -> StringName:
	var src := String(src_message)
	var hit: Variant = _cache.get(src)
	if hit == null:
		hit = _translate(src, 0)
		if _cache.size() >= CACHE_MAX:
			_cache.clear()
		_cache[src] = hit
	return StringName(str(hit))

func _translate(src: String, depth: int) -> String:
	if src.is_empty():
		return ""
	var exact: Variant = _exact.get(src)
	if exact != null:
		return str(exact)
	if _letters_re.search(src) == null:
		return ""
	var trimmed := src.strip_edges()
	if trimmed != src:
		var inner := _translate(trimmed, depth)
		if inner.is_empty():
			return ""
		var lead := src.find(trimmed)
		return src.substr(0, lead) + inner + src.substr(lead + trimmed.length())
	var n := _normalize(src)
	var pair: Variant = _norm.get(n)
	if pair != null:
		return _case_like(src, str(pair[0]), str(pair[1]))
	var molded := _mold(src, n, depth)
	if not molded.is_empty():
		return molded
	if depth >= MAX_DEPTH:
		return ""
	if src.contains("\n"):
		return _pieces(src.split("\n"), "\n", depth)
	if src.contains("[") and _tag_re.search(src) != null:
		return _bbcode(src, depth)
	for sep in SEPARATORS:
		if src.contains(sep):
			return _pieces(src.split(sep), sep, depth)
	return ""

func _pieces(parts: PackedStringArray, sep: String, depth: int) -> String:
	var changed := false
	for i in parts.size():
		var done := _translate(parts[i], depth + 1)
		if not done.is_empty():
			parts[i] = done
			changed = true
	return sep.join(parts) if changed else ""

## Traduz só o texto ENTRE as tags ([color=...], [center]...).
func _bbcode(src: String, depth: int) -> String:
	var out := ""
	var cursor := 0
	var changed := false
	for tag in _tag_re.search_all(src):
		var piece := src.substr(cursor, tag.get_start() - cursor)
		var done := _translate(piece, depth + 1)
		if not done.is_empty():
			piece = done
			changed = true
		out += piece + tag.get_string()
		cursor = tag.get_end()
	var tail := src.substr(cursor)
	var tail_done := _translate(tail, depth + 1)
	if not tail_done.is_empty():
		tail = tail_done
		changed = true
	return out + tail if changed else ""

func _mold(src: String, n: String, depth: int) -> String:
	for mold in _molds:
		if not n.contains(str(mold.hint)):
			continue
		var m: RegExMatch = (mold.re as RegEx).search(n)
		if m == null:
			continue
		var parts: PackedStringArray = mold.parts
		var out := parts[0]
		for i in range(1, parts.size()):
			# Maiúscula/acento não mudam o tamanho: o índice do normalizado vale no original.
			var raw := src.substr(m.get_start(i), m.get_end(i) - m.get_start(i))
			out += _piece(raw, depth) + parts[i]
		return _case_like(src, str(mold.pt), out)
	return ""

## O que entra no buraco do molde (nome de torre, de rota, outra frase).
func _piece(raw: String, depth: int) -> String:
	if depth >= MAX_DEPTH:
		return raw
	var done := _translate(raw, depth + 1)
	return raw if done.is_empty() else done

func _add_mold(pt: String, en: String) -> void:
	var slots := _slot_re.search_all(pt)
	var pattern := "^"
	var cursor := 0
	var weight := 0
	var hint := ""
	var literal := ""
	for slot in slots:
		var lit := _normalize(pt.substr(cursor, slot.get_start() - cursor))
		literal += lit
		pattern += _escape(lit) + _capture(slot.get_string())
		weight += lit.strip_edges().length()
		if lit.strip_edges().length() > hint.length():
			hint = lit.strip_edges()
		cursor = slot.get_end()
	var tail := _normalize(pt.substr(cursor))
	pattern += _escape(tail) + "$"
	weight += tail.strip_edges().length()
	if tail.strip_edges().length() > hint.length():
		hint = tail.strip_edges()
	# Molde sem letra nenhuma ("%s: %s.") casaria com qualquer coisa.
	if not _has_letter(literal + tail):
		return
	var en_slots := _slot_re.search_all(en)
	if en_slots.size() != slots.size():
		push_warning("[Lang] molde com buracos diferentes: %s" % pt)
		return
	var parts := PackedStringArray()
	cursor = 0
	for slot in en_slots:
		parts.append(en.substr(cursor, slot.get_start() - cursor))
		cursor = slot.get_end()
	parts.append(en.substr(cursor))
	var re := RegEx.new()
	if re.compile(pattern) != OK:
		push_warning("[Lang] molde não compilou: %s" % pt)
		return
	_molds.append({"re": re, "hint": hint, "weight": weight, "pt": pt, "parts": parts})

func _capture(slot: String) -> String:
	if slot.ends_with("d") or slot.ends_with("i"):
		return "(-?\\d+)"
	if slot.ends_with("f"):
		return "(-?[0-9.,]+)"
	return "(.+?)"

## Mesma caixa do texto que chegou: "FORJA NIVEL 3" (vindo do to_upper) sai
## "FORGE LEVEL 3"; "Evoluir" (capitalize) sai "Upgrade".
func _case_like(src: String, pt: String, en: String) -> String:
	if src == pt:
		return en
	var src_up := src == src.to_upper()
	var pt_up := pt == pt.to_upper()
	if src_up and not pt_up:
		return en.to_upper()
	if pt_up and not src_up:
		if src == src.to_lower():
			return en.to_lower()
		if _is_title(src):
			return _title(en)
		return en.substr(0, 1).to_upper() + en.substr(1).to_lower()
	return en

## "Forja Nível 2" / o capitalize() do Godot: toda palavra começa maiúscula.
static func _is_title(text: String) -> bool:
	for word in text.split(" ", false):
		var head := word.substr(0, 1)
		if head.to_upper() != head.to_lower() and head != head.to_upper():
			return false
	return true

static func _title(text: String) -> String:
	var words := text.to_lower().split(" ")
	for i in words.size():
		words[i] = words[i].substr(0, 1).to_upper() + words[i].substr(1)
	return " ".join(words)

static func _has_letter(text: String) -> bool:
	for ch in text:
		if ch.to_upper() != ch.to_lower():
			return true
	return false

static func _normalize(text: String) -> String:
	var up := text.to_upper()
	for key in FOLD:
		if up.contains(key):
			up = up.replace(key, FOLD[key])
	return up

static func _escape(text: String) -> String:
	var out := ""
	for ch in text:
		if REGEX_SPECIAL.contains(ch):
			out += "\\"
		out += ch
	return out
