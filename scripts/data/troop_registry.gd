extends RefCounted
## troop_registry.gd — primeiro pedaço tirado do arcane_feint_match.gd
## (2026-08-21, começo do refactor pra desinchar o arquivo gigante). Só DADO
## puro aqui — stats de tropa. A lógica continua toda em
## arcane_feint_match.gd, que só referencia isto via
## `const TROOP_TYPES := TroopRegistry.TROOP_TYPES` (ver lá) — todo o resto
## ver docs/notas/data__troop_registry.md#cabecalho
## 0.78 -> 1.03 (2026-09-24): o par do 1x1 brigava a 23px, com os sprites se
## invadindo; agora para a 32px (uma célula). ver docs/notas/troops__troop_pairing.md#par-a-uma-celula
const TROOP_MELEE_RANGE := 1.03

## NÍVEL DA TROPA (2026-08-24) — o "visual_level" deixou de ser só aparência.
## ver docs/notas/data__troop_registry.md#troop-level-stats e
## docs/notas/troops__troop_level_tuning.md#cabecalho
## Os NÚMEROS saíram daqui em 2026-09-09: viraram res://tuning/troop_level_tuning.tres
## (editável no Inspector). Esta continua sendo a porta de entrada de sempre —
## todo mundo lê TROOP_LEVEL_STATS e não sabe que mudou de lugar.
const LEVEL_TUNING := preload("res://tuning/troop_level_tuning.tres")
static var TROOP_LEVEL_STATS: Dictionary = LEVEL_TUNING.level_stats()

## Projétil por tipo de tropa à distância MOROU aqui até 2026-08-21 (bug: o caçador…
## ver docs/notas/data__troop_registry.md#bloco-3

## Esta tabela é o ponto único para adicionar os próximos tipos de tropa.
## ver docs/notas/data__troop_registry.md#troop-types
const TROOP_TYPES := {
	"skeleton": {"name": "Esqueleto", "max_hp": 7, "attack": 1, "range": TROOP_MELEE_RANGE, "frontline": true},
	"swordsman": {"name": "Espadachim", "max_hp": 7, "attack": 1, "range": TROOP_MELEE_RANGE, "frontline": true},
	# Alcance de duas células: ele fica uma célula atrás da infantaria (que
	# trava a 1.03) e continua disparando protegido pela linha de frente.
	"beholder": {"name": "Beholder", "max_hp": 9, "attack": 1, "range": 2.0, "ranged": true},
	"arcane_beholder": {"name": "Beholder Arcano", "max_hp": 13, "attack": 2, "range": 2.0, "ranged": true},
	# skeleton/swordsman/beholder/arcane_beholder acima ficaram FORA do ajuste de +30% HP…
	# ver docs/notas/data__troop_registry.md#bloco-5
	# "hit_vfx" (2026-09-18, ver troop_hit_vfx.gd): faísca em TODO golpe que
	# acerta, nos 3 níveis — só PORRADA e ELITE levam isso.
	"orc_grunt": {"name": "Orc Recruta", "max_hp": 12, "attack": 1, "range": TROOP_MELEE_RANGE, "frontline": true, "fury": true, "hit_vfx": "orc_base"},
	# Gnoll (nome de arte certo é este, não "orc_berserker" — o ID antigo ficou, só a…
	# ver docs/notas/data__troop_registry.md#bloco-6
	# "hit_vfx": X pequeno no golpe NORMAL. No golpe reforçado do combo o X
	# GRANDE entra no lugar dele (não soma) — ver _resolve_pending_melee_impacts.
	"orc_berserker": {"name": "Gnoll", "max_hp": 7, "attack": 2, "range": TROOP_MELEE_RANGE, "frontline": true, "combo_length": 3, "fury": true, "hit_vfx": "x_slash_small"},
	"orc_hunter": {"name": "Caçador Orc", "max_hp": 9, "attack": 1, "range": 2.0, "ranged": true, "fury": true},
	# Gnoll de Pedra (antigo "orc_shaman" — nome de arquivo errado, a arte sempre foi do…
	# ver docs/notas/data__troop_registry.md#bloco-7
	# Desde 2026-10-01 é atirador (ranged): ataca a 3 (2.0 + bônus de especial), skills no quadro de impacto.
	# ver docs/notas/data__troop_registry.md#bloco-7
	"stone_gnoll": {"name": "Gnoll de Pedra", "max_hp": 25, "attack": 3, "range": 2.0, "ranged": true, "boulder_range": 4.0, "splash": true, "splash_radius": 2.0, "boulder_throw": true, "attack_interval": 1.05, "move_speed": 1.0, "fury": true, "stone_shield_level": 2, "double_wave_level": 3},
	# --- Exército do Vampiro/Mortos-Vivos (time vermelho) — suga vida: dano vira cura…
	# ver docs/notas/data__troop_registry.md#bloco-8
	"zombie": {"name": "Zumbi", "max_hp": 12, "attack": 1, "range": TROOP_MELEE_RANGE, "frontline": true, "lifesteal": 0.5, "melee_impact_vfx": "vomit", "hit_vfx": "vamp_base"},
	# "backline_raid_chance": ao esbarrar na linha de frente inimiga, chance de virar…
	# ver docs/notas/data__troop_registry.md#bloco-9
	"ghost": {"name": "Fantasma", "max_hp": 8, "attack": 1, "range": TROOP_MELEE_RANGE, "frontline": true, "lifesteal": 0.5, "melee_impact_vfx": "ground_bite", "backline_raid_chance": 0.3, "hit_vfx": "vamp_elite"},
	# "boomerang": a cobra vai até o alvo (só ele, igual um tiro comum) E VOLTA…
	# ver docs/notas/data__troop_registry.md#bloco-10
	"vampire": {"name": "Vampiro", "max_hp": 9, "attack": 1, "range": 3.0, "ranged": true, "boomerang": true, "lifesteal": 1.0, "lifesteal_target": "ally_ahead", "blood_bond_level": 2, "blood_bond_heal": 1, "decapitate_level": 3, "head_hp": 4, "body_hp": 5, "recompose_hp": 8},
	# Partes da Decapitação do Vampiro (2026-08-31, ver _decapitate_vampire).
	# ver docs/notas/data__troop_registry.md#bloco-11
	"vampire_head": {"name": "Cabeça do Vampiro", "max_hp": 4, "attack": 1, "range": 3.0, "ranged": true, "lifesteal": 1.0, "lifesteal_target": "decapitated_body", "flies": true, "ground_immune": true, "no_spawn": true, "render_as": "vampire"},
	"vampire_body": {"name": "Corpo do Vampiro", "max_hp": 5, "attack": 1, "range": TROOP_MELEE_RANGE, "frontline": true, "lifesteal": 0.5, "move_speed": 1.0, "taunt": true, "taunt_radius": 1.6, "no_spawn": true, "render_as": "vampire"},
	# "cast_duration": antes de disparar, ele entra em "casting" (ver…
	# ver docs/notas/data__troop_registry.md#bloco-12
	"lich": {"name": "Lich", "max_hp": 25, "attack": 3, "range": 2.0, "ranged": true, "cast_duration": 1.1, "pyre_level": 3, "pyre_duration": 2.0},
	# Beholder gerado pela torre especial do Vampire.
	"beholder_vampire": {"name": "Beholder", "max_hp": 25, "attack": 3, "range": 2.0, "ranged": true, "lifesteal": 0.5, "fireball_radius": 1.3, "fireball_burn_damage": 1, "fireball_burn_duration": 2.5, "infernal_ember_aura": true},
	# --- Exército de Natureza/Pântano — não ligado a nenhum time ainda (sem
	# seleção de herói); cena e stats prontos pro dia que existir.
	"ent": {"name": "Ent", "max_hp": 16, "attack": 1, "range": TROOP_MELEE_RANGE, "frontline": true},
	"lizardman": {"name": "Lagartomem", "max_hp": 8, "attack": 1, "range": TROOP_MELEE_RANGE, "frontline": true},
	"plant": {"name": "Planta Predadora", "max_hp": 9, "attack": 1, "range": 2.0, "ranged": true},
	"mushroom": {"name": "Cogumelo", "max_hp": 25, "attack": 3, "range": 2.0, "ranged": true},
	# --- Exército Infernal (2026-08-24, virou tema DE VERDADE 2026-08-27) — a marca da…
	# ver docs/notas/data__troop_registry.md#bloco-13
	"demon": {"name": "Demônio", "max_hp": 9, "attack": 1, "range": TROOP_MELEE_RANGE, "frontline": true, "melee_impact_vfx": "demon_fire", "hit_flame": "heavy", "burn_damage": 1, "infernal_ember_aura": true, "hit_vfx": "infernal_elite"},
	# Ossos empilha brasa igual ao resto do Zarak desde 2026-09-25 (saiu "burn_ignite_only").
	# ver docs/notas/data__troop_registry.md#bloco-14
	"skeleton_cursed": {"name": "Ossos Amaldiçoados", "max_hp": 10, "attack": 1, "range": TROOP_MELEE_RANGE, "frontline": true, "hit_flame": "light", "burn_damage": 1, "infernal_ember_aura": true, "hit_vfx": "infernal_base"},
	# O Diabrete (2026-08-25) é o CARRASCO do exército Infernal, não mais um atirador…
	# ver docs/notas/data__troop_registry.md#bloco-15
	"imp": {"name": "Diabrete", "max_hp": 9, "attack": 1, "range": 2.0, "ranged": true, "burn_damage": 1, "burn_bonus_mult": 2.0, "recoil_grids": 0.6, "recoil_trigger": 1.3, "death_blast_damage": 1, "death_blast_radius": 1.2, "death_blast_burn": 2.0, "infernal_ember_aura": true},
	# --- Exército Slime (2026-08-26; identidade reescrita em 2026-09-05) — UMA TROPA, UM…
	# ver docs/notas/data__troop_registry.md#bloco-17
	"slime_padrao": {"name": "Slime", "max_hp": 13, "attack": 1, "range": TROOP_MELEE_RANGE, "frontline": true, "slime_fusion": true, "hit_vfx": "slime_base"},
	# CRIA DA RAINHA (2026-09-12): a tropa que a torre ESPECIAL pare — e a única
	# coisa que aquela torre faz. Menor e mais fraca que o slime comum porque
	# nasce de graça e em fila; ao morrer se FUNDE numa slime aliada (ver
	# slime_fusion.gd, 2026-09-25). Ver SlimeTower._slime_core_fire e docs/GAMEDESIGN_torres.md.
	"slime_cria": {"name": "Cria", "max_hp": 8, "attack": 1, "range": TROOP_MELEE_RANGE, "frontline": true, "slime_fusion": true},
	# A Slime Elite aplica corrosão no alvo atingido e em inimigos próximos.
	"slime_melee_elite": {"name": "Slime Elite", "max_hp": 8, "attack": 2, "range": TROOP_MELEE_RANGE, "frontline": true, "hit_vfx": "slime_elite", "slime_fusion": true},
	# QUIQUE (2026-09-05, ver slime_ricochet.gd + o .tres de tuning dele): o tiro acerta…
	# ver docs/notas/data__troop_registry.md#bloco-19
	"slime_ranged": {"name": "Slime à Distância", "max_hp": 9, "attack": 1, "range": 2.0, "ranged": true, "slime_fusion": true},
	# Chefe: DUAS skills, e nada mais (faxina de 2026-09-05, pedido do usuário: "vamos…
	# ver docs/notas/data__troop_registry.md#bloco-20
	"slime_boss": {"name": "Slime Chefe", "max_hp": 28, "attack": 3, "range": 2.0, "ranged": true, "slime_fusion": true},
	# --- Exército Reino Humano — idem, sem time ligado ainda. Rat é o
	# "encaixe mais forçado" do Rascunho A (ver GAME_DESIGN.md seção 11).
	"swordsman_1_3": {"name": "Espadachim I-III", "max_hp": 12, "attack": 1, "range": TROOP_MELEE_RANGE, "frontline": true},
	"swordsman_4_6": {"name": "Espadachim IV-VI", "max_hp": 7, "attack": 2, "range": TROOP_MELEE_RANGE, "frontline": true},
	"rat": {"name": "Rato Batedor", "max_hp": 9, "attack": 1, "range": 2.0, "ranged": true},
	"swordsman_7_9": {"name": "Espadachim VII-IX", "max_hp": 25, "attack": 3, "range": 2.0, "ranged": true},
	# --- Exército dos Religiosos (2026-09-22) — o que apanha pra devolver.
	# "penance_hits": golpes TOMADOS que carregam a Penitência do Monge; ao
	# encher, o próximo soco sai multiplicado (ver monk_penance.gd + o .tres).
	"monge": {"name": "Monge", "max_hp": 12, "attack": 1, "range": TROOP_MELEE_RANGE, "frontline": true, "penance_hits": 3, "hit_vfx": "religiosos"},
	"cultista": {"name": "Cultista", "max_hp": 7, "attack": 2, "range": TROOP_MELEE_RANGE, "frontline": true, "hit_vfx": "religiosos"},
	"padre": {"name": "Padre", "max_hp": 9, "attack": 1, "range": 2.0, "ranged": true, "penance_hits": 3},
	# "hp_bar_lift_by_level": px a mais que a barra de vida sobe em cada nível (N2/N3 do Líder são maiores).
	"lider_religioso": {"name": "Líder", "max_hp": 25, "attack": 3, "range": 2.0, "ranged": true, "hp_bar_lift_by_level": [0, 8, 8]},
	# TORRE MARCHANDO (2026-09-17): sombra da torre enviada — sem corpo e sem golpe
	# (range 0 = nunca trava na briga). Vida real vem do tuning, ver tower_march.gd.
	"torre_andante": {"name": "Torre", "max_hp": 10, "attack": 0, "range": 0.0, "no_spawn": true},
}

## RESPIRO do ataque: quantos segundos a tropa fica parada em IDLE depois que a…
## ver docs/notas/data__troop_registry.md#troop-attack-recovery
const TROOP_ATTACK_RECOVERY := {
	"melee_base": 1.0, # carne de canhão: bate devagar, respira muito
	"melee_especial": 0.6, # o "elite" — bate visivelmente mais solto que a base
	"alcance": 0.85,
	"especial": 2.0, # tropa forte: golpe pesado, espera longa
}
## Tropa que não está em roster de herói nenhum (Esqueleto/Espadachim/Beholder
## dos testes e das torres neutras) cai aqui.
const TROOP_ATTACK_RECOVERY_DEFAULT := 0.85
