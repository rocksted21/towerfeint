extends RefCounted
class_name CodexTabs
## codex_tabs.gd — o CONTEÚDO de cada aba do codex. Uma função por eixo, cada
## uma devolvendo a lista de cartões (ver MetaCard) daquela aba.
## ver docs/notas/ui__codex__codex_tabs.md#cabecalho

## O POOL do turno zero é lido direto do .tres (o mesmo que o TurnZeroSystem
## usa) pra a aba de EVENTOS nunca listar coisa diferente do que sai no
## sorteio — face nova no Inspector aparece aqui sem código novo.
const TURN_ZERO_POOL: TurnZeroPool = preload("res://tuning/turn_zero_pool.tres")

## ─────────────────────────── TORRES ─────────────────────────── Todas as variantes…
## ver docs/notas/ui__codex__codex_tabs.md#towers
static func towers(into: VBoxContainer) -> void:
	for slot in ProgressionCatalog.archetype_slots():
		var slot_id := str(slot)
		into.add_child(MetaCard.header(
			ProgressionCatalog.archetype_label(slot_id),
			"%d construções" % Progression.builds_of(slot_id)))
		var grid := MetaCard.grid(1)
		into.add_child(grid)
		for key in ProgressionCatalog.variant_keys(slot_id):
			var variant_key := str(key)
			var unlocked := Progression.variant_unlocked(slot_id, variant_key)
			var goal: Dictionary = Progression.variant_goal(slot_id, variant_key)
			grid.add_child(MetaCard.build({
				"title": ProgressionCatalog.variant_label(slot_id, variant_key) if unlocked else "???",
				"body": ProgressionCatalog.variant_desc(slot_id, variant_key) if unlocked else str(goal.get("text", "")),
				"icon_path": ProgressionCatalog.variant_icon_path(slot_id, variant_key),
				"unlocked": unlocked,
				"have": int(goal.get("have", 0)),
				"need": int(goal.get("need", 0)),
				"tint": UIKit.TINT_IDLE,
			}))

## ─────────────────────────── ULTIMATES ───────────────────────────
## Por herói, na cor de assinatura dele (a mesma da faixa do golpe dentro da
## partida, ver HeroUltimates.COLORS).
static func ultimates(into: VBoxContainer) -> void:
	for hero in MatchConfig.HERO_IDS:
		var hero_id := str(hero)
		var tint: Color = HeroUltimates.color_for(hero_id)
		into.add_child(MetaCard.header(
			ProgressionCatalog.hero_label(hero_id),
			"%d vitórias" % Progression.wins_of(hero_id)))
		var grid := MetaCard.grid(1)
		into.add_child(grid)
		var entries: Array = HeroUltimates.entries(hero_id)
		for i in entries.size():
			var unlocked := Progression.ultimate_unlocked(hero_id, i)
			var goal: Dictionary = Progression.ultimate_goal(hero_id, i)
			grid.add_child(MetaCard.build({
				"title": HeroUltimates.name_for(hero_id, i) if unlocked else "???",
				"body": HeroUltimates.desc_for(hero_id, i) if unlocked else str(goal.get("text", "")),
				"icon_path": UltimateLoadoutRow.UNLOCKED_ICON,
				"icon_tint": tint,
				"unlocked": unlocked,
				"have": int(goal.get("have", 0)),
				"need": int(goal.get("need", 0)),
				"tint": tint,
				"badge": "EM USO" if unlocked and Progression.selected_ultimate_index(hero_id) == i else "",
			}))
		# Herói que ainda não tem a 2ª receita escrita ganha a mesma promessa
		# que aparece na tela de herói — ver UltimateLoadoutRow.
		if Progression.tuning.show_upcoming_ultimate_slot and entries.size() > 0 and Progression.ultimate_unlocked(hero_id, entries.size() - 1):
			var next_goal: Dictionary = Progression.ultimate_goal(hero_id, entries.size())
			if int(next_goal.get("need", 0)) > 0:
				grid.add_child(MetaCard.build({
					"title": "???",
					"body": str(next_goal.get("text", "")),
					"unlocked": false,
					"have": int(next_goal.get("have", 0)),
					"need": int(next_goal.get("need", 0)),
				}))

## ────────────────────────── PROVOCAÇÕES ────────────────────────── Aqui o cartão não…
## ver docs/notas/ui__codex__codex_tabs.md#emotes
static func emotes(into: VBoxContainer, on_changed: Callable) -> void:
	var equipped: PackedStringArray = Progression.equipped_emotes()
	into.add_child(MetaCard.header(
		"EQUIPADAS (%d/%d)" % [equipped.size(), Progression.emote_slots()],
		"toque para equipar ou tirar"))
	var grid := MetaCard.grid(1)
	into.add_child(grid)
	for id in EmoteCatalog.ids():
		var emote_id := str(id)
		var unlocked := Progression.emote_unlocked(emote_id)
		var goal: Dictionary = Progression.emote_goal(emote_id)
		var is_equipped := equipped.has(emote_id)
		grid.add_child(MetaCard.build({
			"title": EmoteCatalog.text_of(emote_id) if unlocked else "???",
			"body": "" if unlocked else str(goal.get("text", "")),
			# Provocação não tem arte própria (o texto É a arte, montado glifo
			# a glifo — ver PixelWordFont). O cartão fica sem ícone e o nome
			# ocupa a linha inteira.
			"icon_path": "",
			"unlocked": unlocked,
			"have": int(goal.get("have", 0)),
			"need": int(goal.get("need", 0)),
			"tint": EmoteCatalog.color_of(emote_id),
			"badge": "EQUIPADA" if is_equipped else "",
			"on_pressed": on_changed.bind(emote_id),
		}))

## Alterna um emote no leque. Cheio, o mais ANTIGO sai pra o novo entrar —
## assim tocar num emote sempre faz alguma coisa, sem obrigar o jogador a
## tirar um antes de pôr o outro.
static func toggle_equipped(emote_id: String) -> void:
	var equipped: PackedStringArray = Progression.equipped_emotes()
	if equipped.has(emote_id):
		var kept := PackedStringArray()
		for id in equipped:
			if str(id) != emote_id:
				kept.append(str(id))
		Progression.set_equipped_emotes(kept)
		return
	var next := PackedStringArray()
	var drop := 1 if equipped.size() >= Progression.emote_slots() else 0
	for i in equipped.size():
		if i >= drop:
			next.append(str(equipped[i]))
	next.append(emote_id)
	Progression.set_equipped_emotes(next)

## As PEÇAS COMUNS (cabeçalho de seção, grade, cartão) saíram daqui em
## 2026-09-03 e viraram MetaCard: a janela de LOADOUT tinha a própria cópia
## delas e as duas telas foram divergindo — ver o cabeçalho de meta_card.gd.

## ─────────────────────────── EVENTOS ─────────────────────────── O EIXO TRAVADO POR…
## ver docs/notas/ui__codex__codex_tabs.md#events
static func events(into: VBoxContainer) -> void:
	var unlocked := Progression.events_unlocked()
	var goal: Dictionary = Progression.event_goal()
	into.add_child(MetaCard.header(
		"EVENTO DA RUN",
		"sorteado na abertura" if unlocked else str(goal.get("text", ""))))
	var grid := MetaCard.grid(1)
	into.add_child(grid)
	for entry in TURN_ZERO_POOL.events:
		if entry == null or not bool(entry.get("enabled")) or str(entry.get("id")) == "":
			continue
		grid.add_child(MetaCard.build({
			"title": str(entry.get("label")) if unlocked else "???",
			"body": str(entry.get("rule")).capitalize() if unlocked else str(goal.get("text", "")),
			"icon_path": str(entry.get("icon_path")),
			"unlocked": unlocked,
			"have": int(goal.get("have", 0)),
			"need": int(goal.get("need", 0)),
			"tint": UIKit.TINT_GOLD,
		}))
