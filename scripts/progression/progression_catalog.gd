extends RefCounted
class_name ProgressionCatalog
## progression_catalog.gd — a PONTE entre a metaprogressão e os dados do jogo.
## Só funções estáticas: dado um arquétipo devolve as variantes em ordem, dado
## um herói devolve os ultimates dele, e monta/lê o `unlock_id` que identifica
## cada coisa desbloqueável.
## ver docs/notas/progression__progression_catalog.md#cabecalho
const TowerStats := preload("res://scripts/data/tower_stats.gd")
const TowerScenes := preload("res://scripts/data/tower_scenes.gd")

const KIND_VARIANT := "variante"
const KIND_ULTIMATE := "ultimate"
const KIND_EMOTE := "emote"
const KIND_ANTHEM := "hino"
## Eixo com um alvo só (o jogo tem UM sorteio de abertura), então o id é fixo —
## ver Progression.events_unlocked.
const KIND_EVENT := "evento"
## HERÓI TRANCADO (2026-09-09) — a regra mora em
## scripts/progression/hero_unlocks.gd; aqui só o rótulo e o "onde".
const KIND_HERO := HeroUnlocks.KIND

static func variant_unlock_id(slot: String, key: String) -> String:
	return "%s:%s:%s" % [KIND_VARIANT, slot, key]

static func ultimate_unlock_id(hero_id: String, index: int) -> String:
	return "%s:%s:%d" % [KIND_ULTIMATE, hero_id, index]

static func emote_unlock_id(emote_id: String) -> String:
	return "%s:%s" % [KIND_EMOTE, emote_id]

static func anthem_unlock_id(hero_id: String, index: int) -> String:
	return "%s:%s:%d" % [KIND_ANTHEM, hero_id, index]

static func event_unlock_id() -> String:
	return "%s:turno_zero" % KIND_EVENT

static func kind_of(unlock_id: String) -> String:
	return unlock_id.get_slice(":", 0)

## ─────────────────────────── VARIANTES DE TORRE ─────────────────────────── A ordem…
## ver docs/notas/progression__progression_catalog.md#variant-keys
static func variant_keys(slot: String) -> PackedStringArray:
	var out := PackedStringArray()
	for key in TowerStats.TOWER_VARIANTS.get(slot, {}).keys():
		out.append(str(key))
	return out

static func archetype_slots() -> PackedStringArray:
	var out := PackedStringArray()
	for slot in TowerStats.TOWER_VARIANTS.keys():
		out.append(str(slot))
	return out

static func variant_data(slot: String, key: String) -> Dictionary:
	return TowerStats.TOWER_VARIANTS.get(slot, {}).get(key, {})

static func variant_label(slot: String, key: String) -> String:
	return str(variant_data(slot, key).get("label", key.to_upper()))

static func variant_desc(slot: String, key: String) -> String:
	return str(variant_data(slot, key).get("desc", ""))

static func variant_icon_path(slot: String, key: String) -> String:
	return str(variant_data(slot, key).get("icon_path", ""))

static func archetype_label(slot: String) -> String:
	return str(TowerScenes.TOWER_SLOT_LABELS.get(slot, "TORRE"))

static func archetype_icon_path(slot: String) -> String:
	return TowerStats.archetype_icon(slot)

## O mesmo arquétipo, mas com o ícone DA MÃO DO HERÓI — o PNG que o jogador vê no dock…
## ver docs/notas/progression__progression_catalog.md#archetype-hero-icon-path
static func archetype_hero_icon_path(slot: String, hero_id: String) -> String:
	var stem := str(TowerStats.SLOT_ICON_STEM.get(slot, ""))
	var fallback := archetype_icon_path(slot)
	if stem == "" or hero_id == "":
		return fallback
	return TowerStats.hero_button_icon(hero_id, stem, "", fallback)

## ────────────────────────────── ULTIMATES ──────────────────────────────
static func ultimate_entries(hero_id: String) -> Array:
	return HeroUltimates.entries(hero_id)

static func ultimate_label(hero_id: String, index: int) -> String:
	return HeroUltimates.name_for(hero_id, index)

static func hero_label(hero_id: String) -> String:
	return str(MatchConfig.HERO_DISPLAY_NAMES.get(hero_id, hero_id)).to_upper()

## ────────────────────────────── PROVOCAÇÕES ──────────────────────────────
static func emote_label(emote_id: String) -> String:
	return EmoteCatalog.text_of(emote_id)

## ────────────────────────────────── HINOS ──────────────────────────────────
static func anthem_entries(hero_id: String) -> Array:
	return HeroAnthems.entries(hero_id)

static func anthem_label(hero_id: String, index: int) -> String:
	return HeroAnthems.name_for(hero_id, index)

## Nome curto e legível de qualquer unlock_id, pro aviso "DESBLOQUEADO" e pro
## codex. Id desconhecido (save de outra versão) devolve "" e quem chama
## simplesmente não mostra a linha, em vez de escrever lixo na tela.
static func label_of(unlock_id: String) -> String:
	var parts := unlock_id.split(":")
	match str(parts[0]):
		KIND_VARIANT:
			if parts.size() < 3:
				return ""
			return variant_label(str(parts[1]), str(parts[2]))
		KIND_ULTIMATE:
			if parts.size() < 3:
				return ""
			return ultimate_label(str(parts[1]), int(parts[2]))
		KIND_EMOTE:
			if parts.size() < 2:
				return ""
			return emote_label(str(parts[1]))
		KIND_ANTHEM:
			if parts.size() < 3:
				return ""
			return anthem_label(str(parts[1]), int(parts[2]))
		KIND_EVENT:
			return "TURNO ZERO"
		KIND_HERO:
			if parts.size() < 2:
				return ""
			return hero_label(str(parts[1])).to_upper()
	return ""

## Uma linha dizendo ONDE aquilo apareceu, pro jogador não precisar caçar o
## que acabou de ganhar.
static func where_of(unlock_id: String) -> String:
	var parts := unlock_id.split(":")
	match str(parts[0]):
		KIND_VARIANT:
			if parts.size() < 3:
				return ""
			return "Nova variante de %s" % archetype_label(str(parts[1]))
		KIND_ULTIMATE:
			if parts.size() < 3:
				return ""
			return "Novo ultimate de %s" % hero_label(str(parts[1]))
		KIND_EMOTE:
			return "Nova provocação"
		KIND_ANTHEM:
			if parts.size() < 3:
				return ""
			return "Nova variante de hino de %s" % hero_label(str(parts[1]))
		KIND_EVENT:
			return "Eventos nas próximas partidas"
		KIND_HERO:
			return "Novo herói na seleção"
	return ""
