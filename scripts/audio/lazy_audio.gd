extends RefCounted
## lazy_audio.gd — carregador preguiçoso de música (2026-09-10, música sob
## demanda). Espelho de scripts/data/lazy_art.gd: MusicTrack guarda CAMINHO
## (String) em vez de AudioStream, e quem quer tocar chama stream() na hora
## — um AudioStreamMP3 guarda o arquivo INTEIRO na RAM, e as 34 faixas do
## MusicManager custavam 75 MB carregadas o jogo todo.
## Sem `class_name` de propósito, mesma convenção do LazyArt.
## ver docs/notas/audio__lazy_audio.md#cabecalho

static var _streams: Dictionary = {}   # caminho -> AudioStream
static var _fixas: Dictionary = {}     # caminho -> true (não solta no aparo)


## AudioStream do caminho, carregado uma vez e guardado até sair do `_streams`
## (ver `aparar`). Caminho vazio/quebrado devolve null.
static func stream(caminho: String) -> AudioStream:
	if caminho.is_empty():
		return null
	var cached: AudioStream = _streams.get(caminho)
	if cached != null:
		return cached
	var loaded := load(caminho) as AudioStream
	if loaded == null:
		push_warning("[LazyAudio] faixa não carregou: %s" % caminho)
		return null
	_streams[caminho] = loaded
	return loaded


## Carrega `caminhos` e marca como FIXA — SUBSTITUI o conjunto fixo anterior,
## não acumula: trocar de partida pro menu esquece os hinos/ultimates da
## partida que passou, senão eles nunca soltariam e o teto do menu não bateria.
## ver docs/notas/audio__lazy_audio.md#fixar
static func fixar(caminhos: Array) -> void:
	_fixas.clear()
	for item in caminhos:
		var caminho := str(item)
		if caminho.is_empty():
			continue
		stream(caminho)
		_fixas[caminho] = true


## Solta tudo que não é fixa nem está em `manter` (a faixa tocando + a que
## está saindo no crossfade — as duas tocam ao mesmo tempo por 0,8s).
## ver docs/notas/audio__lazy_audio.md#aparar
static func aparar(manter: Array) -> void:
	var manter_set := {}
	for item in manter:
		manter_set[str(item)] = true
	for caminho in _streams.keys().duplicate():
		if _fixas.has(caminho) or manter_set.has(caminho):
			continue
		_streams.erase(caminho)


## Solta TUDO, inclusive as fixas — não usado hoje (o menu sempre fixa "Menu"
## em vez de esvaziar), mas existe pro mesmo motivo de LazyArt.release: rede
## de segurança pra quem precisar zerar o cache por completo.
static func soltar_tudo() -> void:
	_streams.clear()
	_fixas.clear()
