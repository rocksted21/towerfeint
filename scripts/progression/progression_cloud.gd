extends Node
class_name ProgressionCloud
## progression_cloud.gd — o progresso (tutorial vencido, Lumali, XP, skins…)
## segue a CONTA de verdade (e-mail/Google) no Player Storage do LootLocker.
## Entrou: desce, junta com o do aparelho, sobe. Salvou: sobe. Convidado fica
## só no aparelho.
## ver docs/notas/progression__progression_cloud.md#cabecalho

const STORAGE_KEY := "progressao"
## Espera entre um save e a subida — vários saves seguidos viram uma subida só.
const PUSH_DELAY := 3.0

var store: ProgressionStore
## Conta cuja nuvem já foi juntada NESTA sessão. Antes disso nada sobe: subir
## primeiro apagaria na nuvem o que veio de outro aparelho.
var _synced_uid := ""
var _pulling := false
var _pushing := false
var _push_again := false
## Save que o PRÓPRIO _push fez depois de juntar: não agenda outra subida.
var _quiet := false
var _timer: Timer

func _init(progression_store: ProgressionStore) -> void:
	store = progression_store

func _ready() -> void:
	_timer = Timer.new()
	_timer.one_shot = true
	_timer.wait_time = PUSH_DELAY
	_timer.timeout.connect(_push)
	add_child(_timer)
	store.saved.connect(_on_saved)
	# Account é autoload DEPOIS de Progression: só existe no próximo quadro.
	_hook_account.call_deferred()

func _hook_account() -> void:
	var account := get_node_or_null("/root/Account")
	if account == null:
		return
	account.changed.connect(_on_account_changed)
	_on_account_changed()

func _account_ready() -> bool:
	return Account.is_registered() and Account.signed_in() and not Account.public_uid.is_empty()

func _on_account_changed() -> void:
	if not _account_ready():
		_synced_uid = ""
		return
	if Account.public_uid != _synced_uid:
		pull()

func _on_saved() -> void:
	if _quiet or not _account_ready():
		return
	if Account.public_uid != _synced_uid:
		pull()
		return
	_timer.start()

## Desce da nuvem e junta. Falhou (sem rede)? Tenta de novo no próximo save.
func pull() -> void:
	if _pulling:
		return
	_pulling = true
	var uid := Account.public_uid
	await Account.ensure_session()
	var reply: Dictionary = await Account.client().get_storage()
	_pulling = false
	if not reply["ok"] or uid != Account.public_uid:
		return
	var remote := _remote_from(reply)
	_synced_uid = uid
	# Save de convidado (ou de outra conta) entrando nesta: a nuvem manda no
	# saldo e nas escolhas. ver docs/notas/progression__progression_cloud.md#dono-do-save
	var foreign := store.owner_uid != uid
	var changed := ProgressionCloudMerge.merge_into(store, remote, foreign and not remote.is_empty())
	store.owner_uid = uid
	if changed or foreign:
		store.save_to_disk() # emite `saved` -> sobe a junção
		get_parent()._announce_new_unlocks()
	else:
		_timer.start() # nuvem vazia ou mais velha que as escolhas daqui

func _push() -> void:
	if not _account_ready() or Account.public_uid != _synced_uid:
		return
	if _pushing:
		_push_again = true
		return
	_pushing = true
	await Account.ensure_session()
	# DESCE ANTES DE SUBIR (2026-09-25): outro aparelho na mesma conta (o editor
	# no Mac, o site) pode ter comprado depois da nossa descida. Subir cego apagava
	# isso da nuvem. ver docs/notas/progression__progression_cloud.md#desce-antes-de-subir
	var current: Dictionary = await Account.client().get_storage()
	if current["ok"] and ProgressionCloudMerge.merge_into(store, _remote_from(current)):
		_quiet = true
		store.save_to_disk()
		_quiet = false
		get_parent()._announce_new_unlocks()
	var reply: Dictionary = await Account.client().set_storage(STORAGE_KEY, ProgressionCloudMerge.pack(store))
	_pushing = false
	if not reply["ok"]:
		push_warning("Progression: nuvem recusou o save (%d)" % int(reply["code"]))
	if _push_again:
		_push_again = false
		_timer.start()

## O progresso guardado na resposta do Player Storage, ou {} se não tem.
func _remote_from(reply: Dictionary) -> Dictionary:
	var payload = reply["data"].get("payload", [])
	if payload is Array:
		for row in payload:
			if row is Dictionary and str(row.get("key", "")) == STORAGE_KEY:
				return ProgressionCloudMerge.unpack(str(row.get("value", "")))
	return {}

## DESLOGAR (2026-09-25): desce, junta, sobe e só com a nuvem CONFIRMANDO sai
## da conta e limpa este aparelho. Tudo volta ao entrar de novo, em qualquer
## aparelho. false = sem confirmação da nuvem: nada é apagado, nem sai da conta.
## ver docs/notas/progression__progression_cloud.md#deslogar
func logout_and_forget() -> bool:
	if not Account.is_registered():
		return false
	_timer.stop()
	while _pushing:
		await get_tree().process_frame
	_pushing = true
	var ok := false
	if await Account.ensure_session():
		var current: Dictionary = await Account.client().get_storage()
		if current["ok"]:
			if ProgressionCloudMerge.merge_into(store, _remote_from(current)):
				_quiet = true
				store.save_to_disk()
				_quiet = false
			var reply: Dictionary = await Account.client().set_storage(STORAGE_KEY, ProgressionCloudMerge.pack(store))
			ok = bool(reply["ok"])
	_pushing = false
	if not ok:
		return false
	Account.sign_out()  # antes do reset: sem conta, o save limpo não sobe
	store.reset()
	store.save_to_disk(false)
	return true
