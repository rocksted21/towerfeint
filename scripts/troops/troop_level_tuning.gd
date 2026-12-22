@tool
extends Resource
class_name TroopLevelTuning
## troop_level_tuning.gd — A ESCADA DE NÍVEL DA TROPA num Resource só (regra do
## projeto: valor de tuning vira .tres editável no Inspector, não const
## espalhada pelo script). Morava em TROOP_LEVEL_STATS, dentro de
## troop_registry.gd, até 2026-09-09.
## Instância padrão em res://tuning/troop_level_tuning.tres.
## ver docs/notas/troops__troop_level_tuning.md#cabecalho

## A RÉGUA. Você digita vida e ataque EM PONTOS, do jeito que aparece na tela,
## usando a TROPA COMUM (Esqueleto/Espadachim, 7 de vida e 1 de ataque no
## nível 1) como referência. As outras tropas escalam junto, na mesma
## proporção — vida E ataque viram multiplicador.
## ver docs/notas/troops__troop_level_tuning.md#pontos-e-nao-multiplicador
const REFERENCE_HP := 7.0
const REFERENCE_ATTACK := 1

## O NÍVEL 1 É A RÉGUA e por isso aparece aqui em cima, só pra ler: ele não é
## um valor desta escada, é o STAT BASE da tropa, que mora em TROOP_TYPES
## (troop_registry.gd) e é DIFERENTE em cada uma (Esqueleto 7/1, Orc Recruta
## 12/1, Beholder Arcano 13/2, Gnoll de Pedra 25/3). Os números abaixo são os
## da tropa comum — é contra eles que os níveis 2 e 3 são digitados.
## ver docs/notas/troops__troop_level_tuning.md#nivel-1
## COMO O NÍVEL MEXE NO ATAQUE. PONTOS (padrão) soma o mesmo ACRÉSCIMO da tropa
## comum em todo mundo (+6 no nv2, +13 no nv3): a tropa de ataque 1 sai igual
## (1/7/14) e a de ataque 3 sobe junto sem explodir (3/9/16). MULTIPLICA usa a
## razão (x7, x14) e faz o ataque base virar um multiplicador do salto — foi o
## que deixou o Gnoll de Pedra em 21 e 42.
## ver docs/notas/troops__troop_level_tuning.md#ataque-multiplica
enum AttackScale {PONTOS, MULTIPLICA}
@export var escala_do_ataque: AttackScale = AttackScale.PONTOS:
	set(value):
		escala_do_ataque = value
		_refresh_preview()

@export_group("Nível 1 — a régua (só leitura, vem de TROOP_TYPES)")
@export_custom(PROPERTY_HINT_NONE, "suffix:de vida", PROPERTY_USAGE_EDITOR | PROPERTY_USAGE_READ_ONLY) var level1_hp: int = int(REFERENCE_HP)
@export_custom(PROPERTY_HINT_NONE, "suffix:de ataque", PROPERTY_USAGE_EDITOR | PROPERTY_USAGE_READ_ONLY) var level1_attack: int = REFERENCE_ATTACK

@export_group("Nível 2 (tropa comum: 7 de vida, 1 de ataque no nv1)")
@export_range(1, 300, 1, "suffix:de vida") var level2_hp: int = 14:
	set(value):
		level2_hp = value
		_refresh_preview()
@export_range(1, 100, 1, "suffix:de ataque") var level2_attack: int = 7:
	set(value):
		level2_attack = value
		_refresh_preview()

@export_group("Nível 3 (tropa comum: 7 de vida, 1 de ataque no nv1)")
@export_range(1, 300, 1, "suffix:de vida") var level3_hp: int = 28:
	set(value):
		level3_hp = value
		_refresh_preview()
@export_range(1, 100, 1, "suffix:de ataque") var level3_attack: int = 14:
	set(value):
		level3_attack = value
		_refresh_preview()

## NÍVEL 4 — O HERÓI EM CAMPO (2026-09-18). Não existe tropa nascida no nível
## 4: ele é o degrau do HERÓI quando o ULTIMATE o coloca na faixa como uma
## unidade de combate de verdade (ver scripts/heroes/hero_lane_unit.gd, pedido
## do usuário: "faça com que seja uma unidade melee base só que nível 4").
## A arte não tem nível 4 — todo lugar que desenha continua travando em 3, e o
## herói nem usa corpo de tropa: quem desenha ele é a HeroLayer de sempre.
## ver docs/notas/troops__troop_level_tuning.md#nivel-4
@export_group("Nível 4 — só o herói no ultimate (tropa comum: 7 de vida, 1 de ataque no nv1)")
@export_range(1, 600, 1, "suffix:de vida") var level4_hp: int = 56:
	set(value):
		level4_hp = value
		_refresh_preview()
@export_range(1, 200, 1, "suffix:de ataque") var level4_attack: int = 21:
	set(value):
		level4_attack = value
		_refresh_preview()

## A TABELA PRONTA, só pra ler (o Inspector não deixa editar). Existe pra você
## não precisar adivinhar a vida base de tropa nenhuma: os quatro campos acima
## são a tropa comum, e aqui embaixo aparece o que sai em cada tropa do jogo,
## nível por nível, já com a conta feita.
## ver docs/notas/troops__troop_level_tuning.md#previa
@export_custom(PROPERTY_HINT_MULTILINE_TEXT, "", PROPERTY_USAGE_EDITOR | PROPERTY_USAGE_READ_ONLY) var previa: String = ""


## O multiplicador de vida que sai dos pontos digitados acima. Nível 1 é a
## régua: sempre 1.0, porque ele É o stat base da tropa (TROOP_TYPES).
func _hp_mult(points: int) -> float:
	return float(points) / REFERENCE_HP


## O multiplicador de ataque. Só sai diferente de 1.0 no modo MULTIPLICA — no
## modo PONTOS quem carrega a subida é _attack_bonus abaixo.
func _attack_mult(points: int) -> float:
	if escala_do_ataque != AttackScale.MULTIPLICA:
		return 1.0
	return float(points) / float(REFERENCE_ATTACK)


## O acréscimo em PONTOS: quantos pontos de ataque a tropa comum ganha neste
## nível. Some isso no ataque base e a tropa de ataque alto continua na frente
## sem multiplicar o próprio ataque base pelo salto (Gnoll de Pedra 3/9/16).
func _attack_bonus(points: int) -> int:
	if escala_do_ataque == AttackScale.MULTIPLICA:
		return 0
	return maxi(points - REFERENCE_ATTACK, 0)


## O Dictionary de TROOP_LEVEL_STATS: 1..4 → {"hp_mult", "attack_mult"}.
## A chave era "attack_bonus" (soma) até 2026-09-09 — quem lê é
## TroopNumbers._troop_attack, e só ele. O 4 entrou em 2026-09-18 e só o
## herói do ultimate o usa (ver HeroLaneUnit).
func level_stats() -> Dictionary:
	return {
		1: {"hp_mult": 1.0, "attack_mult": 1.0, "attack_bonus": 0},
		2: {"hp_mult": _hp_mult(level2_hp), "attack_mult": _attack_mult(level2_attack), "attack_bonus": _attack_bonus(level2_attack)},
		3: {"hp_mult": _hp_mult(level3_hp), "attack_mult": _attack_mult(level3_attack), "attack_bonus": _attack_bonus(level3_attack)},
		4: {"hp_mult": _hp_mult(level4_hp), "attack_mult": _attack_mult(level4_attack), "attack_bonus": _attack_bonus(level4_attack)},
	}


## Tropas que entram na prévia. Não é a lista toda (são 30+) — são as réguas:
## a comum, a de vida alta, a de ataque alto e a de alcance.
const PREVIEW_TROOPS := ["skeleton", "orc_grunt", "arcane_beholder", "stone_gnoll"]


func _refresh_preview() -> void:
	if not Engine.is_editor_hint():
		return
	previa = _build_preview()
	notify_property_list_changed()


## `load` em runtime, NÃO preload: troop_registry.gd faz preload DESTE .tres,
## então um preload de volta fecharia um ciclo em tempo de parse.
func _build_preview() -> String:
	var registry: Variant = load("res://scripts/data/troop_registry.gd")
	if registry == null:
		return ""
	var types: Dictionary = registry.TROOP_TYPES
	var stats := level_stats()
	var lines: Array[String] = []
	for id in PREVIEW_TROOPS:
		var t: Dictionary = types.get(id, {})
		if t.is_empty():
			continue
		var base_hp := int(t.get("max_hp", 1))
		var base_attack := int(t.get("attack", 1))
		var row := "%s: " % str(t.get("name", id))
		var cells: Array[String] = []
		for level in [1, 2, 3, 4]:
			var s: Dictionary = stats[level]
			var hp := maxi(roundi(float(base_hp) * float(s["hp_mult"])), 1)
			var attack := maxi(roundi(float(base_attack) * float(s["attack_mult"])) + int(s["attack_bonus"]), 1)
			cells.append("nv%d %d vida / %d ataque" % [level, hp, attack])
		lines.append(row + "   ".join(cells))
	return "\n".join(lines)
