extends RefCounted
## lazy_art.gd — carregador preguiçoso de arte (2026-09-10, caça ao reload do
## build web no celular). Troca `preload()` em `const` por `load()` na hora
## que a peça entra em cena: `const` prende o recurso do boot até fechar a
## aba, e a partida usa 2 heróis de 6.
## Sem `class_name` de propósito: quem usa dá preload, que é a convenção do
## projeto e não depende do cache de classe global do editor.
## ver docs/notas/data__lazy_art.md#cabecalho

static var _scenes: Dictionary = {}
static var _textures: Dictionary = {}


## Diagnóstico da fronteira entre telas. O painel de GPU informa QUANTA memória
## existe, mas esta lista responde QUEM o cache preguiçoso ainda está segurando.
## Só imprime quando a sonda está ligada para não poluir builds normais.
static func debug_cache_report(label: String) -> void:
	if not MemProbe.is_enabled():
		return
	var scene_paths: Array = _scenes.keys()
	var texture_paths: Array = _textures.keys()
	print("[LazyArt] cache ", label, ": cenas=", scene_paths.size(), " texturas=", texture_paths.size())


## PackedScene do caminho, carregada uma vez e guardada até `release()`.
## Caminho vazio/quebrado devolve null (quem chama já trata null).
static func scene(path: String) -> PackedScene:
	if path.is_empty():
		return null
	var cached: PackedScene = _scenes.get(path)
	if cached != null:
		return cached
	var loaded := load(path) as PackedScene
	if loaded == null:
		push_warning("[LazyArt] cena não carregou: %s" % path)
		return null
	_scenes[path] = loaded
	MemProbe.record_resource_load("cena", path)
	return loaded


## Mesma coisa pra textura solta (spritesheet de herói).
static func texture(path: String) -> Texture2D:
	if path.is_empty():
		return null
	var cached: Texture2D = _textures.get(path)
	if cached != null:
		return cached
	var loaded := load(path) as Texture2D
	if loaded == null:
		push_warning("[LazyArt] textura não carregou: %s" % path)
		return null
	_textures[path] = loaded
	MemProbe.record_resource_load("textura", path)
	return loaded


## Solta TUDO. Chamado no _exit_tree da partida: sem isso a arte do Orc
## continuaria na memória depois de uma partida de Slime, e duas partidas
## seguidas de heróis diferentes somariam as duas.
## ver docs/notas/data__lazy_art.md#release
static func release() -> void:
	_scenes.clear()
	_textures.clear()


## Solta uma cena temporária sem descartar o restante da partida. Usado pela
## abertura herói-vs-herói: o ícone do evento já não está em cena no turno 1
## e será pedido de novo somente se aquele evento realmente nascer no mapa.
static func release_scene(path: String) -> void:
	if path.is_empty():
		return
	_scenes.erase(path)
