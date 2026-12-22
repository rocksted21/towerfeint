extends RefCounted
class_name VictoryHeroStage
## victory_hero_stage.gd — o CAMPEÃO comemorando no alto da tela de fim de
## partida: o herói vencedor tocando a pose de vitória, com o nome dele
## embaixo, enquanto o hino dele toma a trilha (ver
## scripts/ui/victory_anthem.gd — os dois são disparados do mesmo lugar,
## MatchUI._show_game_over_screen).
## ver docs/notas/ui__victory_hero_stage.md#cabecalho

const HeroAvatarArt := preload("res://scripts/data/hero_avatar_art.gd")
## visual_theme.gd não tem class_name (é dado puro) — chega-se nele por
## preload, igual o resto do projeto faz.
const VisualTheme = preload("res://scripts/data/visual_theme.gd")

## ─── POR QUE O HERÓI TRANSBORDA O PAINEL ─── Primeira tentativa (2026-09-04): o…
## ver docs/notas/ui__victory_hero_stage.md#hero-box
const HERO_BOX := 96.0
## Quanto do herói conta como altura na pilha do painel. O resto
## (HERO_BOX - FOOTPRINT) vaza pra cima. Não pode crescer muito: o que vaza
## também tem que caber entre a borda do painel e o topo da TELA.
const FOOTPRINT := 28.0
const NAME_FONT_SIZE := 14
## Separação que o VBox do painel passa a usar quando o campeão está na tela.
## ver docs/notas/ui__victory_hero_stage.md#panel-separation-with-hero
const PANEL_SEPARATION_WITH_HERO := 11

## ─── A ENTRADA (2026-09-04) ─── Pedido do usuário: "fazer literalmente o herói…
## ver docs/notas/ui__victory_hero_stage.md#entrance-distance
const ENTRANCE_DISTANCE := 380.0
## Quanto tempo a caminhada leva. Linear de propósito: andar é ritmo constante,
## qualquer ease faz o boneco patinar no fim.
const ENTRANCE_WALK_TIME := 1.5
## O nome do campeão só aparece quando ele CHEGA — antes disso a placa estaria
## anunciando alguém que ainda está a meio caminho.
const NAME_FADE_TIME := 0.35

## Devolve o bloco pronto pro VBox do painel, ou `null` quando não há campeão
## (empate) ou quando o herói vencedor não tem arte própria — nesses casos a
## tela de fim continua exatamente como era antes, sem buraco nenhum.
static func build(blue_won: bool, is_draw: bool) -> Control:
	if is_draw:
		return null
	# MatchConfig.player_hero é o AZUL e ai_hero é o VERMELHO nos dois
	# aparelhos do online (os dois campos viajam iguais no serialize), então
	# `blue_won` basta pra achar o campeão — mesma conta de VictoryAnthem.
	var hero_id := str(MatchConfig.player_hero) if blue_won else str(MatchConfig.ai_hero)
	var art: Dictionary = HeroAvatarArt.HERO_AVATAR_ART.get(hero_id, {})
	if art.is_empty():
		return null

	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 4)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Control cru (não um CenterContainer): container POSICIONA o filho, e aqui
	# o filho tem que ficar exatamente onde as âncoras mandam, metade dele pra
	# fora. O que a pilha enxerga é só esta caixa de FOOTPRINT de altura.
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(HERO_BOX, FOOTPRINT)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var preview := HeroSpritePreview.new()
	preview.hero_id = hero_id
	preview.facing = "side"
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Centralizado em X pela âncora (a largura do painel só existe depois do
	# layout, então nada de número fixo aqui) e puxado pra CIMA em Y: a base do
	# sprite pousa no rodapé da caixa, a cabeça sai pra fora do painel.
	preview.anchor_left = 0.5
	preview.anchor_right = 0.5
	preview.offset_top = -(HERO_BOX - FOOTPRINT)
	preview.offset_bottom = FOOTPRINT
	holder.add_child(preview)
	column.add_child(holder)

	var name_label := Label.new()
	name_label.text = HeroAnthems.hero_name_of(hero_id)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Fonte do TÍTULO do jogo (Press Start 2P), a mesma que a placa do herói no
	# tabuleiro passou a usar em 2026-09-04 — o nome do campeão aqui e o nome
	# em cima da cabeça dele lá são a mesma coisa, têm que ler igual.
	name_label.add_theme_font_override("font", GameLogo.pixel_font())
	name_label.add_theme_font_size_override("font_size", NAME_FONT_SIZE)
	name_label.add_theme_color_override("font_color", VisualTheme.BLUE if blue_won else VisualTheme.RED)
	name_label.add_theme_constant_override("outline_size", 6)
	name_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	name_label.modulate.a = 0.0
	column.add_child(name_label)

	# A caminhada só pode começar DEPOIS que o nó estiver na árvore (create_tween exige…
	# ver docs/notas/ui__victory_hero_stage.md#pose
	var pose := "victory" if art.has("victory") else "idle"
	preview.ready.connect(_start_entrance.bind(preview, name_label, blue_won, pose))
	return column

## Põe o campeão lá fora e o faz marchar até o lugar dele em cima do painel.
## `blue_won` decide o lado de onde ele entra.
static func _start_entrance(preview: HeroSpritePreview, name_label: Label, blue_won: bool, pose: String) -> void:
	var from_x: float = -ENTRANCE_DISTANCE if blue_won else ENTRANCE_DISTANCE
	# A arte base dos heróis olha pra ESQUERDA sem espelhar (ver…
	# ver docs/notas/ui__victory_hero_stage.md#bloco-6
	preview.flip_h = blue_won
	preview.facing = "side"
	preview.play("walk", true)
	_place(from_x, preview)

	var walk := preview.create_tween()
	# O SPEED2X mexe em Engine.time_scale — sem isto a entrada do campeão
	# duraria metade num jogo acelerado.
	walk.set_ignore_time_scale(true)
	walk.set_trans(Tween.TRANS_LINEAR)
	walk.tween_method(_place.bind(preview), from_x, 0.0, ENTRANCE_WALK_TIME)
	walk.tween_callback(_arrive.bind(preview, name_label, pose))

## Chegou: vira de frente, desfaz o espelho da marcha e começa a dançar; o
## nome entra junto, em fade.
static func _arrive(preview: HeroSpritePreview, name_label: Label, pose: String) -> void:
	if not is_instance_valid(preview):
		return
	preview.facing = "down"
	preview.flip_h = false
	preview.play(pose, true)
	if is_instance_valid(name_label):
		var fade := name_label.create_tween()
		fade.set_ignore_time_scale(true)
		fade.tween_property(name_label, "modulate:a", 1.0, NAME_FADE_TIME)

## Move o retrato em X mantendo a largura — as duas âncoras estão em 0.5, então
## os dois offsets andam juntos (mexer só num deles esticaria o herói).
static func _place(x: float, preview: HeroSpritePreview) -> void:
	if not is_instance_valid(preview):
		return
	preview.offset_left = x - HERO_BOX * 0.5
	preview.offset_right = x + HERO_BOX * 0.5
