extends Node
## error_overlay.gd — autoload ErrorOverlay. Mostra NA TELA os erros de script
## (Logger do Godot 4.5+), porque no celular não há console nem cabo. Fica
## dormente até o primeiro erro; aí abre um painel preto no topo com os
## primeiros erros. Ligado por ENABLED — desligar antes de mandar pra loja.
## ver docs/notas/ui__debug__error_overlay.md#cabecalho

const ENABLED := false
const MAX_LINES := 8

var _lines: PackedStringArray = []
var _label: Label
var _logger: ScreenLogger

class ScreenLogger extends Logger:
	var sink: Node
	func _log_error(_function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, _error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		var text := "%s:%d  %s" % [file.get_file(), line, code if rationale.is_empty() else rationale]
		sink.call_deferred("push_line", text)
	func _log_message(message: String, error: bool) -> void:
		if error:
			sink.call_deferred("push_line", message.strip_edges())

func _ready() -> void:
	if not ENABLED:
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	_logger = ScreenLogger.new()
	_logger.sink = self
	OS.add_logger(_logger)

func push_line(text: String) -> void:
	if text.is_empty() or _lines.size() >= MAX_LINES:
		return
	_lines.append(text)
	if _label == null:
		var layer := CanvasLayer.new()
		layer.layer = 120
		add_child(layer)
		var panel := PanelContainer.new()
		panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
		panel.modulate = Color(1, 1, 1, 0.92)
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0, 0, 0, 0.85)
		style.content_margin_left = 12
		style.content_margin_right = 12
		style.content_margin_top = 8
		style.content_margin_bottom = 8
		panel.add_theme_stylebox_override("panel", style)
		layer.add_child(panel)
		_label = Label.new()
		_label.add_theme_font_size_override("font_size", 16)
		_label.add_theme_color_override("font_color", Color(1, 0.4, 0.4))
		_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		panel.add_child(_label)
	_label.text = "\n".join(_lines)
