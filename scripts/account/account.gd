extends Node
## account.gd — autoload Account. QUEM É O JOGADOR. A conta é o jogador do
## LootLocker; ENTRAR COM GOOGLE, CONVIDADO (e Apple, amanhã) são só PORTAS
## que abrem a mesma conta. Nada no jogo deve usar o nome digitado como
## identidade: o nome é etiqueta, a conta é Account.key().
## ver docs/notas/account__account.md#cabecalho

## Entrou, saiu, trocou de porta ou de nome.
signal changed

const TUNING: RankingTuning = preload("res://tuning/ranking_tuning.tres")
const SAVE_PATH := "user://account.cfg"

const GUEST := "guest"
const GOOGLE := "google"
const EMAIL := "email"
const DISPLAY_NAME_MIN_LENGTH := 3

const DoorEmail = preload("res://scripts/account/door_email.gd")

## Porta em uso: "" (nenhuma ainda), GUEST, GOOGLE ou EMAIL.
var provider := ""
## Id do jogador no LootLocker. 0 = sem sessão.
var player_id := 0
## Id PÚBLICO do jogador — é este que vira Account.key() e o que pode viajar
## pra outro aparelho sem medo.
var public_uid := ""
var display_name := ""

var _client: LootLockerClient
var _google: AccountDoorGoogle
var _email: DoorEmail
## E-mail da conta aberta por senha. Guardado pra tela mostrar de quem é a
## conta; a SENHA nunca é guardada em lugar nenhum.
var account_email := ""
## Token guardado da conta por e-mail (ver DoorEmail.token_lembrado).
var _email_token := ""
## Id do aparelho. Vale como conta enquanto ninguém entrou de verdade.
var _local_uid := ""
## Já ofereci a entrada pelo Google neste aparelho? Oferece UMA vez; depois é
## só pelo botão, pra não virar pedágio toda vez que abre o jogo.
var _perguntou_google := false
## Já ofereci a conta por e-mail neste aparelho? O primeiro convite também é
## de uma vez só; o botão CONTA e a ranqueada podem reabrir a tela à força.
var _perguntou_email := false
## Falha do NOSSO servidor (LootLocker), separada da falha do Google. Sem esta
## separação, "não deu" pode ser qualquer uma das duas pernas do login.
var _erro_conta := ""
var _busy := false

func _ready() -> void:
	_client = LootLockerClient.new(TUNING)
	add_child(_client)
	_email = DoorEmail.new(_client)
	_google = AccountDoorGoogle.new()
	add_child(_google)
	_load()
	if display_name.is_empty():
		display_name = PlayerProfile.player_name
	PlayerProfile.name_changed.connect(_on_name_changed)
	auto_sign_in()

## A CHAVE DA CONTA. Antes de existir conta de verdade é o id do aparelho, com
## prefixo pra nunca ser confundido com um id do LootLocker.
func key() -> String:
	return public_uid if not public_uid.is_empty() else "local:" + _local_uid

func signed_in() -> bool:
	return _client != null and _client.logged_in()

## Tem backend configurado? (game_key vazio = online desligado, tudo local.)
func online_enabled() -> bool:
	return _client != null and _client.enabled()

## O resto do jogo fala com o LootLocker por aqui — uma sessão só, deste node.
func client() -> LootLockerClient:
	return _client

## Dá pra trocar convidado por conta de verdade neste aparelho?
## O motivo da última recusa, venha de onde vier. Primeiro o do Google (se ele
## recusou, parou ali); depois o do servidor. Nunca vazio depois de uma falha.
func last_error() -> String:
	var do_google := _google.ultimo_erro if _google != null else ""
	if not do_google.is_empty():
		return do_google
	if not _erro_conta.is_empty():
		return _erro_conta
	return "sem resposta"

func account_error() -> String:
	return _erro_conta

func last_google_error() -> String:
	return last_error()

## DIAGNÓSTICO: o caminho inteiro da última tentativa de Google, uma porta por
## linha. Vazio quando não houve tentativa. ver door_google.trilha
func last_google_trail() -> String:
	if _google == null or _google.trilha.is_empty():
		return ""
	return "\n".join(_google.trilha)

## ─────────────────────────── conta por e-mail ───────────────────────────

## A porta existe neste jogo? (domain key vazia = nem mostra o botão.)
func email_enabled() -> bool:
	return _email != null and _email.disponivel()

## O que dá pra recusar sem gastar rede (e-mail sem @, senha curta).
func email_local_refusal(email: String, senha: String) -> String:
	return _email.recusa_local(email.strip_edges().to_lower(), senha) if _email != null else ""

## Entra numa conta que já existe.
func sign_in_email(email: String, senha: String) -> bool:
	return await _entrar_por_email(email, senha, false)

## Cria a conta e já entra.
func sign_up_email(email: String, senha: String, player_name: String = "") -> bool:
	return await _entrar_por_email(email, senha, true, player_name)

## "Esqueci a senha": dispara o e-mail de recuperação.
func reset_email_password(email: String) -> bool:
	if _email == null:
		return false
	var ok: bool = await _email.esqueci(email)
	if not ok:
		_erro_conta = _email.ultimo_erro
	return ok

func _entrar_por_email(email: String, senha: String, criando: bool, player_name: String = "") -> bool:
	_erro_conta = ""
	if not email_enabled():
		_erro_conta = "CONTA POR E-MAIL DESLIGADA"
		return false
	if _busy:
		return false
	_busy = true
	# Um `await` por chamada: dentro de um ternário o parser não enxerga que os
	# dois ramos são corrotinas e recusa ("is a coroutine, so it must be called
	# with await") — erro que só aparece na BUILD, não no editor.
	var ok := false
	if criando:
		ok = await _email.criar(email, senha)
	else:
		ok = await _email.entrar(email, senha)
	_busy = false
	if not ok:
		_erro_conta = _email.ultimo_erro
		changed.emit()
		return false
	_email_token = _email.token_lembrado
	# A sessão já está aberta no client (session_white_label adotou o token);
	# aqui só adota o resultado, sem repetir login nenhum.
	provider = EMAIL
	account_email = email.strip_edges().to_lower()
	player_id = _client.player_id
	public_uid = _client.public_uid
	_perguntou_email = true
	display_name = ""
	if criando and not player_name.strip_edges().is_empty():
		await set_display_name(player_name)
	else:
		await _pull_name()
	_save()
	changed.emit()
	return true

## CONTA DE VERDADE (e-mail ou Google), não convidado. A RANQUEADA exige isto:
## ponto de ranking que morre junto com o aparelho não vale nada, e o usuário
## foi explícito em 2026-09-22 — convidado não pontua.
## ver docs/notas/account__doors.md#ranqueada
func is_registered() -> bool:
	return provider == EMAIL or provider == GOOGLE

func can_upgrade() -> bool:
	return not is_registered() and (email_enabled() or AccountDoorGoogle.available())

func should_offer_email() -> bool:
	return email_enabled() and not is_registered() and not _perguntou_email

func mark_email_asked() -> void:
	_perguntou_email = true
	_save()

## Vale abrir o convite do primeiro boot?
func should_offer_google() -> bool:
	return not email_enabled() and can_upgrade() and not _perguntou_google

## "Agora não" também é resposta: não pergunta de novo sozinho.
func mark_google_asked() -> void:
	_perguntou_google = true
	_save()

## Boot: volta pra porta que já estava salva, sem perguntar nada.
func auto_sign_in() -> void:
	if not online_enabled():
		changed.emit()
		return
	# Google falhando (recusou, sem rede, plugin fora) não pode deixar o
	# jogador sem sessão: convidado é o piso.
	if provider == GOOGLE and AccountDoorGoogle.available():
		if await sign_in_google():
			return
	# Conta por e-mail volta pelo token guardado — sem pedir senha de novo.
	if provider == EMAIL and email_enabled() and not _email_token.is_empty():
		if await _retomar_email():
			return
	await sign_in_guest()

func _retomar_email() -> bool:
	_busy = true
	var ok: bool = await _email.retomar(account_email, _email_token)
	_busy = false
	if not ok:
		# Token velho não é falha de rede: cai pra convidado e a tela de conta
		# pede a senha quando o jogador quiser a ranqueada.
		_erro_conta = _email.ultimo_erro
		return false
	provider = EMAIL
	_email_token = _email.token_lembrado
	player_id = _client.player_id
	public_uid = _client.public_uid
	await _pull_name()
	_save()
	changed.emit()
	return true

## Garante sessão viva antes de uma chamada (o token do LootLocker expira).
func ensure_session() -> bool:
	if signed_in():
		return true
	await auto_sign_in()
	return signed_in()

func sign_in_guest() -> bool:
	return await _open(GUEST, "")

## Uma folha do Android com a conta do aparelho: um toque, sem senha. O
## id_token é assinado pelo Google e conferido pelo LootLocker — é isto que
## faz a conta valer pra ranqueada.
func sign_in_google() -> bool:
	_erro_conta = ""
	if not AccountDoorGoogle.available():
		_erro_conta = "plugin do Google fora do pacote"
		return false
	var token: String = await _google.fetch_id_token(TUNING.google_web_client_id)
	if token.is_empty():
		return false
	return await _open(GOOGLE, token)

func sign_out() -> void:
	_client.logout()
	provider = ""
	player_id = 0
	public_uid = ""
	_email_token = ""
	if _email != null:
		_email.token_lembrado = ""
	_save()
	changed.emit()

## Manda o nome de exibição pro servidor (não muda a conta).
func push_name() -> void:
	var clean := display_name.strip_edges()
	if clean.is_empty() or not signed_in():
		return
	await _client.set_player_name(clean)

## O nome pertence à conta remota; não reutiliza o nome local de outro perfil.
func _pull_name() -> void:
	var reply: Dictionary = await _client.get_player_name()
	if not reply["ok"]:
		return
	var data = reply.get("data", {})
	if not data is Dictionary:
		return
	var remote_name := str(data.get("name", data.get("player_name", ""))).strip_edges()
	display_name = remote_name
	if not remote_name.is_empty():
		PlayerProfile.save_name(remote_name)

## Salva o nome público do jogo. LootLocker aplica a regra de nomes únicos
## quando Unique Player Names estiver ligado nas configurações do ambiente.
func set_display_name(value: String) -> bool:
	var clean := value.strip_edges().substr(0, PlayerProfile.NAME_MAX_LENGTH)
	if clean.length() < DISPLAY_NAME_MIN_LENGTH:
		_erro_conta = "O NOME PRECISA TER 3 A 20 CARACTERES"
		return false
	if not signed_in():
		_erro_conta = "ENTRE NA CONTA ANTES DE SALVAR O NOME"
		return false
	var reply: Dictionary = await _client.set_player_name(clean)
	if not reply["ok"]:
		if int(reply["code"]) == 0:
			_erro_conta = "SEM INTERNET. O NOME NÃO FOI SALVO"
		elif int(reply["code"]) >= 500:
			_erro_conta = "SERVIDOR FORA DO AR. TENTE DE NOVO"
		else:
			var motivo := _motivo_do_servidor(reply).to_lower()
			if motivo.contains("already") or motivo.contains("taken") or motivo.contains("unique"):
				_erro_conta = "ESSE NOME JÁ ESTÁ EM USO. ESCOLHA OUTRO"
			else:
				_erro_conta = "NÃO FOI POSSÍVEL VALIDAR O NOME. TENTE DE NOVO"
		return false
	display_name = clean
	_erro_conta = ""
	_save()
	PlayerProfile.save_name(clean)
	changed.emit()
	return true

func _open(porta: String, token: String) -> bool:
	if _busy or not online_enabled():
		return false
	_busy = true
	var reply: Dictionary = {}
	if porta == GOOGLE:
		reply = await _client.login_google(token)
	else:
		reply = await _client.login(_local_uid)
	_busy = false
	if not reply["ok"]:
		# O código HTTP é o que separa "chave errada" (401/403) de "nao
		# configurado" (400) de "fora do ar" (0/5xx).
		_erro_conta = "servidor %d %s" % [int(reply["code"]), _motivo_do_servidor(reply)]
		changed.emit()
		return false
	provider = porta
	player_id = _client.player_id
	public_uid = _client.public_uid
	# Primeiro respeita o nome que já pertence à conta no servidor. Só conta
	# nova recebe o nome de origem como sugestão.
	var vindo_do_servidor := str(reply["data"].get("player_name", "")).strip_edges()
	if not vindo_do_servidor.is_empty():
		display_name = vindo_do_servidor
		PlayerProfile.save_name(display_name)
	else:
		var sugestao := _google.nome_do_google.strip_edges() if porta == GOOGLE else ""
		if not sugestao.is_empty():
			await set_display_name(sugestao)
	_save()
	changed.emit()
	return true

## O LootLocker manda o motivo em "message" ou "error"; corta pra caber na tela.
func _motivo_do_servidor(reply: Dictionary) -> String:
	var data = reply.get("data", {})
	if not data is Dictionary:
		return ""
	var texto := str(data.get("message", data.get("error", ""))).strip_edges()
	return texto.substr(0, 120)

func _on_name_changed(player_name: String) -> void:
	if player_name == display_name:
		return
	if is_registered():
		# Nomes de contas reais só mudam depois da validação autoritativa do backend.
		PlayerProfile.save_name(display_name)
		return
	display_name = player_name
	_save()
	changed.emit()

func _load() -> void:
	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	_local_uid = AccountDoorGuest.device_uid(config)
	provider = str(config.get_value("conta", "porta", ""))
	_perguntou_google = bool(config.get_value("conta", "perguntou_google", false))
	_perguntou_email = bool(config.get_value("conta", "perguntou_email", false))
	public_uid = str(config.get_value("conta", "uid_publico", ""))
	display_name = str(config.get_value("conta", "nome", ""))
	account_email = str(config.get_value("conta", "email", ""))
	_email_token = str(config.get_value("conta", "email_token", ""))
	# _load chama _save para completar os padrões. Reidrata primeiro a porta,
	# senão o valor inicial vazio da porta apagaria o token persistido.
	if _email != null:
		_email.token_lembrado = _email_token
	_save()

func _save() -> void:
	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	config.set_value("conta", "uid_convidado", _local_uid)
	config.set_value("conta", "porta", provider)
	config.set_value("conta", "perguntou_google", _perguntou_google)
	config.set_value("conta", "perguntou_email", _perguntou_email)
	config.set_value("conta", "uid_publico", public_uid)
	config.set_value("conta", "nome", display_name)
	config.set_value("conta", "email", account_email)
	var token := _email.token_lembrado if _email != null else _email_token
	config.set_value("conta", "email_token", token)
	config.save(SAVE_PATH)
