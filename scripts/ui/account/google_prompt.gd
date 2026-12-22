extends Control
class_name GooglePrompt
## google_prompt.gd — o convite do PRIMEIRO BOOT: entrar com o Google ou seguir
## como convidado. Aparece uma vez só, e só onde a porta existe (Android com o
## plugin) — no Mac e na web nunca nasce.
## ver docs/notas/ui__google_prompt.md#cabecalho

var _estado: Label
var _motivo: Label
var _entrar: Button
var _depois: Button

## Abre o convite se for o caso. `forcado` ignora o "já perguntei" — é o
## caminho do botão CONTA, pra quem disse AGORA NÃO e mudou de ideia.
## Devolve null quando não há o que perguntar.
static func maybe_open(root: Control, forcado: bool = false) -> Control:
	if forcado:
		if not Account.can_upgrade():
			return null
	elif not Account.should_offer_google():
		return null
	var painel := GooglePrompt.new()
	root.add_child(painel)
	return painel

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var fundo := ColorRect.new()
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fundo.color = Color(0.02, 0.015, 0.05, 0.92)
	add_child(fundo)

	var margem := MarginContainer.new()
	margem.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for lado in ["left", "right", "top", "bottom"]:
		margem.add_theme_constant_override("margin_" + lado, 22)
	add_child(margem)

	# CentroContainer + largura própria: centraliza nos DOIS eixos e não deixa
	# o cartão colar nas bordas em tela larga.
	var centro := CenterContainer.new()
	margem.add_child(centro)

	var coluna := VBoxContainer.new()
	coluna.alignment = BoxContainer.ALIGNMENT_CENTER
	coluna.custom_minimum_size = Vector2(420, 0)
	coluna.add_theme_constant_override("separation", 16)
	centro.add_child(coluna)

	coluna.add_child(_centro(UIKit.pixel_label("SUA CONTA", 34, UIKit.TINT_GOLD)))
	# O texto mais curto que responde "por que eu faria isso?".
	coluna.add_child(_centro(UIKit.pixel_label("PRA NÃO PERDER", 20, UIKit.TINT_IDLE)))
	coluna.add_child(_centro(UIKit.pixel_label("SEU RANKING", 20, UIKit.TINT_IDLE)))

	_estado = _centro(UIKit.pixel_label("", 18, UIKit.TINT_SELECTED))
	coluna.add_child(_estado)
	# O recado do Google, miúdo. Fonte proporcional porque a pixel não tem
	# acento nem símbolo pra mensagem de erro em inglês.
	_motivo = _centro(UIKit.label("", 13, Color(0.66, 0.62, 0.78), HORIZONTAL_ALIGNMENT_CENTER))
	_motivo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(_motivo)

	var espaco := Control.new()
	espaco.custom_minimum_size = Vector2(0, 16)
	coluna.add_child(espaco)

	_entrar = SolidButton.pill("ENTRAR COM GOOGLE", UIKit.TINT_GOLD, Vector2(0, 68), 22, _on_entrar)
	_entrar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coluna.add_child(_entrar)

	_depois = UIKit.pixel_pill_button("AGORA NÃO", UIKit.TINT_LOCKED, Vector2(0, 56), 20, _on_depois)
	_depois.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coluna.add_child(_depois)

func _on_entrar() -> void:
	_entrar.disabled = true
	_depois.disabled = true
	_estado.text = "ENTRANDO..."
	var entrou: bool = await Account.sign_in_google()
	if not is_inside_tree():
		return
	if entrou:
		Account.mark_google_asked()
		queue_free()
		return
	# Recusou na folha do Google, sem rede, ou o plugin falhou: o convidado
	# continua valendo, então dá pra seguir jogando.
	_estado.text = "NÃO DEU"
	var trilha := Account.last_google_trail()
	_motivo.text = Account.last_error() if trilha.is_empty() else trilha
	_entrar.disabled = false
	_depois.disabled = false

func _on_depois() -> void:
	Account.mark_google_asked()
	queue_free()

static func _centro(label: Label) -> Label:
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label
