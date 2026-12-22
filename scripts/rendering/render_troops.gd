extends RefCounted
class_name RenderTroops
## render_troops.gd — camada das TROPAS (quebra de match_renderer.gd,
## 2026-09-09). O corpo da tropa, a barra de vida (com lasca de dano, cura e
## escudo), os contadores de status, o número do pelotão e a morte — sprite de
## queda e o corpo caído que fica no rastro da marcha.
## ver docs/notas/rendering__render_troops.md#cabecalho
## A REVOADA do ULT (Velara virada em morcegos) esconde a barra dela (hero_ult_entry.hidden).
const UltEntry = preload("res://scripts/heroes/hero_ult_entry.gd")
var game: Node2D
var core: MatchRenderer

func _init(match_node: Node2D, renderer: MatchRenderer) -> void:
	game = match_node
	core = renderer

func _draw_troop(troop: Dictionary) -> void:
	# Sombra da torre marchando (TowerMarch): o corpo é a própria torre, nada
	# de avatar de reserva por baixo dela.
	if TowerMarch.is_walker(troop):
		return
	var color: Color = game.BLUE if troop.team == "blue" else game.RED
	var visual_offset: Vector2 = troop.get("visual_offset", Vector2.ZERO)
	var pos: Vector2 = Vector2(game.ORIGIN.x + troop.x * game.CELL, game.ORIGIN.y + game._troop_visual_row(troop) * game.CELL) + game.troop_system._group_formation_offset(troop) + visual_offset
	# Tipos com cena de verdade (game.troop_body_scene) já são posicionados e
	# animados por game._sync_troop_visuals a cada frame — aqui só falta a UI por
	# cima (barra de vida / contador ×N).
	var real_body_nodes: Array = troop.get("visual_nodes", [])
	# O HERÓI EM CAMPO (HeroLaneUnit) também tem visual_nodes vazio, e de
	# propósito — quem desenha ele é HeroLaneBody/RenderHeroes. Sem esta saída
	# ele caía no desenho na unha e virava um ESQUELETO (2026-09-22).
	# ver docs/notas/rendering__render_troops.md#heroi-em-campo
	if real_body_nodes.is_empty() and not HeroLaneUnit.is_unit(troop):
		var animation := "run" if str(troop.get("variant_animation_mode", "")) == "run_attack" else "walk"
		var started := float(troop.get("walk_started", 0.0))
		var facing := "side"
		if game.troop_system._troop_is_attacking(troop):
			animation = str(troop.get("variant_animation_mode", "attack"))
			started = float(troop.get("attack_started", game.animation_clock))
			facing = str(troop.get("attack_facing", "side"))
		elif game.troop_system._troop_is_blocked(troop):
			animation = "idle"
			started = 0.0
		# Tipos sem sprite próprio emprestam a arte de outro tipo (render_as);
		# "tint" só existe pra diferenciá-los na tela até a arte de verdade
		# entrar. Sem tingir de azul/vermelho por time aqui.
		var draw_color := Color.WHITE
		var placeholder_tint = game.troop_system._troop_stats(troop).get("tint")
		if placeholder_tint != null:
			draw_color = draw_color.lerp(placeholder_tint, 0.55)
		# MATERIALIZANDO (ver troop_entry_fade.gd) — o mesmo que
		# troop_visuals faz com o corpo de cena de verdade, aqui pro tipo que
		# ainda desenha por spritesheet.
		draw_color.a *= TroopEntryFade.alpha(game, troop)
		core.prims._draw_character_frame(
			str(troop.type),
			animation,
			facing,
			pos + Vector2(0, -6),
			game.TROOP_DRAW_SIZE,
			started,
			draw_color,
			game.troop_system._should_flip_side_sprite(str(troop.type), str(troop.team)),
			game.troop_system._troop_frame(troop, animation)
		)
	# A barra de vida NÃO sai daqui: o _draw() do tabuleiro tem z -1 e a barra ficava…
	# ver docs/notas/rendering__render_troops.md#status-pos
	var status_pos: Vector2 = pos - visual_offset
	# Os ícones de buff/debuff da tropa saíram do tabuleiro em 2026-09-01 (viraram faixa…
	# ver docs/notas/rendering__render_troops.md#bloco-4

## Maior grupo que ainda cabe inteiro na tela em sprites — acima disso o ×N
## aparece. Bate com Visuals.MAX_VISIBLE_MEMBERS_WIDE de propósito.
## Move/anima os nós reais instanciados de game.troop_body_scene() — chamado uma vez…
## ver docs/notas/rendering__render_troops.md#bloco-5

## Tempo (s) que a "lasca" amarela leva pra descer até a vida real depois de um
## hit — é o que deixa o dano legível em vez de a barra só pular de valor.
const HP_CHIP_TIME := 0.35
const HP_CHIP_COLOR := Color("f4d35e")
const HP_BAR_BG := Color("251e2c")
## Espelho da lasca amarela, pro lado da CURA: o pedaço de vida que voltou acende
## VERDE por cima da barra e some.
const HP_HEAL_TIME := 0.5
const HP_HEAL_COLOR := Color("5fd97a")
## Tira do Escudo de Pedra no começo da barra de vida.
const HP_SHIELD_COLOR := Color("6ec2ff")
## Tracinho a cada HP_BAR_SEGMENT de HP REAL na barra da unidade grande, pra dar
## pra contar o estrago de relance. O teto de divisores sobe com o nível
## (2 + nível*4 -> 6 / 10 / 14).
const HP_BAR_SEGMENT := 5

## Chamado pela camada troop_hp_bar_layer.gd (z 8), não pelo _draw() do
## tabuleiro. Repete o cálculo de `pos` de _draw_troop SEM o jitter de
## visual_offset (mesmo motivo do status_pos).
func _draw_all_troop_health_bars(canvas: CanvasItem) -> void:
	for troop in game.troops:
		if bool(game.troop_system._troop_stats(troop).get("hide_health_bar", false)):
			continue
		if not _troop_health_bar_allowed(troop):
			continue
		if not TroopEntryFade.fully_in(game, troop):
			continue
		if troop.has(UltEntry.KEY_AT) and UltEntry.hidden(troop, float(game.animation_clock)):
			continue
		var color: Color = game.BLUE if troop.team == "blue" else game.RED
		var pos: Vector2 = Vector2(game.ORIGIN.x + troop.x * game.CELL, game.ORIGIN.y + game._troop_visual_row(troop) * game.CELL) + game.troop_system._group_formation_offset(troop)
		_draw_troop_health_bar(pos, troop, color, canvas)

## Com muita tropa nv1/nv2 na tela as barrinhas viravam poluição.
## ver docs/notas/rendering__render_troops.md#troop-health-bar-allowed
func _troop_health_bar_allowed(troop: Dictionary) -> bool:
	var slot: String = game.troop_system._troop_slot_of_type(str(troop.type))
	# Torre marchando: a vida dela é a aposta inteira, sempre à mostra.
	if slot == "especial" or TowerMarch.is_walker(troop):
		return true
	var level: int = clampi(int(troop.get("visual_level", 1)), 1, 3)
	if level >= 3:
		return true
	if Input.is_key_pressed(KEY_ALT) or Input.is_key_pressed(KEY_META):
		return true
	if level == 2:
		return HealthBarSettings.show_level2
	return HealthBarSettings.show_level1

func _draw_troop_health_bar(pos: Vector2, troop: Dictionary, color: Color, canvas: CanvasItem = null) -> void:
	var target: CanvasItem = canvas if canvas != null else game
	var max_hp: int = maxi(game.troop_system._group_max_hp(troop), 1)
	var real_ratio: float = clampf(float(game.troop_system._group_total_hp(troop)) / float(max_hp), 0.0, 1.0)

	# Barra fantasma: estado guardado no PRÓPRIO dicionário da tropa, criado na
	# 1ª vez que ela é desenhada — não mexe em quem instancia a tropa.
	var prev_real: float = float(troop.get("hp_bar_real", real_ratio))
	if real_ratio < prev_real - 0.0001:
		# tomou dano: barra real cai na hora, a lasca parte de onde ela estava
		troop["hp_bar_from"] = float(troop.get("hp_bar_display", prev_real))
		troop["hp_bar_chip_at"] = game.animation_clock
	elif real_ratio > prev_real + 0.0001:
		troop["hp_bar_from"] = real_ratio # curou: sobe seco, sem lasca
		troop["hp_bar_chip_at"] = -999.0
		# ...e acende a faixa verde no pedaço que voltou (parte de onde a barra
		# REAL estava, não do display, que pode estar com lasca de dano).
		troop["hp_bar_heal_from"] = prev_real
		troop["hp_bar_heal_at"] = game.animation_clock
	troop["hp_bar_real"] = real_ratio

	var chip_from: float = float(troop.get("hp_bar_from", real_ratio))
	var chip_at: float = float(troop.get("hp_bar_chip_at", -999.0))
	var t: float = clampf((float(game.animation_clock) - chip_at) / HP_CHIP_TIME, 0.0, 1.0)
	var display: float = maxf(lerpf(chip_from, real_ratio, 1.0 - pow(1.0 - t, 3.0)), real_ratio)
	troop["hp_bar_display"] = display

	var heal_from: float = float(troop.get("hp_bar_heal_from", real_ratio))
	var heal_at: float = float(troop.get("hp_bar_heal_at", -999.0))
	var heal_t: float = clampf((float(game.animation_clock) - heal_at) / HP_HEAL_TIME, 0.0, 1.0)
	var healing: bool = heal_t < 1.0 and real_ratio > heal_from + 0.001

	# Unidade grande (slot "especial" ou gigante tipo Gnoll de Pedra): barra mais
	# larga, mais grossa, mais alta, com moldura dourada e tracinhos.
	var slot: String = game.troop_system._troop_slot_of_type(str(troop.type))
	var giant: float = float(TroopVisuals.GIANT_BODY_SCALE.get(str(troop.type), 1.0))
	# "hp_bar_especial" (2026-09-19, pedido do usuário): esta unidade usa a barra
	# da tropa ESPECIAL mesmo não sendo uma — larga, grossa, com moldura dourada
	# e tracinhos. É o HERÓI EM CAMPO (HeroLaneUnit), que entra com o tipo da
	# PORRADA do exército e por isso cairia na barrinha de 20px da tropa comum.
	var especial_bar: bool = slot == "especial" or bool(troop.get("hp_bar_especial", false))
	var big: bool = especial_bar or giant > 1.0

	# Tropa comum some com a barra quando está cheia E a lasca já assentou. A
	# grande fica sempre.
	if not big and real_ratio >= 0.999 and display <= real_ratio + 0.001 and not healing:
		return

	var level: int = clampi(int(troop.get("visual_level", 1)), 1, 3)
	# Especial alarga +7px por nível — mais vida, barra maior.
	var especial_width: float = 34.0 + float(level - 1) * 7.0
	var width: float = (especial_width if especial_bar else 20.0) * giant
	var height: float = 5.0 if big else 3.0
	# "hp_bar_lift_px" (2026-09-18): sobe a barra desta unidade específica. Nasceu
	# pro HERÓI EM CAMPO (HeroLaneUnit) — o sprite dele é muito mais alto que o
	# de uma tropa e a barra caía na cara. Ausente em toda tropa comum, que
	# continua nos 24/34px de sempre.
	var lift: float = float(troop.get("hp_bar_lift_px", 0.0))
	# Por tipo e nível, do troop_registry (arte que cresce no nível: Líder N2/N3).
	var lift_by_level: Array = game.troop_system._troop_stats(troop).get("hp_bar_lift_by_level", [])
	if level <= lift_by_level.size():
		lift += float(lift_by_level[level - 1])
	var top: float = pos.y - (34.0 if big else 24.0) * maxf(giant, 1.0) - lift
	var left: float = pos.x - width / 2.0

	target.draw_rect(Rect2(Vector2(left - 1.0, top - 1.0), Vector2(width + 2.0, height + 2.0)), HP_BAR_BG, true)
	if display > real_ratio + 0.001:
		target.draw_rect(Rect2(Vector2(left, top), Vector2(width * display, height)), HP_CHIP_COLOR, true)
	target.draw_rect(Rect2(Vector2(left, top), Vector2(width * real_ratio, height)), color, true)
	# Escudo de Pedra ("stone_shield_level" em troop_registry.gd): tira azul no
	# COMEÇO da barra enquanto houver carga de "shield". Largura fixa (não escala
	# com a vida): é "1 golpe absorvido", não uma fração de HP.
	var shield_stacks := 0
	for buff in troop.get("buffs", []):
		if str(buff.get("icon", "")) == "shield":
			shield_stacks = int(buff.get("stacks", 0))
			break
	if shield_stacks > 0:
		var shield_w: float = minf(width * 0.28, 7.0) * maxf(giant, 1.0) * float(shield_stacks)
		target.draw_rect(Rect2(Vector2(left, top), Vector2(minf(shield_w, width), height)), HP_SHIELD_COLOR, true)
	# Faixa verde da cura por cima do trecho recém-recuperado, sumindo em alpha.
	if healing:
		var heal_col := HP_HEAL_COLOR
		heal_col.a *= 1.0 - heal_t
		target.draw_rect(Rect2(Vector2(left + width * heal_from, top), Vector2(width * (real_ratio - heal_from), height)), heal_col, true)

	if big:
		target.draw_rect(Rect2(Vector2(left, top), Vector2(width, height)), HP_CHIP_COLOR, false, 1.0)
		# max_hp é o valor INTERNO (x TroopCombat.DAMAGE_SCALE) — os tracinhos são
		# a cada HP_BAR_SEGMENT de HP REAL. O teto de divisores sobe com o nível;
		# se passar do teto, o bloco cresce em passos de 5 pra não virar parede.
		var real_max: int = maxi(roundi(float(max_hp) / float(TroopCombat.DAMAGE_SCALE)), 1)
		var tick_cap: int = 2 + level * 4
		var chunk: int = HP_BAR_SEGMENT * maxi(1, ceili(float(real_max) / float(HP_BAR_SEGMENT * (tick_cap + 1))))
		var mark := chunk
		while mark < real_max:
			var x: float = left + width * (float(mark) / float(real_max))
			target.draw_line(Vector2(x, top), Vector2(x, top + height), HP_BAR_BG, 1.0)
			mark += chunk
	# Herói em campo: selo com o número do nível à esquerda da barra.
	if troop.has(HeroLaneUnit.KEY_TEAM) and game.hero_lane_unit != null:
		HeroLevelBadge.draw(target, Vector2(left - 1.0, top + height / 2.0), int(troop.get("visual_level", 1)), game.hero_lane_unit.tuning, HP_CHIP_COLOR, HP_BAR_BG)

## Largura do bloco `[ícone] N` mais largo entre as fileiras de game.status da
## tropa. Todas usam o mesmo X de ícone pra ficarem alinhadas, então quem
## posiciona o conjunto raciocina pela fileira mais larga.
func _widest_status_counter(troop: Dictionary) -> float:
	var widest: float = core.prims._icon_count_width(game.troop_system._group_count(troop)) if game.troop_system._group_count(troop) > 1 else game.STATUS_ICON_SIZE
	for buff in troop.get("buffs", []):
		# Mesma lista de exceções de _draw_troop_buff_icons: buff que não vira
		# pílula não pode reservar largura aqui.
		var icon_name := str(buff.get("icon", ""))
		if icon_name == "shield" or icon_name == TroopCombat.BURN_STATUS or icon_name == TroopCombat.FURY_STATUS:
			continue
		var stacks := int(buff.get("stacks", 0))
		if stacks > 0:
			widest = maxf(widest, core.prims._icon_count_width(stacks))
	return widest

## Posição de referência (retaguarda da unidade) compartilhada pelo selo de
## contagem e pela fileira de ícones de buff. O X devolvido é onde o ÍCONE fica
## centrado; o número cresce a partir dele pra direita.
func _troop_status_anchor(pos: Vector2, troop: Dictionary) -> Vector2:
	var y := pos.y + 7.0
	var inner_gap := 11.5 # respiro entre a unidade e a borda do bloco
	if troop.team != "blue":
		return Vector2(pos.x + inner_gap + game.STATUS_ICON_SIZE / 2.0, y)
	# Espelhado no azul: o conjunto fica à ESQUERDA da unidade, mas o número
	# continua crescendo pra direita — então o X do ícone recua a largura do
	# bloco inteiro, senão o número avança por cima da unidade.
	return Vector2(pos.x - inner_gap - _widest_status_counter(troop) + game.STATUS_ICON_SIZE / 2.0, y)


## Ícones de buff/debuff da tropa SAÍRAM DAQUI (2026-09-01) e a faixa de rodapé
## que os herdou foi removida em 2026-09-08. Ver
## scripts/ui/_backup/troop_status_strip_2026-09-08.gd.txt.

func _draw_fallen_troop(fallen: Dictionary, canvas: CanvasItem = null) -> void:
	var color: Color = game.BLUE if fallen.team == "blue" else game.RED
	var pos: Vector2 = Vector2(game.ORIGIN.x + float(fallen.x) * game.CELL, game.ORIGIN.y + game._troop_visual_row(fallen) * game.CELL) + game.troop_system._group_formation_offset(fallen)
	# Tremor pré-revive dos Ossos Amaldiçoados (SkeletonReanimate.try_reanimate):
	# o corpinho morto sacode, com a amplitude subindo até a hora de reerguer — o
	# sinal de que uma skill está acontecendo ali.
	var shake_until := float(fallen.get("reanim_shake_until", 0.0))
	if shake_until > game.animation_clock:
		var shake_start := float(fallen.get("reanim_shake_started", shake_until))
		var span := maxf(shake_until - shake_start, 0.001)
		var ramp := clampf((game.animation_clock - shake_start) / span, 0.0, 1.0)
		var amp: float = SkeletonReanimate.TUNING.shake_amplitude * ramp
		pos.x += sin(game.animation_clock * SkeletonReanimate.TUNING.shake_frequency) * amp
	_draw_troop_death_sprite(
		str(fallen.type),
		str(fallen.facing),
		int(fallen.get("visual_level", 1)),
		pos + Vector2(0, -6),
		float(fallen.started),
		Color.WHITE.lerp(color, 0.48),
		str(fallen.team),
		canvas
	)

## Corpo caído (TroopMovement._queue_troop_death): o nó de cena já foi liberado…
## ver docs/notas/rendering__render_troops.md#draw-troop-death-sprite
func _draw_troop_death_sprite(character_type: String, facing: String, visual_level: int, center: Vector2, started: float, color: Color, team: String, canvas: CanvasItem = null) -> void:
	var frames := _troop_death_sprite_frames(character_type)
	if frames == null:
		# Sem cena pro tipo (não deveria acontecer) — cai no caminho antigo
		# (atlas fixo), melhor um esqueleto do que nada desenhado.
		core.prims._draw_character_frame(character_type, "death", facing, center, game.TROOP_DRAW_SIZE, started, color, game.troop_system._should_flip_side_sprite(character_type, team), -1, false, canvas)
		return
	var wanted := _troop_death_animation_name(frames, facing, visual_level)
	if wanted == "":
		return
	var frame_count := frames.get_frame_count(wanted)
	if frame_count <= 0:
		return
	# Morte não faz loop: trava no último frame em vez de repetir do zero.
	var elapsed_frames := int(floor((game.animation_clock - started) * game.SPRITE_FPS))
	var frame_index: int = mini(elapsed_frames, frame_count - 1)
	var texture := frames.get_frame_texture(wanted, frame_index)
	if texture == null:
		return
	var target: CanvasItem = canvas if canvas != null else game
	var size: Vector2 = texture.get_size() * game.TROOP_VISUAL_SCALE
	if facing == "side" and game.troop_system._should_flip_side_sprite(character_type, team):
		target.draw_set_transform(center, 0.0, Vector2(-1.0, 1.0))
		target.draw_texture_rect(texture, Rect2(-size * 0.5, size), false, color)
		target.draw_set_transform(Vector2.ZERO)
		return
	target.draw_texture_rect(texture, Rect2(center - size * 0.5, size), false, color)

## Nome da animação de morte igual ao que TroopVisuals._update_troop_visual_node monta…
## ver docs/notas/rendering__render_troops.md#troop-death-animation-name
func _troop_death_animation_name(frames: SpriteFrames, facing: String, visual_level: int) -> String:
	var base := "death_%s" % facing
	var leveled := "%s_lvl%d" % [base, visual_level]
	if frames.has_animation(leveled):
		return leveled
	if frames.has_animation(base):
		return base
	if frames.has_animation("default"):
		return "default"
	var names := frames.get_animation_names()
	return names[0] if names.size() > 0 else ""

var _troop_death_sprite_frames_cache: Dictionary = {}

## SpriteFrames da cena do tipo, extraído UMA VEZ (instancia, pega o recurso,
## libera o nó) e cacheado — evita reinstanciar a cena a cada quadro só pra ler
## o desenho de um corpo parado.
func _troop_death_sprite_frames(character_type: String) -> SpriteFrames:
	if _troop_death_sprite_frames_cache.has(character_type):
		return _troop_death_sprite_frames_cache[character_type]
	var scene: PackedScene = game.troop_body_scene(character_type)
	var frames: SpriteFrames = null
	if scene != null:
		var temp := scene.instantiate()
		var sprite := temp.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
		if sprite != null:
			frames = sprite.sprite_frames
		temp.queue_free()
	_troop_death_sprite_frames_cache[character_type] = frames
	return frames
