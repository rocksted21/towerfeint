extends RefCounted
class_name TowerBuild
## tower_build.gd — pedaço de tower_system.gd (quebra de 2026-09-09): TUDO que
## acontece ANTES da torre existir no tabuleiro. Abrir o menu de contexto,
## escolher o slot, ler a variante escolhida no loadout, montar a linha de
## texto do menu, ligar/atualizar/confirmar o fantasma preso ao mouse, e
## começar de verdade a ordem de construção (ou o BLEFE dela).
## ver docs/notas/towers__tower_build.md#cabecalho
var game: Node2D
var core: TowerSystem

func _init(match_node: Node2D, tower_system: TowerSystem) -> void:
	game = match_node
	core = tower_system

## Mesma resolução acima, mas pra cena de torre (ver game.tower_scene_roster): time ->
## herói escolhido em MatchConfig -> conjunto de 4 cenas. Herói sem cena de
## torre própria ainda cai no Orc (silhueta, não crasha nem some).
func _tower_scene_roster_for_team(team: String) -> Dictionary:
	var hero_id: String = MatchConfig.player_hero if team == "blue" else MatchConfig.ai_hero
	return game.tower_scene_roster(hero_id)

func _tower_scene_for_team(team: String, slot: String) -> PackedScene:
	var hero_id: String = MatchConfig.player_hero if team == "blue" else MatchConfig.ai_hero
	return game.tower_scene_for(hero_id, slot)

## Skin da torre daquele time: a equipada se o time é deste aparelho, a padrão
## do catálogo se é o rival. Prévia, obra e torre pronta passam TODAS por aqui.
## ver docs/notas/towers__tower_build.md#apply-team-skin
func _apply_team_skin(node: Node2D, team: String, slot: String) -> void:
	var hero_id: String = MatchConfig.player_hero if team == "blue" else MatchConfig.ai_hero
	var skin_id := TowerSkinCatalog.DEFAULT_ID
	if team == game._local_build_team():
		skin_id = Progression.selected_tower_skin(hero_id, slot)
	TowerLevelArt.apply_skin(node, hero_id, slot, skin_id)

## Conectado aos 4 botões de arquétipo no dock direito.
## ver docs/notas/towers__tower_build.md#start-tower-build
func _start_tower_build(slot: String, variant: String = "") -> void:
	AudioManager.play_ui("Clique")
	if game.game_over or not game.capture_contest.is_empty():
		return
	if not core._has_free_tower_footprint(slot, game._local_build_team()):
		AudioManager.play_ui("Erro")
		game.status = "SEM ESPAÇO para essa torre na sua zona de construção."
		game.match_ui._update_ui()
		return
	_close_tower_menu()
	game.selected_action = "tower"
	game.pending_tower_slot = slot
	game.pending_tower_variant = variant if game.TOWER_VARIANTS.get(slot, {}).has(variant) else ""
	# A torre nasce com a mira da BUILD (aba TORRES do loadout, ver
	# Progression.tower_aim_default). Desde 2026-09-22 é o único lugar onde a
	# mira se escolhe — a faixa que girava no menu de contexto saiu.
	# ver docs/notas/towers__tower_build.md#pending-tower-aim
	game.pending_tower_aim = Progression.tower_aim_default(slot)
	game.queued_order = {}
	game.order_sealed = false
	if game.touch_place_aim != null:
		game.touch_place_aim.prepare_for_build(slot)
	if game.pending_tower_variant != "":
		game.status = "TORRE (%s · %s): escolha uma célula livre no seu lado." % [_tower_slot_label(slot), _variant_label(slot, game.pending_tower_variant)]
	else:
		game.status = "TORRE (%s): escolha uma célula livre no seu lado." % _tower_slot_label(slot)
	_spawn_tower_ghost(slot)
	game.match_ui._update_ui()

# Consulta da variante de torre mora em tower_variants.gd desde 2026-08-31.
# ver docs/notas/towers__tower_build.md#tower-variant-key
func _tower_variant_key(cell: Vector2i) -> String:
	return core.variants._tower_variant_key(cell)

func _tower_variant_stats(cell: Vector2i) -> Dictionary:
	return core.variants._tower_variant_stats(cell)

func _variant_label(slot: String, key: String) -> String:
	return core.variants._variant_label(slot, key)

func _tower_variant_target_mode(cell: Vector2i) -> String:
	return core.variants._tower_variant_target_mode(cell)

## Linha curta de status da torre — "Nv 2 · PORRADA · MURALHA".
## ver docs/notas/towers__tower_build.md#tower-info-line
func _tower_info_line(cell: Vector2i) -> String:
	var owner := str(game.towers.get(cell, ""))
	if owner == "" or owner == "neutral":
		return ""
	var slot := core.state._tower_slot(cell)
	# A Forja central (torre neutra, cell = neutral_tower_cell) é ancorada internamente…
	# ver docs/notas/towers__tower_build.md#type-label
	var type_label := "FORJA" if cell == game.neutral_tower_cell else str(game.TOWER_SLOT_LABELS.get(slot, "TORRE"))
	var parts := PackedStringArray(["Nv %d" % core.state._tower_level(cell), type_label])
	var vkey := _tower_variant_key(cell)
	if vkey != "":
		parts.append(_variant_label(slot, vkey))
	return "  ·  ".join(parts)

func _tower_slot_label(slot: String) -> String:
	return str(game.TOWER_SLOT_LABELS.get(slot, "TORRE"))

## Mesmo dock de arquétipos, mas pro FEINT de construção — pedido do usuário…
## ver docs/notas/towers__tower_build.md#start-tower-feint
func _start_tower_feint(slot: String) -> void:
	AudioManager.play_ui("Clique")
	if game.game_over or not game.capture_contest.is_empty():
		return
	if not core._has_free_tower_footprint(slot, game._local_build_team()):
		AudioManager.play_ui("Erro")
		game.status = "SEM ESPAÇO para essa torre na sua zona de construção."
		game.match_ui._update_ui()
		return
	_close_tower_menu()
	game.selected_action = "feint_tower"
	game.pending_tower_slot = slot
	game.queued_order = {}
	game.order_sealed = false
	if game.touch_place_aim != null:
		game.touch_place_aim.prepare_for_build(slot)
	game.status = "%s (%s): escolha uma célula livre no seu lado." % [FeintVocabulary.VERB, _tower_slot_label(slot)]
	_spawn_tower_ghost(slot)
	game.match_ui._update_ui()

# O fantasma de construção (prévia da torre presa ao mouse) mora em tower_ghost.gd…
# ver docs/notas/towers__tower_build.md#spawn-tower-ghost
func _spawn_tower_ghost(slot: String) -> void:
	core.ghost._spawn_tower_ghost(slot)

func _clear_tower_ghost() -> void:
	core.ghost._clear_tower_ghost()

func _update_tower_ghost() -> void:
	core.ghost._update_tower_ghost()

func _confirm_tower_ghost(anchor: Vector2i) -> void:
	core.ghost._confirm_tower_ghost(anchor)

## O menu de contexto do tabuleiro (montar a lista de ações + desenhar o painel…
## ver docs/notas/towers__tower_build.md#open-tower-menu
func _open_tower_menu(cell: Vector2i, team: String = "blue", pointer_screen_position: Vector2 = Vector2(-1.0, -1.0), feint_only: bool = false) -> void:
	core.context_menu._open_tower_menu(cell, team, pointer_screen_position, feint_only)

func _close_tower_menu() -> void:
	core.context_menu._close_tower_menu()
