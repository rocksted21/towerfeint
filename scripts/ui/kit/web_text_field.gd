extends RefCounted
## web_text_field.gd — campo de texto no NAVEGADOR (2026-09-24).
## No build web o LineEdit do Godot não abre o teclado do celular (iPhone e
## Android, mesmo com o teclado virtual experimental ligado no preset): o
## foco no input escondido chega fora do toque do usuário e o navegador recusa.
## No web, tocar no campo abre a caixa de texto NATIVA do navegador
## (window.prompt), que sempre traz o teclado. APK/EXE não mudam.
## Uso: WebTextField.wire(campo, "E-MAIL") logo depois de criar o LineEdit.
## ver docs/notas/ui__kit__web_text_field.md#cabecalho

static func active() -> bool:
	return OS.has_feature("web")

static func wire(field: LineEdit, label: String) -> void:
	if not active() or field == null:
		return
	# Sem foco o Godot nunca tenta o teclado dele (nem o grab_focus automático
	# das telas de login), e o toque fica todo com a caixa nativa.
	field.focus_mode = Control.FOCUS_NONE
	field.gui_input.connect(func(event: InputEvent) -> void:
		var mb := event as InputEventMouseButton
		if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
			return
		if not field.editable:
			return
		field.accept_event()
		var js := "window.prompt(%s, %s)" % [JSON.stringify(label), JSON.stringify("" if field.secret else field.text)]
		var answer: Variant = JavaScriptBridge.eval(js, true)
		if answer == null:
			return  # CANCELAR na caixa: mantém o que estava
		var text := str(answer).strip_edges()
		if field.max_length > 0:
			text = text.left(field.max_length)
		field.text = text
		field.text_changed.emit(text))
