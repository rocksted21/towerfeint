extends RefCounted
class_name TowerGhost
## tower_ghost.gd — a prévia semitransparente da torre presa ao mouse
## enquanto o jogador mira uma construção (ou o feint de construção). Tirado
## de tower_system.gd em 2026-08-31 — só reorganização, nenhum comportamento
## mudou.
## ver docs/notas/towers__tower_ghost.md#cabecalho
var game: Node2D
var core: TowerSystem
## Opacidade do fantasma (mirando e selado) mora no Inspector desde 2026-09-24.
const AIM_TUNING: TouchAimTuning = preload("res://tuning/touch_aim_tuning.tres")
var _last_valid_ghost_position := Vector2.ZERO
var _has_last_valid_ghost_position := false

func _init(match_node: Node2D, tower_system: TowerSystem) -> void:
	game = match_node
	core = tower_system

## Instancia a cena real da torre (mesma usada por _sync_tower_node) como
## prévia semitransparente presa ao mouse — pedido do usuário: "quero que o
## sprite da torre fique no mouse até ela ser colocada" (2026-08-20).
func _spawn_tower_ghost(slot: String) -> void:
	_clear_tower_ghost()
	var scene: PackedScene = core.build._tower_scene_for_team(game._local_build_team(), slot)
	if scene == null:
		scene = game.fallback_blue_tower_scene()
	if scene == null:
		push_warning("TowerGhost: cena de prévia não carregou para %s" % slot)
		return
	var node := scene.instantiate() as Node2D
	node.name = "TowerGhost"
	# Mesma skin da torre que vai nascer (no Orc a padrão é o TOTEM, não a cena-base).
	core.build._apply_team_skin(node, game._local_build_team(), slot)
	# A prévia precisa passar pela frente do penhasco, assim como a torre real.
	# Absoluto evita que uma mudança no z do nó raiz a faça desaparecer atrás do
	# tile frontal.
	node.z_as_relative = false
	# Na mira, o véu da TargetingLayer fica em z=9. O fantasma também usa z=9 e
	# nasce depois dessa camada, então fica visível sobre o véu e abaixo dos avisos (z=10).
	node.z_index = 9 if game.selected_action in ["tower", "feint_tower"] else 2
	node.modulate = Color(1, 1, 1, AIM_TUNING.ghost_alpha)
	# process_mode DISABLED, não os 4 setters (mesmo bug do TowerGrowPreview em…
	# ver docs/notas/towers__tower_ghost.md#bloco-2
	node.process_mode = Node.PROCESS_MODE_DISABLED
	game.add_child(node)
	# Mesmo motivo do _sync_tower_node: as torres placeholder são nós Control e engolem o…
	# ver docs/notas/towers__tower_ghost.md#bloco-3
	core.support._disable_control_mouse_filter(node)
	game.tower_ghost_node = node
	game.tower_ghost_slot = slot
	# Se o clique aconteceu com o cursor já sobre o tabuleiro, a torre aparece
	# imediatamente, sem esperar o próximo frame. Sobre o dock aguardamos a
	# primeira célula válida, sem plantar a prévia em cima da interface.
	_position_ghost_from_pointer()

func _clear_tower_ghost() -> void:
	if game.tower_ghost_node != null:
		game.tower_ghost_node.queue_free()
	game.tower_ghost_node = null
	game.tower_ghost_slot = ""
	game.tower_ghost_confirmed = false
	_last_valid_ghost_position = Vector2.ZERO
	_has_last_valid_ghost_position = false

## Chamado a cada frame (ver game._process) enquanto o jogador mira uma torre nova:
## move o fantasma para a âncora do footprint sob o mouse, sempre que possível.
func _update_tower_ghost() -> void:
	if game.tower_ghost_confirmed:
		# Ordem já selada (ver _confirm_tower_ghost): o fantasma fica parado na célula…
		# ver docs/notas/towers__tower_ghost.md#bloco-5
		return
	# "feint_tower" (ver _start_tower_feint) segue o MESMO fantasma da
	# construção real — é o ponto inteiro do mind game, o P2 não pode
	# diferenciar um do outro só olhando a prévia presa no mouse.
	if (game.selected_action != "tower" and game.selected_action != "feint_tower") or game.pending_tower_slot.is_empty():
		_clear_tower_ghost()
		return
	if game.tower_ghost_node == null or game.tower_ghost_slot != game.pending_tower_slot:
		_spawn_tower_ghost(game.pending_tower_slot)
	else:
		game.tower_ghost_node.z_index = 9
	# MIRA POR TOQUE no ar (celular, ver scripts/ui/touch_place_aim.gd): o fantasma está…
	# ver docs/notas/towers__tower_ghost.md#touch-aiming
	var touch_aiming: bool = game.touch_place_aim != null and game.touch_place_aim.aiming()
	if game.match_ui != null and game.match_ui._mouse_is_over_ui() and not touch_aiming:
		# O botão que armou a construção continua sob o cursor por um instante.
		# Não apague a prévia: mantenha a última célula válida até o cursor voltar
		# ao campo. Isso recupera a sensação de torre presa ao mouse.
		if _has_last_valid_ghost_position:
			game.tower_ghost_node.position = _last_valid_ghost_position
			game.tower_ghost_node.visible = true
		return
	_position_ghost_from_pointer()

func _position_ghost_from_pointer() -> void:
	if game.tower_ghost_node == null:
		return
	# No celular o botão da dock não fornece uma posição de mouse útil. A mira
	# de toque escolhe uma âncora livre antes de qualquer toque no tabuleiro.
	var touch_building: bool = game.touch_place_aim != null and game.touch_place_aim.armed()
	if touch_building:
		game.touch_place_aim.ensure_initial_aim()
		var touch_cell: Vector2i = game.touch_place_aim.aim_cell
		if touch_cell.x < 0:
			game.tower_ghost_node.visible = false
			return
		var touch_anchor: Vector2i = core._resolve_tower_anchor(game.pending_tower_slot, touch_cell, game._local_build_team())
		if touch_anchor.x < 0 or not core._is_tower_footprint_free(touch_anchor, game.pending_tower_slot):
			game.tower_ghost_node.visible = false
			return
		game.tower_ghost_node.position = core._tower_visual_position(touch_anchor, game.pending_tower_slot, 1, game._hero_id_for_team(game._local_build_team()))
		_last_valid_ghost_position = game.tower_ghost_node.position
		_has_last_valid_ghost_position = true
		game.tower_ghost_node.visible = true
		return
	var touch_aiming: bool = game.touch_place_aim != null and game.touch_place_aim.aiming()
	if game.match_ui != null and game.match_ui._mouse_is_over_ui() and not touch_aiming:
		# O clique no botão acontece enquanto o cursor ainda está no dock. Antes
		# disso a prévia ficava criada na origem (0, 0), invisível, e só aparecia
		# quando o mouse entrava no tabuleiro. Mostra já o primeiro espaço livre;
		# assim o jogador vê que a torre foi armada e depois pode levá-la com o
		# mouse para qualquer célula válida.
		if not _has_last_valid_ghost_position:
			var first_anchor: Vector2i = _first_free_anchor(game.pending_tower_slot)
			if first_anchor.x >= 0:
				game.tower_ghost_node.position = core._tower_visual_position(first_anchor, game.pending_tower_slot, 1, game._hero_id_for_team(game._local_build_team()))
				_last_valid_ghost_position = game.tower_ghost_node.position
				_has_last_valid_ghost_position = true
		game.tower_ghost_node.visible = _has_last_valid_ghost_position
		return
	var cell: Vector2i = game._pointer_cell()
	# CLIENTE online planta no lado direito (cols ≥ 6): sem o time, o âncora
	# puxava o fantasma pra col ≤ 4 e ele "grudava" no lado do host.
	var anchor := core._resolve_tower_anchor(game.pending_tower_slot, cell, game._local_build_team())
	if anchor.x < 0:
		game.tower_ghost_node.visible = false
		return
	game.tower_ghost_node.position = core._tower_visual_position(anchor, game.pending_tower_slot, 1, game._hero_id_for_team(game._local_build_team()))
	_last_valid_ghost_position = game.tower_ghost_node.position
	_has_last_valid_ghost_position = true
	game.tower_ghost_node.visible = true

## Primeiro espaço livre da zona local. Usado apenas como ponto inicial da
## prévia quando o cursor ainda está sobre o botão do dock.
func _first_free_anchor(slot: String) -> Vector2i:
	var team: String = game._local_build_team()
	var xs: Array[int] = []
	if team == "blue":
		for x in range(game.blue_zone_max_x(), -1, -1):
			xs.append(x)
	else:
		for x in range(game.red_zone_min_x(), game.COLS):
			xs.append(x)
	var seen: Dictionary = {}
	for y in game.tower_rows:
		for x in xs:
			var raw: Vector2i = Vector2i(x, int(y))
			var anchor: Vector2i = core._resolve_tower_anchor(slot, raw, team)
			if anchor.x < 0 or seen.has(anchor):
				continue
			seen[anchor] = true
			if core._is_tower_footprint_free(anchor, slot):
				return anchor
	return Vector2i(-1, -1)

## Chamado por game._plan_at quando o clique sela a ordem de torre: prende o fantasma…
## ver docs/notas/towers__tower_ghost.md#confirm-tower-ghost
func _confirm_tower_ghost(anchor: Vector2i) -> void:
	# A ordem agendada não altera o cenário. Remover o adorno aqui entregava ao
	# oponente a célula escolhida antes da torre existir. O `Adornos_sair` só é
	# retirado quando `_sync_tower_node()` cria a torre de verdade.
	if game.tower_ghost_node == null:
		return
	game.tower_ghost_node.position = core._tower_visual_position(anchor, game.tower_ghost_slot, 1, game._hero_id_for_team(game._local_build_team()))
	game.tower_ghost_node.visible = true
	game.tower_ghost_node.modulate = Color(1, 1, 1, AIM_TUNING.ghost_sealed_alpha)
	game.tower_ghost_node.z_index = 2
	game.tower_ghost_confirmed = true
