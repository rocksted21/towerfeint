extends RefCounted
class_name TowerNodes
## tower_nodes.gd — pedaço de tower_system.gd (quebra de 2026-09-09): o CORPO
## da torre na cena. Criar/casar/limpar o nó de cada célula, o pisca-pisca da
## torre selada e o tom frio do APAGÃO, achar o nó do nível certo e os
## marcadores de boca/raiz, e todo o ciclo de animação do ATIRADOR (pegar o
## sprite, tocar o ataque, voltar pro idle).
## ver docs/notas/towers__tower_nodes.md#cabecalho
const TowerBadgeTuningRef: TowerBadgeTuning = preload("res://tuning/tower_badge_tuning.tres")
const TowerLevelFXRef := preload("res://scripts/towers/tower_level_fx.gd")
const TowerSkinCatalog := preload("res://scripts/data/tower_skin_catalog.gd")

## Plano da torre neutra: abaixo dos projéteis (ver ProjectileVisualDepth).
const NEUTRAL_TOWER_Z := -3
var game: Node2D
var core: TowerSystem

func _init(match_node: Node2D, tower_system: TowerSystem) -> void:
	game = match_node
	core = tower_system

## Torres com efeito de "torre calada" aplicado agora — selada (profanada) ou apagada…
## ver docs/notas/towers__tower_nodes.md#disabled-fx-towers
var _disabled_fx_towers: Dictionary = {}

func _sync_tower_nodes() -> void:
	for cell in game.towers:
		_sync_tower_node(cell)
	_purge_orphan_tower_nodes()

## Libera o CORPO de torre cujo `cell` não existe mais em game.towers.
## ver docs/notas/towers__tower_nodes.md#purge-orphan-tower-nodes
func _purge_orphan_tower_nodes() -> void:
	for cell in game.tower_nodes.keys():
		if game.towers.has(cell):
			continue
		var node: Node2D = game.tower_nodes[cell]
		if is_instance_valid(node):
			node.queue_free()
		game.tower_nodes.erase(cell)

func _sync_tower_node(cell: Vector2i) -> void:
	if not game.towers.has(cell):
		return
	var node: Node2D = game.tower_nodes.get(cell)
	if node == null:
		var owner: String = game.towers[cell]
		# Torre neutra usa a placeholder genérica fixa, mas a cena entra sob
		# demanda, não no boot da partida.
		# ver docs/notas/towers__tower_nodes.md#scene
		var scene: PackedScene
		if owner == "blue" or owner == "red":
			var tower_slot := core.state._tower_slot(cell)
			scene = core.build._tower_scene_for_team(owner, tower_slot)
			if scene == null:
				scene = game.fallback_blue_tower_scene() if owner == "blue" else game.fallback_red_tower_scene()
		else:
			scene = game.neutral_tower_scene()
		if scene == null:
			push_warning("TowerNodes: cena de torre não carregou para %s" % owner)
			return
		node = scene.instantiate() as Node2D
		node.name = "Torre_%d_%d" % [cell.x, cell.y]
		# A torre compartilha o Y-sort dos corpos: o pé dela e o pé da tropa
		# decidem quem passa na frente. O z=2 da camada é RELATIVO ao mapa (-3),
		# então ambos ficam no plano efetivo -1, abaixo da face frontal do cliff (0).
		# O pixel de viés faz a tropa ganhar empates de posição.
		var actor_layer: Node2D = game.troop_body_layer if game.troop_body_layer != null else game
		if actor_layer == game.troop_body_layer:
			node.z_as_relative = true
			node.z_index = 0
		else:
			# Fallback defensivo para uma criação anterior ao bootstrap das camadas.
			node.z_as_relative = false
			node.z_index = 1
		# Forja ABAIXO dos projéteis (-2) que cruzam o meio do mapa (2026-09-24).
		if cell == game.neutral_tower_cell:
			node.z_as_relative = false
			node.z_index = NEUTRAL_TOWER_Z
		actor_layer.add_child(node)
		game.tower_nodes[cell] = node
		# Skin por time (equipada no local, padrão no rival) — ver
		# TowerBuild._apply_team_skin. A raiz original continua com a mira/combate.
		if owner == "blue" or owner == "red":
			core.build._apply_team_skin(node, owner, core.state._tower_slot(cell))
		# Marco de auditoria: separa o custo visual da torre do evento que
		# costuma nascer logo depois (turno 2 nas partidas observadas).
		if MemProbe.is_enabled():
			MemProbe.mark("torre criada: %s / %s" % [owner, core.state._tower_slot(cell)])
		# CONTORNO (2026-09-10) — mesmo shader do herói, pra torre não se
		# perder na muvuca de adorno/tropa. Uma vez só, na criação: cobre TODO
		# CanvasItem da cena (TileMapLayer dos níveis + sprite do atirador),
		# então arte de torre nova já nasce contornada, sem retrabalho.
		# ver docs/notas/towers__tower_nodes.md#outline
		var outline_color: Color = game.BLUE if owner == "blue" else game.RED if owner == "red" else game.NEUTRAL
		# A FORJA fica SEM contorno (2026-09-13, pedido do usuário: "tira esse
		# contorno shader da forja só pra eu ver como fica") — knob
		# forge_outline_enabled em tuning/tower_badge_tuning.tres.
		if cell != game.neutral_tower_cell or TowerBadgeTuningRef.forge_outline_enabled:
			TowerOutline.apply(node, outline_color)
		# Bug 2026-08-21: as torres placeholder (ColorRect "N1/N2/N3", ver…
		# ver docs/notas/towers__tower_nodes.md#bloco-5
		core.support._disable_control_mouse_filter(node)
		# Torre NOVA no mapa (este ramo roda uma vez só por torre): esmaga o adorno que…
		# ver docs/notas/towers__tower_nodes.md#bloco-6
		if game.terrain_adorno_sair:
			game.terrain_adorno_sair.clear_under(cell, core.state._tower_slot(cell))
	# Reposiciona a cada sync porque o pé da torre muda de linha quando ela
	# ganha altura ao evoluir (ver _tower_foot_cell). Marchando, quem manda na
	# posição é a sombra dela na lane (ver TowerMarch._place).
	if game.tower_march == null or not game.tower_march.marching(cell):
		node.position = core._tower_visual_position(cell, core.state._tower_slot(cell), core.state._tower_level(cell))
	var owner: String = game.towers[cell]
	# 2026-08-22: tingir a torre neutra de game.NEUTRAL (roxo claro) lavava a arte…
	# ver docs/notas/towers__tower_nodes.md#bloco-7
	node.modulate = base_modulate(cell)
	var target_level: int = core.state._tower_level(cell)
	# Torres "split" (arte de nível 2/3 numa cena à parte, ver
	# docs/notas/towers__tower_level_art.md#cabecalho) carregam/liberam sob
	# demanda; as demais (forge neutro, placeholders, e torres que só têm
	# Nivel1) continuam no caminho antigo — todos os níveis pré-instanciados,
	# só alternando .visible.
	# ver docs/notas/towers__tower_nodes.md#shown-node
	var outline_color: Color = game.BLUE if owner == "blue" else game.RED if owner == "red" else game.NEUTRAL
	if bool(node.get_meta("tower_skin_active", false)):
		var skin_shown_node := TowerLevelArt.ensure_skin_level(node, target_level, outline_color)
		if skin_shown_node != null:
			_reset_tower_shooter_idle(skin_shown_node, target_level)
	elif TowerLevelArt.is_split(str(node.scene_file_path)):
		var shown_node := TowerLevelArt.ensure_level(node, target_level, outline_color)
		if shown_node != null:
			_reset_tower_shooter_idle(shown_node, target_level)
	else:
		# Compara por NÓ, não por número de nível: com o Altar no nível 4 (virada 100, ver…
		# ver docs/notas/towers__tower_nodes.md#shown-node
		var shown_node := _tower_level_node_at(node, target_level)
		for level in range(1, 5):
			var level_node := _tower_level_node_at(node, level)
			if level_node == null:
				continue
			level_node.visible = level_node == shown_node
			# Nível que acabou de virar o visível (construção/evolução): coloca os
			# atiradores no idle DAQUELE nível — as cenas nascem com autoplay
			# "idle_down_lvl1" nos três, ver _reset_tower_shooter_idle.
			if level_node.visible and level_node is Node2D:
				_reset_tower_shooter_idle(level_node as Node2D, level)
	TowerLevelFXRef.sync_tower(node, target_level, owner)

	# Avental de chão (ver Torre_Orc_Especial.tscn, 2026-08-30): o usuário pintou um…
	# ver docs/notas/towers__tower_nodes.md#bloco-9


## O modulate CANÔNICO do corpo da torre: cinza de relíquia sem dono, branco no
## resto. Um lugar só porque quem mexe no modulate por cima (chamariz da
## captura, apagão, torre selada) precisa saber pra onde VOLTAR — e uma cópia
## guardada envelhece no instante em que a relíquia troca de dono.
## ver docs/notas/towers__tower_nodes.md#base-modulate
func base_modulate(cell: Vector2i) -> Color:
	var owner: String = str(game.towers.get(cell, ""))
	return RenderTowers.NEUTRAL_FLAG_GRAY if (owner == "neutral" and not game.captured_towers.has(cell)) else Color.WHITE


## Torre profanada: pisca de leve e dá uma pulsada leve de tamanho, pra o jogador…
## ver docs/notas/towers__tower_nodes.md#blackout-tower-tint
const BLACKOUT_TOWER_TINT := Color(0.34, 0.36, 0.48, 0.72)

func _update_disabled_tower_fx() -> void:
	# CHAMARIZ DA RELÍQUIA (2026-09-21) antes de tudo: o apagão e a torre
	# selada escrevem no mesmo modulate/escala e ganham dele no mesmo quadro.
	# ver scripts/towers/tower_capture_lure.gd
	if core.capture_lure != null:
		core.capture_lure.tick()
	# APAGÃO: desde o GERADOR (2026-09-03, ver blackout_shield.gd) o estado é POR TIME…
	# ver docs/notas/towers__tower_nodes.md#bloco-11
	for cell in _disabled_fx_towers.keys():
		if _blackout_dims(cell) or core.state._is_tower_disabled(cell):
			continue
		var node: Node2D = game.tower_nodes.get(cell)
		if node != null:
			# A cor vem do estado da torre; guardar o flash de impacto a deixava acesa.
			# ver docs/notas/towers__tower_nodes.md#base
			var base: Dictionary = _disabled_fx_towers[cell]
			node.modulate = base_modulate(cell)
			node.scale = base.get("scale", node.scale)
		_disabled_fx_towers.erase(cell)
	# 2a) Apagão: torre esmaecida, escala intocada (a arte não pulsa — o movimento do…
	# ver docs/notas/towers__tower_nodes.md#bloco-13
	for cell in game.towers.keys():
		if not _blackout_dims(cell):
			continue
		var blackout_node: Node2D = game.tower_nodes.get(cell)
		if blackout_node == null:
			continue
		if not _disabled_fx_towers.has(cell):
			_disabled_fx_towers[cell] = {"scale": blackout_node.scale}
		blackout_node.modulate = BLACKOUT_TOWER_TINT
	# 2b) Torres seladas agora: piscada + pulsada, sempre em cima da escala base.
	var t: float = game.animation_clock
	# ~1.4 Hz na piscada, alfa entre 0.62 e 1.0 (nada agressivo).
	var blink: float = 0.81 + 0.19 * sin(t * 9.0)
	# ~0.9 Hz na pulsada, escala entre 0.965 e 1.035.
	var pulse: float = 1.0 + 0.035 * sin(t * 5.6)
	for cell in game.disabled_towers.keys():
		# Apagada E selada ao mesmo tempo: o apagão ganha (era o que o `return`
		# do passo 2a garantia antes de ele virar por-time).
		if _blackout_dims(cell):
			continue
		var node: Node2D = game.tower_nodes.get(cell)
		if node == null:
			continue
		if not _disabled_fx_towers.has(cell):
			_disabled_fx_towers[cell] = {"scale": node.scale}
		var base_scale: Vector2 = _disabled_fx_towers[cell].get("scale", node.scale)
		node.modulate = Color(1.0, 1.0, 1.0, blink)
		node.scale = base_scale * pulse
	# Pisca do LEVEL UP por último: ganha do chamariz e do apagão.
	TowerLevelUpStage.sync_tower_blink(game)

## O apagão está apagando ESTA torre? (dono dela x quem religou o gerador —
## ver game.blackout_hits e blackout_shield.gd). Usada pelo esmaecimento e pelo
## X, que precisam concordar torre a torre.
func _blackout_dims(cell: Vector2i) -> bool:
	return game.blackout_hits(str(game.towers.get(cell, "neutral")))

## Nó de um nível de uma torre — é dentro dele que o usuário desenha, por nível, os…
## ver docs/notas/towers__tower_nodes.md#tower-level-node-at
func _tower_level_node_at(tower_node: Node2D, level: int) -> Node2D:
	if tower_node == null:
		return null
	var wrapped := tower_node.get_node_or_null("torre1/Nivel%d" % level) as Node2D
	if wrapped != null:
		return wrapped
	var direct := tower_node.get_node_or_null("Nivel%d" % level) as Node2D
	if direct != null:
		return direct
	# Forja neutra (torre_neutra_forja.tscn) pendura os níveis com nome
	# minúsculo direto na raiz: nivel1 / nivel2 / nivel3.
	var lower := tower_node.get_node_or_null("nivel%d" % level) as Node2D
	if lower != null:
		return lower
	# Nível sem arte própria: cai no maior nível que a cena TEM.
	# ver docs/notas/towers__tower_nodes.md#bloco-15
	for fallback_level in range(level - 1, 0, -1):
		var art := _tower_level_node_at(tower_node, fallback_level)
		if art != null:
			return art
	return null

## O nó do nível VISÍVEL agora (o que o jogador está vendo). Null quando a
## torre ainda não tem nó na árvore ou a cena não tem aquele nível.
func _tower_level_node(cell: Vector2i) -> Node2D:
	return _tower_level_node_at(game.tower_nodes.get(cell) as Node2D, core.state._tower_level(cell))

## Posição global de um nó filho da torre pelo NOME EXATO, procurado dentro do nível…
## ver docs/notas/towers__tower_nodes.md#vampire-marker-position
func _vampire_marker_position(cell: Vector2i, node_name: String) -> Vector2:
	var level_node := _tower_level_node(cell)
	if level_node == null:
		return game._cell_to_pos(cell)
	var marker := level_node.get_node_or_null(node_name) as Node2D
	return marker.global_position if marker != null else game._cell_to_pos(cell)

## Mesma ideia de _vampire_marker_position, mas pra marcador desenhado direto
## em "torre1" (fora de Nivel1/2/3) — usado pela "ENTRADA_CAVE" do orc, que
## não muda de posição/nível conforme a torre sobe (ver _orc_cave_fire).
func _tower_root_marker_position(cell: Vector2i, node_name: String) -> Vector2:
	var tower_node := game.tower_nodes.get(cell) as Node2D
	if tower_node == null:
		return game._cell_to_pos(cell)
	var marker := tower_node.get_node_or_null("torre1/%s" % node_name) as Node2D
	return marker.global_position if marker != null else game._cell_to_pos(cell)

## De quem é a vez de atirar nesta rajada, pras torres de dois atiradores (ver…
## ver docs/notas/towers__tower_nodes.md#tower-take-shooter
func _tower_take_shooter(cell: Vector2i) -> Dictionary:
	var level_node := _tower_level_node(cell)
	if level_node == null:
		return {}
	var available: Array[Dictionary] = []
	for pair in game.TOWER_SHOOTER_PAIRS:
		var marker := level_node.get_node_or_null(str(pair.marker)) as Node2D
		if marker == null:
			continue
		available.append({"marker": marker, "body": level_node.get_node_or_null(str(pair.body)) as Node2D})
	if available.is_empty():
		return {}
	var turn := int(game.tower_shooter_turn.get(cell, 0))
	game.tower_shooter_turn[cell] = turn + 1
	return available[turn % available.size()]

## Nome da animação "<ação>_<direção>_lvl<nível>" que existir no SpriteFrames do…
## ver docs/notas/towers__tower_nodes.md#tower-shooter-animation
func _tower_shooter_animation(sprite: AnimatedSprite2D, action: String, facing: String, level: int) -> String:
	var leveled := "%s_%s_lvl%d" % [action, facing, clampi(level, 1, 3)]
	if sprite.sprite_frames.has_animation(leveled):
		return leveled
	var plain := "%s_%s" % [action, facing]
	return plain if sprite.sprite_frames.has_animation(plain) else ""

## Toca o ataque do corpo que acabou de atirar, virado pro alvo, e deixa ele parado no…
## ver docs/notas/towers__tower_nodes.md#play-tower-shooter-attack
func _play_tower_shooter_attack(shooter: Dictionary, target_position: Vector2, level: int, cell: Vector2i = Vector2i(-1, -1)) -> void:
	var body := shooter.get("body") as Node2D
	if body == null:
		return
	var sprite := body.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if sprite == null or sprite.sprite_frames == null:
		return
	var to_target := target_position - body.global_position
	# Vertical ganha da horizontal (mesma regra de game.troop_system._troop_attack_facing pras
	# tropas): só é "up"/"down" quando o alvo está mais acima/abaixo do que
	# ao lado.
	var facing := "side"
	if absf(to_target.y) > absf(to_target.x):
		facing = "up" if to_target.y < 0.0 else "down"
	# A arte lateral do goblin nasce olhando pra ESQUERDA (é por isso que
	# game.troop_system._should_flip_side_sprite espelha justamente o time azul, que avança pra
	# direita), então só espelha quando o alvo está à direita.
	sprite.flip_h = facing == "side" and to_target.x > 0.0
	var attack := _tower_shooter_animation(sprite, "attack", facing, level)
	if attack.is_empty():
		return
	var idle := _tower_shooter_animation(sprite, "idle", facing, level)
	sprite.set_meta("tower_idle_animation", idle)
	sprite.set_meta("net_tower_anim_event_driven", true)
	if not sprite.has_meta("tower_idle_hooked"):
		sprite.set_meta("tower_idle_hooked", true)
		sprite.animation_finished.connect(_on_tower_shooter_animation_finished.bind(sprite))
	sprite.play(attack)
	# play() com a animação JÁ tocando continua de onde estava — dois tiros
	# seguidos na mesma direção pulariam a preparação da lançada. Volta pro
	# frame 0 sempre pra cada tiro ter o golpe inteiro.
	sprite.frame = 0
	if game.net_match != null and cell != Vector2i(-1, -1):
		var level_node := core._tower_level_node(cell)
		if level_node != null and game.net_match.is_host():
			game.net_match.record_tower_anim(
				cell, str(level_node.get_path_to(sprite)), attack, "", -1, 1.0, idle, sprite.flip_h
			)

## Registra o início de um ataque visual no cliente. O snapshot entrega só este
## evento; os quadros seguintes rodam localmente até o sprite voltar ao idle.
func _record_tower_attack_animation(cell: Vector2i, sprite: AnimatedSprite2D, anim: String, idle_anim: String = "default", speed_scale: float = 1.0) -> void:
	if sprite == null or not is_instance_valid(sprite) or game.net_match == null:
		return
	if not game.net_match.has_method("record_tower_anim"):
		return
	var level_node := core._tower_level_node(cell)
	if level_node == null:
		return
	game.net_match.record_tower_anim(
		cell, str(level_node.get_path_to(sprite)), anim, "", -1, speed_scale, idle_anim, sprite.flip_h
	)

func _on_tower_shooter_animation_finished(sprite: AnimatedSprite2D) -> void:
	if sprite == null or not is_instance_valid(sprite) or sprite.sprite_frames == null:
		return
	var idle := str(sprite.get_meta("tower_idle_animation", ""))
	if idle.is_empty() or not sprite.sprite_frames.has_animation(idle):
		return
	sprite.play(idle)

## Devolve todo corpo de atirador (ver game.TOWER_SHOOTER_PAIRS) de um nível pro idle…
## ver docs/notas/towers__tower_nodes.md#reset-tower-shooter-idle
func _reset_tower_shooter_idle(level_node: Node2D, level: int) -> void:
	for pair in game.TOWER_SHOOTER_PAIRS:
		var body := level_node.get_node_or_null(str(pair.body)) as Node2D
		if body == null:
			continue
		var sprite := body.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
		if sprite == null or sprite.sprite_frames == null:
			continue
		sprite.set_meta("net_tower_anim_event_driven", true)
		# _sync_tower_nodes roda para cada retrato online. Reaplicar idle a cada
		# retrato cortava o ataque logo depois de começar. Preserva qualquer idle
		# ou ataque válido do nível atual; só inicializa de novo em troca de nível
		# ou se a animação tiver parado.
		var level_suffix := "_lvl%d" % clampi(level, 1, 3)
		var current := str(sprite.animation)
		var keep_current := (
			sprite.is_playing()
			and current.ends_with(level_suffix)
			and (current.begins_with("idle_") or current.begins_with("attack_"))
		)
		if keep_current:
			continue
		var idle := _tower_shooter_animation(sprite, "idle", "down", level)
		if idle.is_empty():
			continue
		sprite.flip_h = false
		sprite.set_meta("tower_idle_animation", idle)
		sprite.play(idle)

## Soma a duração real dos frames [0, frame_index) da animação pra saber
## quando o golpe de verdade acontece, em vez de cravar um tempo fixo em
## segundos que desafinaria assim que o usuário mexesse na arte/velocidade.
func _sprite_frame_start_time(frames: SpriteFrames, animation: StringName, frame_index: int) -> float:
	var speed := frames.get_animation_speed(animation)
	if speed <= 0.0:
		return 0.0
	var elapsed := 0.0
	for index in mini(frame_index, frames.get_frame_count(animation)):
		elapsed += frames.get_frame_duration(animation, index) / speed
	return elapsed

## O nó de um marcador dentro do nível visível da torre, ou null se a cena
## não tem esse marcador neste nível (ver _vampire_marker_position, que
## devolve a posição e cai na célula quando não acha).
func _tower_marker_node(cell: Vector2i, node_name: String) -> Node2D:
	var level_node := _tower_level_node(cell)
	if level_node == null:
		return null
	return level_node.get_node_or_null(node_name) as Node2D
