extends Node
class_name AccountDoorGoogle
## door_google.gd — porta ENTRAR COM GOOGLE (Android, Credential Manager). Só
## faz uma coisa: devolver o id_token que o Google assinou. Quem abre sessão
## no LootLocker com ele é o Account.
## ver docs/notas/account__doors.md#google

signal finished(id_token: String, error: String)

const TUNING: RankingTuning = preload("res://tuning/ranking_tuning.tres")
const PLUGIN := "GodotGoogleSignIn"
const TIMEOUT := 25.0

## API conferida no README do plugin em 2026-09-20. Os nomes alternativos ficam
## como rede de segurança caso ele mude de versão — `descrever()` imprime os
## reais. ver docs/notas/account__doors.md#google
const METODOS_INICIAR := ["initialize", "init", "setup"]
## A ORDEM IMPORTA. signIn() só reaproveita conta JÁ autorizada antes — na
## primeira vez do aparelho não existe nenhuma e ele falha secamente. Então
## tenta-se ele primeiro (sem toque, pra quem já entrou um dia) e, falhando,
## o que abre a lista de contas. ver docs/notas/account__doors.md#google
const METODOS_ENTRAR := ["signIn", "sign_in", "login"]
const METODOS_ESCOLHER := ["signInWithAccountChooser"]
## A TERCEIRA porta. Usa outra API do Google (GetSignInWithGoogleOption), que
## não filtra por conta já autorizada — é a que salva quando as outras duas
## respondem "no credentials available".
const METODOS_BOTAO := ["signInWithGoogleButton"]
const SINAIS_OK := ["sign_in_success", "signed_in", "on_sign_in_success", "id_token_received"]
const SINAIS_ERRO := ["sign_in_failed", "sign_in_error", "on_sign_in_failed", "error"]

## Nome e e-mail que vieram junto do token — é o que evita pedir cadastro.
var nome_do_google := ""
var email_do_google := ""
## Última recusa, com as palavras do próprio Google. A tela mostra isto: sem
## ele, "não deu" não diz nada e só o cabo do celular resolveria.
var ultimo_erro := ""
## DIAGNÓSTICO (2026-09-22): uma linha por porta tentada, com o tempo que ela
## levou. Existe porque o sintoma "escolhi a conta e deu cancelado" não diz
## QUAL das três portas cancelou — e sem cabo no celular não há outro jeito de
## saber. ver docs/notas/account__doors.md#trilha
var trilha: PackedStringArray = []

var _iniciado := false

static func available() -> bool:
	return OS.get_name() == "Android" and Engine.has_singleton(PLUGIN)

static func plugin() -> Object:
	return Engine.get_singleton(PLUGIN) if Engine.has_singleton(PLUGIN) else null

## Pede o id_token. Devolve "" quando não deu — e nesse caso `ultimo_erro`
## SEMPRE explica o porquê. ver docs/notas/account__doors.md#chamar-direto
func fetch_id_token(web_client_id: String) -> String:
	ultimo_erro = ""
	trilha.clear()
	var api := plugin()
	if api == null:
		ultimo_erro = "plugin do Google nao carregou no aparelho"
		return ""
	var client_id := web_client_id.strip_edges()
	if client_id.is_empty():
		ultimo_erro = "client id vazio no tuning"
		return ""
	# NÃO se pergunta has_method aqui: singleton de plugin Android costuma
	# responder que NÃO tem o método mesmo tendo, e o login morria calado.
	if not _iniciado:
		api.call(_escolher_metodo(api, METODOS_INICIAR, "initialize"), client_id)
		_iniciado = true
	# PORTA ÚNICA (diagnóstico, ver RankingTuning.google_solo_button).
	if TUNING.google_solo_button:
		var so_botao := await _tentar(api, _escolher_metodo(api, METODOS_BOTAO, "signInWithGoogleButton"))
		if so_botao.is_empty() and ultimo_erro.is_empty():
			ultimo_erro = inventario(api)
		return so_botao
	var token := await _tentar(api, _escolher_metodo(api, METODOS_ENTRAR, "signIn"))
	if token.is_empty():
		# A primeira tentativa SEMPRE falha na estreia do aparelho — o Google
		# responde "Cannot find a matching credential", que quer dizer "ninguém
		# autorizou este app ainda". Então a lista de contas roda mesmo tendo
		# havido erro; o erro dela é que vale. Condicionar a segunda tentativa
		# a "não houve erro" era o mesmo que nunca tentar (medido 2026-09-20).
		ultimo_erro = ""
		token = await _tentar(api, _escolher_metodo(api, METODOS_ESCOLHER, "signInWithAccountChooser"))
	if token.is_empty():
		ultimo_erro = ""
		token = await _tentar(api, _escolher_metodo(api, METODOS_BOTAO, "signInWithGoogleButton"))
	if token.is_empty() and ultimo_erro.is_empty():
		# Silêncio total: nem sinal, nem erro. Em vez de "não deu" pelado, conta
		# o que existe dentro do plugin — é o que permite consertar sem cabo.
		ultimo_erro = inventario(api)
	return token

## O nome a chamar. Se o singleton não declarar método nenhum conhecido, chama
## o padrão assim mesmo: em plugin Android o has_method nem sempre enxerga.
func _escolher_metodo(api: Object, nomes: Array, padrao: String) -> String:
	var achado := _primeiro_metodo(api, nomes)
	return achado if not achado.is_empty() else padrao

## O que o plugin REALMENTE expõe, em uma linha.
func inventario(api: Object) -> String:
	if api == null:
		return "plugin ausente"
	var metodos: Array = []
	for m in api.get_method_list():
		var nome := str(m.get("name", ""))
		if not nome.begins_with("_"):
			metodos.append(nome)
	var sinais: Array = []
	for sg in api.get_signal_list():
		sinais.append(str(sg.get("name", "")))
	return "sem resposta. metodos: %s | sinais: %s" % [
		", ".join(metodos.slice(0, 12)), ", ".join(sinais.slice(0, 12))]

func _tentar(api: Object, metodo: String) -> String:
	if metodo.is_empty():
		return ""
	# Sem sinal ligado não adianta chamar: a resposta viria e ninguém ouviria.
	if _recebedor(api, _primeiro_sinal(api, SINAIS_OK), [_ok0, _ok1, _ok2, _ok3]).is_null():
		ultimo_erro = "sinal de sucesso nao encontrado. " + inventario(api)
		return ""
	_ligar(api, SINAIS_OK, [_ok0, _ok1, _ok2, _ok3])
	_ligar(api, SINAIS_ERRO, [_erro0, _erro1, _erro2, _erro3])
	var comeco := Time.get_ticks_msec()
	api.call(metodo)
	var resposta: Array = await _esperar()
	_anotar(metodo, resposta, Time.get_ticks_msec() - comeco)
	_desligar(api, SINAIS_OK, [_ok0, _ok1, _ok2, _ok3])
	_desligar(api, SINAIS_ERRO, [_erro0, _erro1, _erro2, _erro3])
	if not str(resposta[1]).is_empty():
		ultimo_erro = str(resposta[1])
		push_warning("[conta] Google recusou (%s): %s" % [metodo, ultimo_erro])
	return str(resposta[0])

## Uma linha da trilha: porta, tempo e o que voltou. Resposta demorada quer
## dizer que a JANELA APARECEU e o jogador mexeu nela — é o que separa "o
## Google recusou sozinho" de "o jogador estava escolhendo a conta".
func _anotar(metodo: String, resposta: Array, ms: int) -> void:
	var fim := "ok" if not str(resposta[0]).is_empty() else str(resposta[1])
	trilha.append("%s %.1fs: %s" % [metodo, ms / 1000.0, fim])

## Cospe os métodos e sinais REAIS do plugin. Rodar uma vez na primeira build
## Android e acertar as listas acima com o que sair aqui.
func descrever() -> void:
	var api := plugin()
	if api == null:
		print("[conta] plugin ", PLUGIN, " ausente (", OS.get_name(), ")")
		return
	var metodos: Array = []
	for m in api.get_method_list():
		metodos.append(str(m.get("name", "")))
	var sinais: Array = []
	for s in api.get_signal_list():
		sinais.append(str(s.get("name", "")))
	print("[conta] métodos: ", metodos)
	print("[conta] sinais: ", sinais)

## Espera a resposta do plugin com prazo. O prazo é DESLIGADO ao sair: se ele
## sobrevivesse, um pedido seguinte receberia "tempo esgotado" do anterior.
func _esperar() -> Array:
	var prazo := get_tree().create_timer(TIMEOUT, true, false, true)
	var estourar := func(): finished.emit("", "tempo esgotado")
	prazo.timeout.connect(estourar, CONNECT_ONE_SHOT)
	var resposta: Array = await finished
	if prazo.timeout.is_connected(estourar):
		prazo.timeout.disconnect(estourar)
	return resposta

## O sinal do plugin pode ter 0, 1 ou 2 argumentos e o Godot recusa ligar um
## Callable de tamanho errado — daí um recebedor por tamanho.
func _ok0() -> void: finished.emit("", "plugin não devolveu token")
func _ok1(a) -> void: finished.emit(str(a), "")
func _ok2(a, b) -> void:
	email_do_google = str(b)
	finished.emit(str(a), "")
## sign_in_success(id_token, email, display_name) — o formato do plugin hoje.
func _ok3(a, b, c) -> void:
	email_do_google = str(b)
	nome_do_google = str(c)
	finished.emit(str(a), "")
func _erro0() -> void: finished.emit("", "falhou")
func _erro1(a) -> void: finished.emit("", str(a) if not str(a).is_empty() else "falhou")
func _erro2(a, _b) -> void: finished.emit("", str(a) if not str(a).is_empty() else "falhou")
func _erro3(a, _b, _c) -> void: finished.emit("", str(a) if not str(a).is_empty() else "falhou")

func _primeiro_sinal(api: Object, nomes: Array) -> String:
	for nome in nomes:
		if api.has_signal(nome):
			return nome
	return ""

func _primeiro_metodo(api: Object, nomes: Array) -> String:
	for nome in nomes:
		if api.has_method(nome):
			return nome
	return ""

func _ligar(api: Object, nomes: Array, recebedores: Array) -> void:
	for nome in nomes:
		var alvo := _recebedor(api, nome, recebedores)
		if not alvo.is_null() and not api.is_connected(nome, alvo):
			api.connect(nome, alvo)

func _desligar(api: Object, nomes: Array, recebedores: Array) -> void:
	for nome in nomes:
		var alvo := _recebedor(api, nome, recebedores)
		if not alvo.is_null() and api.is_connected(nome, alvo):
			api.disconnect(nome, alvo)

## Escolhe o recebedor do tamanho do sinal (0, 1 ou 2 argumentos).
func _recebedor(api: Object, nome: String, recebedores: Array) -> Callable:
	for s in api.get_signal_list():
		if str(s.get("name", "")) != nome:
			continue
		var n: int = (s.get("args", []) as Array).size()
		return recebedores[n] if n < recebedores.size() else Callable()
	return Callable()
