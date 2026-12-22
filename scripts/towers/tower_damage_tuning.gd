extends Resource
class_name TowerDamageTuning
## tower_damage_tuning.gd — O PAINEL DE DANO DE TODAS AS TORRES, em três
## andares de porcentagem, num Resource só (regra do projeto: valor de tuning
## vira .tres editável no Inspector, não const espalhada pelo script).
## Instância padrão em res://tuning/tower_damage_tuning.tres.
## ver docs/notas/towers__tower_damage_tuning.md#cabecalho

## ─────────────────────────── 1.
## ver docs/notas/towers__tower_damage_tuning.md#bloco-2
@export_range(0.0, 300.0, 1.0, "suffix:%") var global_percent: float = 50.0

## ───────────────────── 2. POR HERÓI ─────────────────────
## Todas as torres de um herói de uma vez. Mexer aqui é dizer "este herói
## defende demais/de menos comparado aos outros" — não é sobre uma torre.
@export_group("2. Por herói (todas as torres dele)")
@export_range(0.0, 300.0, 1.0, "suffix:%") var hero_orc_percent: float = 100.0
@export_range(0.0, 300.0, 1.0, "suffix:%") var hero_vampire_percent: float = 100.0
@export_range(0.0, 300.0, 1.0, "suffix:%") var hero_infernal_percent: float = 100.0
@export_range(0.0, 300.0, 1.0, "suffix:%") var hero_slime_percent: float = 100.0
## Torre NEUTRA do meio do mapa (Altar/Forja). Não pertence a herói nenhum —
## quem captura não muda o tipo dela (ver _tower_fire_once) — então ela tem o
## andar de herói só pra ela.
@export_range(0.0, 300.0, 1.0, "suffix:%") var hero_neutral_percent: float = 100.0

## ───────────────────── 3.
## ver docs/notas/towers__tower_damage_tuning.md#bloco-3
@export_group("3. Orc (por torre)")
@export_range(0.0, 300.0, 1.0, "suffix:%") var orc_melee_base_percent: float = 100.0
@export_range(0.0, 300.0, 1.0, "suffix:%") var orc_melee_especial_percent: float = 100.0
@export_range(0.0, 300.0, 1.0, "suffix:%") var orc_alcance_percent: float = 100.0
@export_range(0.0, 300.0, 1.0, "suffix:%") var orc_especial_percent: float = 100.0

@export_group("3. Vampiro (por torre)")
@export_range(0.0, 300.0, 1.0, "suffix:%") var vampire_melee_base_percent: float = 100.0
@export_range(0.0, 300.0, 1.0, "suffix:%") var vampire_melee_especial_percent: float = 100.0
@export_range(0.0, 300.0, 1.0, "suffix:%") var vampire_alcance_percent: float = 100.0
@export_range(0.0, 300.0, 1.0, "suffix:%") var vampire_especial_percent: float = 100.0

@export_group("3. Infernal (por torre)")
@export_range(0.0, 300.0, 1.0, "suffix:%") var infernal_melee_base_percent: float = 100.0
@export_range(0.0, 300.0, 1.0, "suffix:%") var infernal_melee_especial_percent: float = 100.0
@export_range(0.0, 300.0, 1.0, "suffix:%") var infernal_alcance_percent: float = 100.0
@export_range(0.0, 300.0, 1.0, "suffix:%") var infernal_especial_percent: float = 100.0

@export_group("3. Slime (por torre)")
@export_range(0.0, 300.0, 1.0, "suffix:%") var slime_melee_base_percent: float = 100.0
@export_range(0.0, 300.0, 1.0, "suffix:%") var slime_melee_especial_percent: float = 100.0
@export_range(0.0, 300.0, 1.0, "suffix:%") var slime_alcance_percent: float = 100.0
@export_range(0.0, 300.0, 1.0, "suffix:%") var slime_especial_percent: float = 100.0

@export_group("3. Torre neutra (Altar/Forja)")
@export_range(0.0, 300.0, 1.0, "suffix:%") var neutral_tower_percent: float = 100.0


## O multiplicador final de um golpe, já com os três andares em cascata.
## `hero` vazio (ou desconhecido) = torre neutra: cai no andar neutro em vez
## de virar 0, porque uma torre sem herói ainda atira.
func multiplier(hero: String, slot: String) -> float:
	return (global_percent / 100.0) * (_hero_percent(hero) / 100.0) * (_tower_percent(hero, slot) / 100.0)


func _hero_percent(hero: String) -> float:
	match hero:
		"orc":
			return hero_orc_percent
		"vampire":
			return hero_vampire_percent
		"infernal":
			return hero_infernal_percent
		"slime":
			return hero_slime_percent
	return hero_neutral_percent


func _tower_percent(hero: String, slot: String) -> float:
	match hero:
		"orc":
			return _slot_pick(slot, orc_melee_base_percent, orc_melee_especial_percent, orc_alcance_percent, orc_especial_percent)
		"vampire":
			return _slot_pick(slot, vampire_melee_base_percent, vampire_melee_especial_percent, vampire_alcance_percent, vampire_especial_percent)
		"infernal":
			return _slot_pick(slot, infernal_melee_base_percent, infernal_melee_especial_percent, infernal_alcance_percent, infernal_especial_percent)
		"slime":
			return _slot_pick(slot, slime_melee_base_percent, slime_melee_especial_percent, slime_alcance_percent, slime_especial_percent)
	return neutral_tower_percent


## Arquétipo desconhecido cai em melee_base — é o mesmo fallback de
## TowerSystem._tower_slot pra célula sem arquétipo registrado.
func _slot_pick(slot: String, melee_base: float, melee_especial: float, alcance: float, especial: float) -> float:
	match slot:
		"melee_especial":
			return melee_especial
		"alcance":
			return alcance
		"especial":
			return especial
	return melee_base
