extends RefCounted
class_name TerrainArena
## terrain_arena.gd — monta o CHÃO da partida (2026-09-08). Saiu de
## map_layout.gd (_apply_hero_terrain_skins), que continua sendo quem chama.
## ver docs/notas/rendering__terrain_arena.md#cabecalho

const TUNING: TerrainArenaTuning = preload("res://tuning/terrain_arena_tuning.tres")
const ADORNO_TINT := preload("res://scripts/rendering/adorno_tint.gd")
const LazyArt := preload("res://scripts/data/lazy_art.gd")

## Mesmo mapa de sempre (era MapLayout.HERO_TERRAIN_SCENES). Vive aqui porque
## agora ele responde a DUAS perguntas — "qual é a arena?" e "qual é o adorno
## deste herói?" — e as duas saem da mesma cena.
const HERO_TERRAIN_SCENES := {
	"orc": "res://scenes/terrenos/chao_orc_e_slime.tscn",
	"slime": "res://scenes/terrenos/chao_slime.tscn",
	"vampire": "res://scenes/terrenos/chao_vampire.tscn",
	"infernal": "res://scenes/terrenos/chao_infernal.tscn",
}
const HERO_TERRAIN_FALLBACK := "res://scenes/terrenos/chao_mage.tscn"

var game: Node2D

## As camadas "Adornos_sair" que nasceram, por lado ("blue"/"red") — é o que
## TerrainAdornoSair varre pra apagar a tumba debaixo da torre.
var adorno_sair_layers := {"blue": [], "red": []}


## Largura de cada metade de terreno, da borda de fora até a costura (7,5 grids).
const HALF_WIDTH := 240.0
## Quanto cada metade recuou pra fora com o tabuleiro de 13 (1 grid). O meio
## ganha 2x isto, tapado por _spawn_middle. 0 = o encaixe antigo, sem vão.
const MIDDLE_PUSH := 32.0


func _init(match_node: Node2D) -> void:
	game = match_node


## X da costura: o centro do tabuleiro (a câmera também mira aqui).
func _center_x() -> float:
	return game.ORIGIN.x + float(game.COLS - 1) * game.CELL * 0.5


func build() -> void:
	# Os terrenos que ficaram embutidos na cena2 (TileMapLayer solto) são só
	# escondidos, se ainda existirem.
	for old_name in ["chao_vampire", "chao_infernal", "chao_mage", "chao_orc_e_slime"]:
		var old_layer := game.get_node_or_null(old_name) as CanvasItem
		if old_layer:
			old_layer.visible = false
	var blue_terrain_path := _scene_path(MatchConfig.player_hero)
	var red_terrain_path := _scene_path(MatchConfig.ai_hero)
	var arena_path := ""
	if TUNING.modo == TerrainArenaTuning.Modo.DOIS_TERRENOS:
		# Modo antigo: o chão de cada herói na metade dele, emenda no meio.
		_spawn_ground(blue_terrain_path, "ArenaBlue", false)
		_spawn_ground(red_terrain_path, "ArenaRed", true)
	else:
		arena_path = _scene_path(_arena_hero_id())
		_spawn_ground(arena_path, "ArenaBlue", false)
		_spawn_ground(arena_path, "ArenaRed", true)
		_spawn_middle(arena_path)

	# Antes, mesmo em arena única, estes dois calls carregavam as cenas completas
	# dos dois heróis e só então apagavam o chão delas em _strip(). Isso puxava
	# TileSets do adversário sem que o mapa precisasse deles. O padrão é um
	# bioma único coerente; o modo antigo continua disponível no tuning.
	if TUNING.modo != TerrainArenaTuning.Modo.DOIS_TERRENOS and not TUNING.adornos_por_heroi:
		_spawn_adorno(arena_path, "AdornoBlue", false, "blue")
		_spawn_adorno(arena_path, "AdornoRed", true, "red")
	else:
		_spawn_adorno(blue_terrain_path, "AdornoBlue", false, "blue")
		_spawn_adorno(red_terrain_path, "AdornoRed", true, "red")


func _scene_path(hero: String) -> String:
	return HERO_TERRAIN_SCENES.get(hero, HERO_TERRAIN_FALLBACK)


## Qual bioma vira a arena.
## ver docs/notas/rendering__terrain_arena.md#arena-hero-id
func _arena_hero_id() -> String:
	# Online: esta é a autoridade visual da partida. `map_id` veio do host no
	# payload antes de MatchLoad abrir cena2; não derive do loadout local aqui.
	if MatchConfig.online_active and MatchConfig.map_id in HERO_TERRAIN_SCENES:
		return MatchConfig.map_id
	if TUNING.modo == TerrainArenaTuning.Modo.FIXA:
		return TUNING.arena_fixa
	if TUNING.modo == TerrainArenaTuning.Modo.HEROI_AZUL:
		return _blue_hero_id()
	var pair := [MatchConfig.player_hero, MatchConfig.ai_hero]
	pair.sort()
	if str(pair[0]) == str(pair[1]):
		return str(pair[0])
	return str(pair[("%s|%s" % [pair[0], pair[1]]).hash() % 2])


## Herói do time AZUL, visto de QUALQUER uma das duas máquinas.
## ver docs/notas/rendering__terrain_arena.md#blue-hero-id
func _blue_hero_id() -> String:
	if MatchConfig.online_active and MatchConfig.online_local_team == "red":
		return MatchConfig.ai_hero
	return MatchConfig.player_hero


## O outro lado — o espelho exato de _blue_hero_id().
func _red_hero_id() -> String:
	if MatchConfig.online_active and MatchConfig.online_local_team == "red":
		return MatchConfig.player_hero
	return MatchConfig.ai_hero


## ─── CHÃO ───

func _spawn_ground(scene_path: String, node_name: String, mirrored: bool) -> void:
	var packed := LazyArt.scene(scene_path)
	if not packed:
		push_warning("Terreno não carregou: %s" % scene_path)
		return
	var ground := packed.instantiate() as Node2D
	if ground == null:
		return
	ground.name = node_name
	_strip(ground, false)
	_place(ground, mirrored, false)
	# O componente TerrainCliffOcclusion, configurado dentro da cena do terreno,
	# instala aqui a frente dos cliffs. O piso continua no TileMap original.
	if MemProbe.is_enabled():
		MemProbe.mark("arena: chão %s" % node_name)
	_spawn_apron(packed, node_name, mirrored)


## AVENTAL: uma segunda cópia do MESMO chão, espelhada na borda de fora, só pra o mapa…
## ver docs/notas/rendering__terrain_arena.md#spawn-apron
func _spawn_apron(packed: PackedScene, node_name: String, mirrored: bool) -> void:
	var apron := packed.instantiate() as Node2D
	if apron == null:
		return
	apron.name = node_name + "Avental"
	_strip(apron, false)
	_place(apron, not mirrored, true)
	if MemProbe.is_enabled():
		MemProbe.mark("arena: avental %s" % node_name)


## ─── O MEIO (2026-09-24) ───

## As metades recuaram MIDDLE_PUSH cada; o vão no centro é tapado com a PRÓPRIA
## costura do terreno, espelhada: duas cópias do chão, cada uma recortada numa
## faixa (Control com clip_contents) e desenhada POR BAIXO das metades. A da
## esquerda continua a metade azul como se ela seguisse além da costura; a da
## direita, a vermelha. As duas se encontram no centro, espelho com espelho.
## PROVISÓRIO até o terreno ser repintado com o meio largo.
func _spawn_middle(scene_path: String) -> void:
	if MIDDLE_PUSH <= 0.0:
		return
	var packed := LazyArt.scene(scene_path)
	if not packed:
		return
	var center: float = _center_x()
	var seam_left: float = center - MIDDLE_PUSH
	var seam_right: float = center + MIDDLE_PUSH
	# Faixa da esquerda [seam_left, center]: a metade AZUL espelhada na costura dela.
	_spawn_middle_strip(packed, "ArenaMeioEsq", seam_left, center, true, seam_left + HALF_WIDTH)
	# Faixa da direita [center, seam_right]: a metade VERMELHA espelhada na dela.
	_spawn_middle_strip(packed, "ArenaMeioDir", center, seam_right, false, seam_right - HALF_WIDTH)


func _spawn_middle_strip(packed: PackedScene, node_name: String, from_x: float, to_x: float, mirrored: bool, ground_x: float) -> void:
	var ground := packed.instantiate() as Node2D
	if ground == null:
		return
	_strip(ground, false)
	_clear_middle_cliffs(ground)
	var clip := Control.new()
	clip.name = node_name
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.clip_contents = true
	clip.position = Vector2(from_x, -20.0 * game.CELL)
	clip.size = Vector2(to_x - from_x, 40.0 * game.CELL)
	clip.z_index = -3
	ground.scale.x = -1.0 if mirrored else 1.0
	# O chão dentro do recorte fica na posição de MUNDO que teria solto.
	ground.position = Vector2(ground_x, -game.CELL) - clip.position
	clip.add_child(ground)
	_limita_luz_por_item(ground)
	game.add_child(clip)
	game.move_child(clip, 0)


## Na faixa do meio o cliff não se repete: some toda camada de `meio_sem_camadas`.
func _clear_middle_cliffs(root: Node2D) -> void:
	for node in _all_nodes(root):
		if not (node is TileMapLayer):
			continue
		var n := str(node.name).to_lower()
		for prefix in TUNING.meio_sem_camadas:
			if n.begins_with(str(prefix).to_lower()):
				(node as TileMapLayer).clear()
				break


## ─── ADORNO ───

func _spawn_adorno(scene_path: String, node_name: String, mirrored: bool, team: String) -> void:
	var packed := LazyArt.scene(scene_path)
	if not packed:
		return
	var adorno := packed.instantiate() as Node2D
	if adorno == null:
		return
	adorno.name = node_name
	_strip(adorno, true)
	_place(adorno, mirrored, false)
	# Depois do _place: a virada usa to_global/to_local, então o nó precisa já
	# estar na árvore e na posição final.
	if mirrored and _confronto_espelhado():
		_flip_adornos_vertical(adorno)
	# O cliff frontal usa z absoluto 0. Adornos são arte de cenário e precisam
	# continuar inteiros, sem serem cobertos pela face; a torre ocupa a camada
	# Y-sort dos atores e fica abaixo do adorno, que é limpo ao construir.
	adorno.z_as_relative = false
	adorno.z_index = 1
	# Depois do _strip/_place: o dessaturador é o último passo, quando as
	# camadas que sobraram já são só as de adorno.
	ADORNO_TINT.apply(adorno, TUNING)
	adorno_sair_layers[team] = _collect_sair_layers(adorno)
	if MemProbe.is_enabled():
		MemProbe.mark("arena: adorno %s" % node_name)


func _collect_sair_layers(root: Node) -> Array:
	var found := []
	for node in _all_nodes(root):
		if node is TileMapLayer and node.name == TUNING.camada_adorno_sair:
			found.append(node)
	return found


## ─── CONFRONTO ESPELHADO ───

## Herói igual dos dois lados? Aí o espelho horizontal sozinho clona o campo.
## ver docs/notas/rendering__terrain_arena.md#confronto-espelhado
func _confronto_espelhado() -> bool:
	if not TUNING.vira_adorno_no_confronto_igual:
		return false
	return str(MatchConfig.player_hero) == str(MatchConfig.ai_hero)


## Vira as camadas de adorno no eixo SUL<->NORTE (só a cópia vermelha).
func _flip_adornos_vertical(adorno: Node2D) -> void:
	for node in _all_nodes(adorno):
		if not str(node.name).to_lower().begins_with(str(TUNING.prefixo_adorno).to_lower()):
			continue
		if node is TileMapLayer:
			_flip_layer_vertical(node as TileMapLayer)
		# As velas moram DENTRO da camada de adorno (são filhas dela), então
		# viram junto — senão o tile ia pro norte e a chama ficava no sul.
		for filho in _all_nodes(node):
			if filho != node and filho is Node2D and not (filho is TileMapLayer):
				_flip_node_vertical(filho as Node2D)


## Meio do campo no eixo Y. game.ORIGIN é o CENTRO da célula (0,0) — hoje
## (16,-16) — então o campo vai de -32 a 224 e o meio é 96, não 128.
func _centro_y_do_campo() -> float:
	return game.ORIGIN.y - game.CELL * 0.5 + float(game.ROWS) * game.CELL * 0.5


## Reflete UM nó (vela, tocha) em torno do meio do campo, sem virar a arte
## dele de cabeça pra baixo — só a posição muda.
func _flip_node_vertical(node: Node2D) -> void:
	var centro_y: float = _centro_y_do_campo()
	var mundo := node.global_position
	node.global_position = Vector2(mundo.x, 2.0 * centro_y - mundo.y)


## Troca cada tile de fileira pelo reflexo dela em torno do meio do campo. O
## tile em si continua de pé: quem se move é a CÉLULA, não a arte — virar o nó
## com scale.y = -1 deixaria toda tumba de cabeça pra baixo.
func _flip_layer_vertical(layer: TileMapLayer) -> void:
	var centro_y: float = _centro_y_do_campo()
	var guardadas := []
	for celula in layer.get_used_cells():
		guardadas.append({
			"mundo": layer.to_global(layer.map_to_local(celula)),
			"fonte": layer.get_cell_source_id(celula),
			"atlas": layer.get_cell_atlas_coords(celula),
			"alt": layer.get_cell_alternative_tile(celula),
		})
	layer.clear()
	for t in guardadas:
		var mundo: Vector2 = t["mundo"]
		var destino := layer.local_to_map(layer.to_local(Vector2(mundo.x, 2.0 * centro_y - mundo.y)))
		layer.set_cell(destino, int(t["fonte"]), t["atlas"], int(t["alt"]))


## ─── ARRUMAÇÃO COMUM ───

## Deixa na cópia só a metade que interessa.
## ver docs/notas/rendering__terrain_arena.md#strip
func _strip(root: Node2D, keep_adorno: bool) -> void:
	for node in _all_nodes(root):
		# A lista foi montada ANTES do primeiro free — um prop já removido
		# levou os filhos dele junto e eles ainda estão aqui.
		if not is_instance_valid(node) or node == root:
			continue
		if _is_adorno(node) == keep_adorno:
			continue
		if node is TileMapLayer:
			(node as TileMapLayer).clear()
		elif node is Node2D and not keep_adorno:
			# Prop do herói numa cópia de CHÃO some de vez em vez de ficar invisível…
			# ver docs/notas/rendering__terrain_arena.md#parent
			var parent: Node = node.get_parent()
			if parent:
				parent.remove_child(node)
			node.free()
		elif node is CanvasItem:
			(node as CanvasItem).visible = false


## Prefixo casa SEM olhar maiúscula (2026-09-09): o usuário batizou o grupo de
## velas do chao_infernal de "velas" e o filtro comparava com "Velas" — as 8
## velas e a luz delas sumiam da partida por causa de uma letra. Nome de nó no
## editor é digitado à mão; o filtro é que tem que ser tolerante.
func _is_adorno(node: Node) -> bool:
	var n := str(node.name).to_lower()
	if n.begins_with(str(TUNING.prefixo_adorno).to_lower()):
		return true
	for prefix in TUNING.nos_prop_do_heroi:
		if n.begins_with(str(prefix).to_lower()):
			return true
	# Filho de adorno é adorno (a "rachados" dentro de um "Adornos_*").
	var parent := node.get_parent()
	return parent != null and parent is CanvasItem and _is_adorno(parent)


## As cenas de terreno nasceram 1 grid abaixo do tabuleiro e o usuário estendeu cada…
## ver docs/notas/rendering__terrain_arena.md#place
func _place(node: Node2D, mirrored: bool, apron: bool) -> void:
	node.position.y = -game.CELL
	# Cada metade tem EDGE_OUT de largura até a costura no centro. Com 13 colunas
	# (2026-09-24) as metades recuaram 1 grid pra fora junto com as zonas; o vão
	# que abre no meio é tapado por _spawn_middle.
	var center: float = _center_x()
	if mirrored:
		node.scale.x = -1.0
		node.position.x = center + HALF_WIDTH + MIDDLE_PUSH
	else:
		node.scale.x = 1.0
		node.position.x = center - HALF_WIDTH - MIDDLE_PUSH
	# O avental nasce na MESMA borda do lado dele, com a escala X invertida em
	# relação à cópia principal — é isso que dobra o chão pra FORA em vez de
	# repeti-lo, e o tile que encosta na costura é ele mesmo do outro lado.
	if apron:
		node.scale.x = -node.scale.x
	node.z_index = -2
	_limita_luz_por_item(node)
	game.add_child(node)
	game.move_child(node, 0)


## Encolhe o item desenhado pra caber no orçamento de luz do renderizador.
## ver docs/notas/rendering__terrain_arena.md#quadrante-de-render
func _limita_luz_por_item(root: Node2D) -> void:
	var tamanho: int = maxi(TUNING.quadrante_de_render, 1)
	for node in _all_nodes(root):
		if node is TileMapLayer:
			(node as TileMapLayer).rendering_quadrant_size = tamanho


func _all_nodes(root: Node) -> Array:
	var out := [root]
	for child in root.get_children():
		out.append_array(_all_nodes(child))
	return out
