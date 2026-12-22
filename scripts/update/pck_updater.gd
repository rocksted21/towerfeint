extends RefCounted
## pck_updater.gd — ATUALIZAÇÃO DIRETA DO JOGO (2026-09-26). Chamado pela
## abertura (boot_loading.gd) ANTES do título. Android + PC (Windows/Mac
## exportados; o editor nunca) — os três usam o MESMO .pck do build_patch.sh.
##
## O casco (AAB/EXE/DMG) é instalado uma vez. A cada ajuste sobe-se só um .pck
## (build_patch.sh -> Release do GitHub). Na abertura:
##   1. PatchLoader (1º autoload) monta o pacote guardado por cima do casco;
##   2. aqui: pergunta se há pacote mais novo, baixa (partes gzip de 20 MB),
##      confere tamanho + sha256 e REABRE o app — o passo 1 faz o resto.
## Sem internet, servidor fora ou qualquer falha: segue o jogo que está aí.
## LIMITE: o project.godot usado é o do casco. Autoload novo, class_name novo,
## plugin ou ajuste de projeto novo = casco novo (AAB/EXE/DMG).
## O "id" do pacote é `application/config/patch_id` (carimbado no clone pelo
## build_patch.sh e pelo build_aab.sh); no projeto vivo não existe = 0.
## ver docs/notas/update__pck_updater.md#cabecalho

const BASE_URL := "https://baitgames.games/atualizacao/"
const DIR := "user://update"
const STATE_PATH := "user://update/state.json"
const PACK_PATH := "user://update/patch.pck"
const TMP_PATH := "user://update/patch.tmp"
const PART_PATH := "user://update/parte.tmp"
## Reaberturas seguidas sem o id subir = o motor ignorou o pacote: larga ele.
const MAX_TRIES := 2
const META_TIMEOUT := 6.0
const STALL_SECONDS := 25.0
const RELAUNCH_WAIT := 3.0
const COPY_CHUNK := 4 * 1024 * 1024

## Jogador apertou CANCELAR no meio do download: segue o jogo que está aí.
static var _cancelled := false


static func running_id() -> int:
	return int(ProjectSettings.get_setting("application/config/patch_id", 0))


## PRIMEIRO AUTOLOAD (patch_loader.gd, no _init): monta o pacote guardado por
## cima do casco ANTES de os outros autoloads carregarem, então eles e tudo o
## que vem depois já saem do pacote novo. Sem reabrir com `--main-pack`: o
## Godot oficial recusa esse argumento (medido 2026-09-26 no Mac).
## ver docs/notas/update__pck_updater.md#patch-loader
static func apply_cached() -> void:
	if not _can_update() or not FileAccess.file_exists(PACK_PATH):
		return
	var st := _load_state()
	var cached := int(st.get("patch_id", 0))
	if cached <= running_id() or cached == int(st.get("broken_id", 0)):
		return
	if int(st.get("tries", 0)) >= MAX_TRIES:
		# Montou e a abertura morreu MAX_TRIES vezes seguidas: larga o pacote.
		st["broken_id"] = cached
		st.erase("patch_id")
		st["tries"] = 0
		_save_state(st)
		_erase_pack()
		return
	st["tries"] = int(st.get("tries", 0)) + 1
	_save_state(st)
	if not ProjectSettings.load_resource_pack(ProjectSettings.globalize_path(PACK_PATH), true):
		return
	# O project.binary em uso é o do casco: carimba id/versão do pacote à mão.
	ProjectSettings.set_setting("application/config/patch_id", cached)
	if str(st.get("version", "")) != "":
		ProjectSettings.set_setting("application/config/version", str(st["version"]))


## Devolve true quando o app está sendo reaberto (quem chamou não segue).
static func run(host: Node, panel: LoadingPanel) -> bool:
	if not _can_update():
		return false
	var running := running_id()
	var st := _load_state()
	var cached := int(st.get("patch_id", 0))
	if not FileAccess.file_exists(PACK_PATH):
		cached = 0

	# Chegou até aqui = a abertura passou (com ou sem pacote aplicado pelo
	# PatchLoader): zera as tentativas. Pacote mais velho que o casco sai.
	var dirty := int(st.get("tries", 0)) != 0
	st["tries"] = 0
	if cached != 0 and cached < running:
		_erase_pack()
		st.erase("patch_id")
		cached = 0
		dirty = true
	if dirty:
		_save_state(st)

	var meta := await _fetch_meta(host)
	var newest := int(meta.get("patch_id", 0))
	if newest <= maxi(running, cached) or newest == int(st.get("broken_id", 0)):
		return false

	panel.set_title("ATUALIZANDO")
	_cancelled = false
	panel.set_cancel(func() -> void: _cancelled = true)
	var got_it := await _download(host, panel, meta)
	panel.set_cancel(Callable())
	if not got_it:
		panel.set_title("CARREGANDO")
		panel.set_job(0.0, "")
		return false
	st["patch_id"] = newest
	st["version"] = str(meta.get("version", ""))
	st["tries"] = 0
	st.erase("broken_id")
	_save_state(st)
	if await _relaunch(host, panel):
		return true
	panel.set_title("CARREGANDO")
	return false


static func _fetch_meta(host: Node) -> Dictionary:
	var url := "%sversion.json?t=%d" % [BASE_URL, int(Time.get_unix_time_from_system())]
	var res := await _request(host, url, "", META_TIMEOUT, Callable())
	if not res["ok"]:
		return {}
	var parsed = JSON.parse_string((res["body"] as PackedByteArray).get_string_from_utf8())
	return parsed if parsed is Dictionary else {}


static func _download(host: Node, panel: LoadingPanel, meta: Dictionary) -> bool:
	var parts: Array = meta.get("parts", [])
	var size := int(meta.get("size", 0))
	# `download` = bytes das partes na rede (gzip); `size` = do .pck já montado.
	var wire := maxi(int(meta.get("download", size)), 1)
	var gz := bool(meta.get("gz", false))
	if parts.is_empty() or size <= 0:
		return false
	DirAccess.make_dir_recursive_absolute(DIR)
	var out := FileAccess.open(TMP_PATH, FileAccess.WRITE)
	if out == null:
		return false
	var done := 0
	var fetched := 0
	for part in parts:
		var base := fetched
		var progress := func(got: int) -> void:
			var ratio := clampf(float(base + got) / float(wire), 0.0, 1.0)
			# MB baixados / total: o jogador vê quanto do plano de dados vai.
			# Ninguém mais dá tick no painel durante o download: sem isto a barra
			# fica parada e só o texto anda.
			panel.tick(host.get_process_delta_time())
			panel.set_job(ratio * 0.97, "%d / %d MB" % [roundi((base + got) / 1e6), roundi(wire / 1e6)])
		var res := await _request(host, BASE_URL + str(part), PART_PATH, 0.0, progress)
		if not res["ok"]:
			out.close()
			_erase_tmp()
			return false
		var src := FileAccess.open(PART_PATH, FileAccess.READ)
		if src == null:
			out.close()
			_erase_tmp()
			return false
		fetched += src.get_length()
		if gz:
			# Parte gzip (20 MB crus): cabe na RAM, descompacta de uma vez.
			var raw := src.get_buffer(src.get_length()).decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP)
			out.store_buffer(raw)
			done += raw.size()
		else:
			while src.get_position() < src.get_length():
				out.store_buffer(src.get_buffer(COPY_CHUNK))
			done += src.get_length()
		src.close()
		DirAccess.remove_absolute(PART_PATH)
	out.close()

	panel.set_job(0.98, "")
	await host.get_tree().process_frame
	var ok := done == size \
		and FileAccess.get_sha256(TMP_PATH).to_lower() == str(meta.get("sha256", "")).to_lower()
	if not ok:
		push_warning("[update] pacote baixado não confere (tamanho/sha256)")
		_erase_tmp()
		return false
	_erase_pack()
	if DirAccess.rename_absolute(TMP_PATH, PACK_PATH) != OK:
		_erase_tmp()
		return false
	panel.set_job(1.0, "")
	return true


## GET simples. `file` vazio = corpo em memória; senão grava no arquivo.
## Devolve {ok, body}. Estagnou por STALL_SECONDS = cancela.
static func _request(host: Node, url: String, file: String, timeout: float, progress: Callable) -> Dictionary:
	var http := HTTPRequest.new()
	http.use_threads = true
	http.timeout = timeout
	if not file.is_empty():
		http.accept_gzip = false
		http.download_file = file
	host.add_child(http)
	var state := {"done": false, "ok": false, "body": PackedByteArray()}
	http.request_completed.connect(func(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
		state["ok"] = result == HTTPRequest.RESULT_SUCCESS and code == 200
		state["body"] = body
		state["done"] = true)
	if http.request(url) != OK:
		http.queue_free()
		return {"ok": false, "body": PackedByteArray()}
	var last_bytes := 0
	var last_move := Time.get_ticks_msec()
	while not state["done"]:
		await host.get_tree().process_frame
		var got := http.get_downloaded_bytes()
		if got != last_bytes:
			last_bytes = got
			last_move = Time.get_ticks_msec()
		elif file != "" and (Time.get_ticks_msec() - last_move) / 1000.0 > STALL_SECONDS:
			http.cancel_request()
			break
		if _cancelled:
			http.cancel_request()
			state["ok"] = false
			break
		if progress.is_valid():
			progress.call(got)
	http.queue_free()
	return {"ok": state["ok"], "body": state["body"]}


## Reabre o app do zero (o PatchLoader monta o pacote novo na abertura):
## pede a nova activity e mata este processo (a Android sobe outro pro pedido
## que já está na fila dela).
## Devolve false só se não conseguiu (ou o processo continuou vivo).
static func _relaunch(host: Node, panel: LoadingPanel) -> bool:
	panel.set_title("REABRINDO")
	await host.get_tree().process_frame
	if not OS.has_feature("android"):
		return await _relaunch_desktop(host)
	var runtime = Engine.get_singleton("AndroidRuntime")
	var activity = runtime.getActivity()
	if activity == null:
		return false
	var intent = activity.getPackageManager().getLaunchIntentForPackage(activity.getPackageName())
	if intent == null:
		return false
	intent.addFlags(0x10008000) # NEW_TASK | CLEAR_TASK
	activity.startActivity(intent)
	await host.get_tree().create_timer(0.4).timeout
	OS.kill(OS.get_process_id())
	await host.get_tree().create_timer(RELAUNCH_WAIT).timeout
	return false


## Android precisa do AndroidRuntime (JNI); PC só precisa ser build exportada.
static func _can_update() -> bool:
	# APK de GRAVAÇÃO (build_apk.sh GRAVACAO=1): o pacote publicado não tem o
	# roteiro do vídeo e o apagaria por cima. Esse APK nunca se atualiza.
	if OS.has_feature("gravacao"):
		return false
	if OS.has_feature("android"):
		return Engine.has_singleton("AndroidRuntime")
	return OS.has_feature("template") and (OS.has_feature("windows") or OS.has_feature("macos"))


## PC: abre outra instância do mesmo executável e fecha esta.
## ver docs/notas/update__pck_updater.md#pc
static func _relaunch_desktop(host: Node) -> bool:
	if OS.create_instance(PackedStringArray()) <= 0:
		return false
	host.get_tree().quit()
	await host.get_tree().create_timer(RELAUNCH_WAIT).timeout
	return true


static func _load_state() -> Dictionary:
	if not FileAccess.file_exists(STATE_PATH):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(STATE_PATH))
	return parsed if parsed is Dictionary else {}


static func _save_state(st: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	var f := FileAccess.open(STATE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(st))


static func _erase_pack() -> void:
	if FileAccess.file_exists(PACK_PATH):
		DirAccess.remove_absolute(PACK_PATH)


static func _erase_tmp() -> void:
	for path in [TMP_PATH, PART_PATH]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
