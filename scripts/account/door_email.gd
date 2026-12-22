extends RefCounted
## door_email.gd — porta CONTA POR E-MAIL (White Label do LootLocker). Igual às
## outras portas, só devolve "deu ou não deu" e, quando não deu, o porquê em
## português. Quem guarda a sessão é o Account.
## (sem class_name de propósito: quem usa faz preload — regra do projeto.)
## ver docs/notas/account__doors.md#email

const SENHA_MINIMA := 8

var ultimo_erro := ""
## Token do LOGIN da última entrada bem-sucedida. É o "lembrar de mim" do
## LootLocker: guardado no aparelho, ele reabre a sessão no próximo boot sem
## pedir a senha de novo. A SENHA nunca é guardada.
## ver docs/notas/account__doors.md#lembrar

var token_lembrado := ""

var _client: LootLockerClient

func _init(client: LootLockerClient) -> void:
	_client = client

func disponivel() -> bool:
	return _client != null and _client.white_label_enabled()

## Confere o que dá pra conferir ANTES de gastar uma viagem de rede — a espera
## de 8s pra ouvir "senha curta demais" é a pior forma de descobrir isso.
func recusa_local(email: String, senha: String) -> String:
	if not email.contains("@") or not email.contains("."):
		return "E-MAIL INVÁLIDO"
	if senha.length() < SENHA_MINIMA:
		return "SENHA: MÍNIMO %d LETRAS" % SENHA_MINIMA
	return ""

## Entra numa conta que já existe. Duas chamadas: o login confere a senha e
## devolve um token, e a sessão de jogo nasce desse token.
func entrar(email: String, senha: String) -> bool:
	ultimo_erro = ""
	var limpo := email.strip_edges().to_lower()
	var recusa := recusa_local(limpo, senha)
	if not recusa.is_empty():
		ultimo_erro = recusa
		return false
	var login: Dictionary = await _client.white_label_login(limpo, senha)
	if not login["ok"]:
		ultimo_erro = _motivo(login, "E-MAIL OU SENHA ERRADOS")
		return false
	var token := str(login["data"].get("session_token", ""))
	if token.is_empty():
		ultimo_erro = "O SERVIDOR NÃO DEVOLVEU O TOKEN"
		return false
	var sessao: Dictionary = await _client.session_white_label(limpo, token)
	if not sessao["ok"]:
		ultimo_erro = _motivo(sessao, "NÃO ABRIU A SESSÃO")
		return false
	token_lembrado = token
	return true

## Reabre a sessão com o token guardado. Falhando (token velho, senha trocada
## em outro aparelho), o jogador digita a senha de novo — não é erro de rede.
func retomar(email: String, token: String) -> bool:
	ultimo_erro = ""
	if email.is_empty() or token.is_empty():
		ultimo_erro = "SEM CONTA GUARDADA"
		return false
	var sessao: Dictionary = await _client.session_white_label(email, token)
	if not sessao["ok"]:
		ultimo_erro = _motivo(sessao, "ENTRE DE NOVO")
		return false
	token_lembrado = token
	return true

## Cria a conta e JÁ ENTRA — quem acabou de digitar e-mail e senha não deve ter
## que digitar de novo. Se a verificação de e-mail estiver ligada no console do
## LootLocker, o e-mail de confirmação sai agora.
func criar(email: String, senha: String) -> bool:
	ultimo_erro = ""
	var limpo := email.strip_edges().to_lower()
	var recusa := recusa_local(limpo, senha)
	if not recusa.is_empty():
		ultimo_erro = recusa
		return false
	var novo: Dictionary = await _client.sign_up_white_label(limpo, senha)
	if not novo["ok"]:
		ultimo_erro = _motivo(novo, "ESSE E-MAIL JÁ TEM CONTA" if int(novo["code"]) == 409 else "NÃO CRIOU A CONTA")
		return false
	# E-mail que JÁ tem conta: o LootLocker devolve 204 vazio (não 409) e NÃO
	# troca a senha. Senha certa = só entra; errada = avisa que a conta existe.
	# ver docs/notas/account__doors.md#email-repetido
	var ja_existia := not (novo["data"] as Dictionary).has("id")
	var entrou: bool = await entrar(limpo, senha)
	if not entrou and ja_existia and ultimo_erro == "E-MAIL OU SENHA ERRADOS":
		ultimo_erro = "ESSE E-MAIL JÁ TEM CONTA"
	return entrou

## Manda o e-mail de recuperação. Não confirma se a conta existe (de propósito,
## é o padrão do LootLocker) — a resposta é sempre a mesma.
func esqueci(email: String) -> bool:
	ultimo_erro = ""
	var limpo := email.strip_edges().to_lower()
	if not limpo.contains("@"):
		ultimo_erro = "E-MAIL INVÁLIDO"
		return false
	var reply: Dictionary = await _client.request_password_reset(limpo)
	if not reply["ok"]:
		ultimo_erro = _motivo(reply, "NÃO DEU PRA ENVIAR")
		return false
	return true

## Recado curto e em português. O texto cru do LootLocker vem em inglês e não
## cabe na tela; ele só entra quando o código HTTP não diz nada útil.
func _motivo(reply: Dictionary, padrao: String) -> String:
	var code := int(reply["code"])
	if code == 0:
		return "SEM INTERNET"
	if code >= 500:
		return "SERVIDOR FORA DO AR"
	return padrao
