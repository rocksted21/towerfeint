extends Control
## boot_loading.gd — A ABERTURA DO JOGO (2026-09-12). Primeira cena do
## projeto: mostra o fundo do menu, o nome do jogo, os seis emblemas, "CARREGANDO"
## e a barra enquanto res://scenes/ui/Title.tscn carrega em segundo plano.
##
## Existe porque a abertura antiga era a logomarca da GODOT (o boot splash
## padrão) seguida do título aparecendo seco. O splash do motor é imagem
## parada — não roda script, não tem barra — então ele foi APAGADO em
## project.godot (boot_splash/show_image=false, bg_color = o mesmo roxo quase
## preto desta tela) e quem faz a abertura agora é esta cena, que reusa o
## mesmo painel da tela de loading da partida. Além do título, ela já aquece a
## seleção de herói: JOGAR não deve ser o primeiro momento em que seus cards
## e sprites entram do disco.
##
## A BARRA AQUI É DE VERDADE: ResourceLoader.load_threaded_get_status devolve
## o progresso real do carregamento do título. Quando o carregamento em
## segundo plano não estiver disponível (build web sem thread, por exemplo), a
## tela cai no caminho simples e abre o título assim mesmo.
## ver docs/notas/ui__loading__boot_loading.md#cabecalho

const TITLE_SCENE := "res://scenes/ui/Title.tscn"
const HERO_SELECT_SCENE := "res://scenes/ui/HeroSelect.tscn"
const TUNING: LoadingScreenTuning = preload("res://tuning/loading_screen_tuning.tres")
const LazyArt := preload("res://scripts/data/lazy_art.gd")
const PckUpdater := preload("res://scripts/update/pck_updater.gd")

## A seleção monta os cards em runtime, então suas quatro folhas `idle` não
## aparecem como dependências do HeroSelect.tscn. Pedir só a cena deixaria o
## primeiro toque em JOGAR ainda decodificando estas texturas no frame da
## troca. Estas são exatamente as quatro artes que HeroSelectCard usa.
## Array simples, não PackedStringArray(...): dentro de `const` o construtor não
## é expressão constante pro parser da BUILD EXPORTADA (tokens binários) — no
## editor passa, no celular o script inteiro falha e a tela de boot nasce vazia
## (2026-09-22). Vira PackedStringArray só em _opening_paths().
const HERO_SELECT_IDLE_TEXTURES := [
	"res://scenes/herois/Orc/spritesnovos/orc_idle.png",
	"res://scenes/herois/Infernal/sprites/infernal_idle.png",
	"res://scenes/herois/Vampire/sprites/vampire_idle.png",
	"res://scenes/herois/slime/sprites/slime_idle.png",
]

## Texturas e shader chamados por UIKit.frame()/portrait() enquanto os cards
## são construídos. Também não são dependências declaradas da cena, porque o
## UIKit os busca por `load()` em runtime.
const HERO_SELECT_CHROME_RESOURCES := [
	"res://ui/mobile-ui/Textures/Levels/LevelFrame_Background.png",
	"res://ui/mobile-ui/Textures/Levels/LevelFrame_Active.png",
	"res://ui/mobile-ui/Textures/Unit Frame/UnitFrame_Avatar_Background.png",
	"res://ui/mobile-ui/Textures/Unit Frame/UnitFrame_Avatar_Overlay.png",
	"res://shaders/neon_tint.gdshader",
	"res://ui/fonts/PressStart2P-Regular.ttf",
]

var _panel: LoadingPanel
var _pump: LoadingPump

func _ready() -> void:
	_panel = LoadingPanel.new()
	add_child(_panel)
	_panel.build(false, true)
	_panel.set_title("CARREGANDO")
	_pump = LoadingPump.new(get_tree(), _panel)
	# Atualização direta (Android + PC): true = reabrindo o app com o pacote novo.
	if await PckUpdater.run(self, _panel):
		return
	await _abrir_titulo()


func _abrir_titulo() -> void:
	var started := Time.get_ticks_msec()
	_panel.set_job(0.08, "")
	await _pump.frames(TUNING.step_frames)

	var resources := await _carregar_abertura()
	var packed := resources.get(TITLE_SCENE) as PackedScene
	# Carregar o PackedScene sozinho não executa HeroSelect._ready(). Montamos
	# uma instância invisível agora, enquanto a barra está visível, e a
	# entregamos ao título para o clique em JOGAR reaproveitar exatamente esta
	# árvore já pronta.
	_panel.set_job(0.95, "INTERFACE")
	await _pump.frame()
	var warmed_hero_select: Control = await _montar_selecao_pronta(resources)
	if warmed_hero_select != null:
		MatchConfig.cache_pre_warmed_hero_select(warmed_hero_select)
	_panel.set_job(1.0, "PRONTO")
	await _pump.until(func() -> bool:
		return _panel.settled() and (Time.get_ticks_msec() - started) / 1000.0 >= TUNING.boot_min_seconds)
	await _pump.seconds(TUNING.boot_hold_seconds)

	if packed != null:
		get_tree().change_scene_to_packed(packed)
	else:
		get_tree().change_scene_to_file(TITLE_SCENE)


## Carrega em paralelo tudo que a rota Boot -> Title -> HeroSelect precisa no
## primeiro uso. `load_threaded_get()` é importante: ele finaliza cada pedido e
## o deixa no cache do ResourceLoader; depois `LazyArt.texture()` adota as
## quatro folhas no cache específico usado pelos previews.
func _carregar_abertura() -> Dictionary:
	var paths := _opening_paths()
	var pending: Dictionary = {}
	var loaded: Dictionary = {}
	for path in paths:
		var result := ResourceLoader.load_threaded_request(path)
		if result == OK:
			pending[path] = true
			continue
		# Alguns targets Web não têm loader em thread. Ainda fazemos o trabalho
		# nesta tela, em vez de empurrá-lo para o clique em JOGAR.
		var resource := load(path)
		if resource != null:
			loaded[path] = resource
		else:
			push_warning("[boot] recurso de abertura não carregou: %s" % path)

	while not pending.is_empty():
		var progressed := float(loaded.size())
		for path in pending.keys():
			var progress: Array = []
			var status := ResourceLoader.load_threaded_get_status(path, progress)
			if status == ResourceLoader.THREAD_LOAD_LOADED:
				loaded[path] = ResourceLoader.load_threaded_get(path)
				pending.erase(path)
			elif status != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				push_warning("[boot] pedido em thread falhou: %s" % path)
				pending.erase(path)
			else:
				progressed += float(progress[0]) if not progress.is_empty() else 0.0
		# 0.08 a 0.95: o resto da barra é o respiro do fim, pra ela nunca
		# encostar em 1.0 antes de todos os recursos estarem prontos.
		_panel.set_job(0.08 + 0.87 * progressed / float(paths.size()), "HERÓIS")
		await _pump.frame()

	for path in HERO_SELECT_IDLE_TEXTURES:
		LazyArt.texture(path)
	return loaded


func _opening_paths() -> PackedStringArray:
	var paths := PackedStringArray([TITLE_SCENE, HERO_SELECT_SCENE])
	paths.append_array(PackedStringArray(HERO_SELECT_IDLE_TEXTURES))
	paths.append_array(PackedStringArray(HERO_SELECT_CHROME_RESOURCES))
	# A arte que aparece na própria abertura também entra no carregamento
	# paralelo: fundo compartilhado do menu e os seis emblemas da ranqueada.
	paths.append_array(LoadingPanel.boot_visual_paths())
	return paths


func _montar_selecao_pronta(resources: Dictionary) -> Control:
	var packed := resources.get(HERO_SELECT_SCENE) as PackedScene
	if packed == null:
		return null
	var scene := packed.instantiate() as Control
	if scene == null:
		return null
	# O _ready() ainda roda ao entrar na árvore e monta cards/modais. Por alguns
	# frames a seleção fica visível ATRÁS da barra: isso força o renderer a
	# enviar texturas e shaders para a GPU enquanto o jogador ainda está no
	# loading, em vez de pagar esse custo no primeiro frame de JOGAR.
	scene.visible = false
	scene.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(scene)
	# A seleção foi feita sob demanda para o caminho normal, mas aqui estamos
	# justamente na tela de loading: aproveitamos o tempo dela para construir
	# também BUILDS e SKINS completos, inclusive suas páginas internas.
	scene.call("_ensure_loadout_modal")
	scene.call("_ensure_skins_modal")
	scene.visible = true
	move_child(scene, 0)
	await _pump.frames(maxi(TUNING.step_frames, 2))
	scene.visible = false
	remove_child(scene)
	return scene
