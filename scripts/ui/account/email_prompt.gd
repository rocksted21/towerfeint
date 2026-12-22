extends Control
class_name EmailPrompt
## email_prompt.gd — a tela de CONTA POR E-MAIL. Dois campos, um botão grande
## e um "criar conta". Não depende de plugin nem de loja: é a porta que funciona
## em Android, iPhone, PC e web (ver docs/notas/account__doors.md#email).
## Mesma língua visual do GooglePrompt — se mexer num, olhe o outro.
## ver docs/notas/ui__email_prompt.md#cabecalho

const WebTextField = preload("res://scripts/ui/kit/web_text_field.gd")
const LARGURA := 460
const CAMPO_ALTURA := 60

var _titulo: Label
var _estado: Label
var _email: LineEdit
var _senha: LineEdit
var _nome: LineEdit
var _acao: Button
var _trocar: Button
var _esqueci: Button
var _fechar: Button
## false = ENTRAR numa conta que existe; true = CRIAR uma nova.
var _criando := false

## Abre a tela. No primeiro convite, respeita o "Agora não" salvo; `forcado`
## é usado pelo botão CONTA e pela ranqueada. Devolve null quando a porta não
## existe neste jogo (domain key vazia no tuning).
static func maybe_open(root: Control, forcado: bool = false) -> Control:
	if not Account.is_registered() and not Account.email_enabled():
		return null
	if not forcado and not Account.is_registered() and not Account.should_offer_email():
		return null
	var painel := EmailPrompt.new()
	root.add_child(painel)
	return painel

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	if Account.is_registered():
		_build_registered_view()
		return
	var fundo := ColorRect.new()
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fundo.color = Color(0.02, 0.015, 0.05, 0.94)
	add_child(fundo)

	var margem := MarginContainer.new()
	margem.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for lado in ["left", "right", "top", "bottom"]:
		margem.add_theme_constant_override("margin_" + lado, 22)
	add_child(margem)

	var centro := CenterContainer.new()
	margem.add_child(centro)

	var coluna := VBoxContainer.new()
	coluna.alignment = BoxContainer.ALIGNMENT_CENTER
	coluna.custom_minimum_size = Vector2(LARGURA, 0)
	coluna.add_theme_constant_override("separation", 14)
	centro.add_child(coluna)

	_titulo = _centro(UIKit.pixel_label("ENTRAR", 34, UIKit.TINT_GOLD))
	coluna.add_child(_titulo)

	_email = _campo("E-MAIL", 64)
	_email.keep_editing_on_text_submit = false
	# Teclado de E-MAIL e de SENHA no celular: o padrão deixa o corretor do
	# Android mexer no texto (sugestão com espaço, maiúscula) e a senha digitada
	# no celular deixa de bater com a do PC. ver docs/notas/account__doors.md#teclado
	_email.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_EMAIL_ADDRESS
	coluna.add_child(_email)

	_senha = _campo("SENHA", 64)
	_senha.secret = true
	_senha.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_PASSWORD
	coluna.add_child(_senha)

	_nome = _campo("NOME NAS RANQUEADAS", PlayerProfile.NAME_MAX_LENGTH)
	_nome.placeholder_text = "NOME PÚBLICO (3 A 20)"
	_nome.visible = false
	coluna.add_child(_nome)

	# O recado fica ENTRE os campos e o botão: é onde o olho está quando o
	# toque em ENTRAR não deu certo.
	_estado = _centro(UIKit.pixel_label("", 17, UIKit.TINT_SELECTED))
	_estado.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(_estado)

	_acao = SolidButton.pill("ENTRAR", UIKit.TINT_GOLD, Vector2(0, 68), 22, _on_acao)
	_acao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coluna.add_child(_acao)

	_trocar = UIKit.pixel_pill_button("CRIAR CONTA", UIKit.TINT_SELECTED, Vector2(0, 56), 18, _on_trocar)
	_trocar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coluna.add_child(_trocar)

	_esqueci = UIKit.pixel_pill_button("ESQUECI A SENHA", UIKit.TINT_IDLE, Vector2(0, 52), 17, _on_esqueci)
	_esqueci.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coluna.add_child(_esqueci)

	_fechar = UIKit.pixel_pill_button("AGORA NÃO", UIKit.TINT_LOCKED, Vector2(0, 52), 17, _on_fechar)
	_fechar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coluna.add_child(_fechar)

	# O teclado do celular tem "próximo"/"ok": Enter no e-mail pula pra senha,
	# Enter na senha vale como toque no botão.
	_email.text_submitted.connect(func(_t: String): _senha.grab_focus())
	_senha.text_submitted.connect(func(_t: String): _on_acao())
	if not Account.account_email.is_empty():
		_email.text = Account.account_email
		_senha.grab_focus()
	else:
		_email.grab_focus()

func _campo(placeholder: String, max_length: int) -> LineEdit:
	var campo := LineEdit.new()
	campo.custom_minimum_size = Vector2(0, CAMPO_ALTURA)
	campo.placeholder_text = placeholder
	campo.max_length = max_length
	campo.alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Fonte PROPORCIONAL nos campos, não a pixel: e-mail tem @ e ponto, e a
	# senha do jogador pode ter qualquer símbolo — a pixel vira tofu neles
	# (ver feedback_no_unicode_symbols_in_pixel_font na memória).
	campo.add_theme_font_size_override("font_size", 22)
	var caixa := StyleBoxFlat.new()
	caixa.bg_color = Color(0.09, 0.07, 0.16, 0.95)
	caixa.set_border_width_all(2)
	caixa.border_color = UIKit.TINT_IDLE
	caixa.set_corner_radius_all(UIKit.BLOCK_CORNER)
	caixa.content_margin_left = 12
	caixa.content_margin_right = 12
	campo.add_theme_stylebox_override("normal", caixa)
	var focada := caixa.duplicate() as StyleBoxFlat
	focada.border_color = UIKit.TINT_GOLD
	campo.add_theme_stylebox_override("focus", focada)
	WebTextField.wire(campo, placeholder)
	return campo

func _on_trocar() -> void:
	_criando = not _criando
	_titulo.text = "CRIAR CONTA" if _criando else "ENTRAR"
	_acao.text = "CRIAR E ENTRAR" if _criando else "ENTRAR"
	_trocar.text = "JÁ TENHO CONTA" if _criando else "CRIAR CONTA"
	# "Esqueci a senha" não faz sentido enquanto se cria uma conta nova.
	_esqueci.visible = not _criando
	_nome.visible = _criando
	_estado.text = "MÍNIMO 8 LETRAS NA SENHA" if _criando else ""

func _on_acao() -> void:
	var recusa := Account.email_local_refusal(_email.text, _senha.text)
	if not recusa.is_empty():
		_estado.text = recusa
		AudioManager.play_ui("Erro")
		return
	if _criando and _nome.text.strip_edges().length() < Account.DISPLAY_NAME_MIN_LENGTH:
		_estado.text = "ESCOLHA UM NOME COM PELO MENOS 3 CARACTERES"
		_nome.grab_focus()
		AudioManager.play_ui("Erro")
		return
	_ocupado(true)
	_estado.text = "CRIANDO..." if _criando else "ENTRANDO..."
	# Um `await` por ramo, nunca dentro de ternário (ver account._entrar_por_email).
	var entrou := false
	if _criando:
		entrou = await Account.sign_up_email(_email.text, _senha.text, _nome.text)
	else:
		entrou = await Account.sign_in_email(_email.text, _senha.text)
	if not is_inside_tree():
		return
	if entrou:
		Account.mark_email_asked()
		AudioManager.play_ui("Sucesso")
		if _criando:
			_build_registered_view(_nome.text)
			return
		queue_free()
		return
	var erro := Account.last_error()
	# Conta já existia: volta pro ENTRAR, que é onde mora o ESQUECI A SENHA.
	if _criando and erro == "ESSE E-MAIL JÁ TEM CONTA":
		_on_trocar()
	_estado.text = erro
	AudioManager.play_ui("Erro")
	_ocupado(false)

func _on_esqueci() -> void:
	if _email.text.strip_edges().is_empty():
		_estado.text = "DIGITE O E-MAIL PRIMEIRO"
		return
	_ocupado(true)
	_estado.text = "ENVIANDO..."
	var mandou: bool = await Account.reset_email_password(_email.text)
	if not is_inside_tree():
		return
	# Sempre a mesma resposta, deu certo ou não: o servidor não conta se aquele
	# e-mail tem conta, e a tela não deve contar também.
	_estado.text = "OLHE O E-MAIL E O SPAM" if mandou else Account.last_error()
	_ocupado(false)

func _ocupado(travado: bool) -> void:
	_acao.disabled = travado
	_trocar.disabled = travado
	_esqueci.disabled = travado
	_fechar.disabled = travado
	_email.editable = not travado
	_senha.editable = not travado

func _on_fechar() -> void:
	Account.mark_email_asked()
	queue_free()

func _build_registered_view(initial_name: String = "") -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fundo := ColorRect.new()
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fundo.color = Color(0.02, 0.015, 0.05, 0.94)
	add_child(fundo)
	var margem := MarginContainer.new()
	margem.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for lado in ["left", "right", "top", "bottom"]:
		margem.add_theme_constant_override("margin_" + lado, 22)
	add_child(margem)
	var centro := CenterContainer.new()
	margem.add_child(centro)
	var coluna := VBoxContainer.new()
	coluna.alignment = BoxContainer.ALIGNMENT_CENTER
	coluna.custom_minimum_size = Vector2(LARGURA, 0)
	coluna.add_theme_constant_override("separation", 14)
	centro.add_child(coluna)
	coluna.add_child(_centro(UIKit.pixel_label("CONTA CONECTADA", 30, UIKit.TINT_GOLD)))
	var email_label := _centro(UIKit.label(Account.account_email, 19, Color(0.78, 0.75, 0.88), HORIZONTAL_ALIGNMENT_CENTER))
	email_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(email_label)
	coluna.add_child(_centro(UIKit.pixel_label("NOME NAS RANQUEADAS", 20, UIKit.TINT_SELECTED)))
	_nome = _campo("NOME PÚBLICO (3 A 20)", PlayerProfile.NAME_MAX_LENGTH)
	_nome.text = initial_name if not initial_name.strip_edges().is_empty() else Account.display_name
	coluna.add_child(_nome)
	var texto_estado := "ESCOLHA SEU NOME PÚBLICO" if Account.display_name.is_empty() else "ESTE NOME APARECE NO RANKING"
	if not Account.account_error().is_empty():
		texto_estado = Account.account_error()
	_estado = _centro(UIKit.pixel_label(texto_estado, 15, UIKit.TINT_IDLE))
	_estado.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(_estado)
	var salvar := SolidButton.pill("SALVAR NOME", UIKit.TINT_GOLD, Vector2(0, 64), 21, _on_save_name)
	salvar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coluna.add_child(salvar)
	# DESLOGAR (2026-09-25): sai da conta e reabre a porta de ENTRAR aqui mesmo.
	var deslogar := UIKit.pixel_pill_button("DESLOGAR", UIKit.TINT_IDLE, Vector2(0, 54), 18, _on_deslogar)
	deslogar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coluna.add_child(deslogar)
	var fechar := UIKit.pixel_pill_button("FECHAR", UIKit.TINT_LOCKED, Vector2(0, 54), 18, _on_fechar)
	fechar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coluna.add_child(fechar)
	_nome.text_submitted.connect(func(_text: String): _on_save_name())
	_nome.call_deferred("grab_focus")

## Só sai depois que a nuvem confirmou o progresso (skins, cristais, tudo).
func _on_deslogar() -> void:
	_estado.text = "SALVANDO NA NUVEM..."
	var saiu: bool = await Progression.logout_and_forget()
	if not is_inside_tree():
		return
	if not saiu:
		_estado.text = "SEM INTERNET. TENTE DE NOVO"
		AudioManager.play_ui("Erro")
		return
	var tela := get_parent() as Control
	AudioManager.play_ui("Clique")
	queue_free()
	if tela != null:
		EmailPrompt.maybe_open(tela, true)

func _on_save_name() -> void:
	_nome.editable = false
	_estado.text = "VERIFICANDO NOME..."
	var salvo: bool = await Account.set_display_name(_nome.text)
	if not is_inside_tree():
		return
	_nome.editable = true
	if salvo:
		_estado.text = "NOME SALVO E DISPONÍVEL"
		AudioManager.play_ui("Sucesso")
	else:
		_estado.text = Account.last_error()
		AudioManager.play_ui("Erro")
		_nome.grab_focus()

static func _centro(label: Label) -> Label:
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label
