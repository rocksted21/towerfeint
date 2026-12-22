extends RefCounted
## lang_options_page.gd — a página IDIOMA das Opções: uma linha por língua,
## o tique marca a atual (vale como escolha única). Troca na hora — os
## rótulos abertos mudam sozinhos (ver Lang._apply).

static func build(column: VBoxContainer) -> Control:
	var rows := {}
	for code in Lang.CHOICES:
		var row := OptionToggle.build(str(Lang.NAMES[code]), Lang.code() == code, Callable())
		rows[code] = row
		column.add_child(row)
	for code in rows:
		var chosen: String = code
		(rows[code] as OptionToggle).changed.connect(func(_on: bool) -> void:
			Lang.set_language(chosen)
			for other in rows:
				(rows[other] as OptionToggle).set_on(Lang.code() == other))
	return column
