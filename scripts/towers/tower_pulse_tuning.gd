extends Resource
class_name TowerPulseTuning
## tower_pulse_tuning.gd — O QUE SAI DE CADA TORRE POR VIRADA, por nível, num
## Resource editável pelo Inspector (regra do projeto). Cada entrada é
## `nível da torre -> lista de níveis de tropa`: [1, 1, 2] = dois corpos nível
## 1 e um nível 2. Instância padrão em res://tuning/tower_pulse_tuning.tres.
## ver docs/notas/towers__tower_reinforcements.md#tower-pulse-tuning

## Torres de PORRADA (melee_base) e ELITE (melee_especial). A tabela do usuário
## (2026-09-16, "dar peso às torres nível 3 pra forçar o mind game de feint"):
## n1 = 1 corpo; n2 = 2 n1 + 1 n2; n3 = 3 n1 + 2 n2 + 1 n3.
@export var melee_batch: Dictionary = {
	1: [1],
	2: [1, 1, 2],
	3: [1, 1, 1, 2, 2, 3],
	4: [1, 1, 1, 2, 2, 3, 3],
}

## Torre de ALCANCE. ATENÇÃO: no campo largo ela ESPELHA a leva na outra faixa
## (ver TowerReinforcements, "second_band"), então o que está aqui sai EM DOBRO.
## [1, 2, 3] x 2 faixas = 6 corpos no n3 — a mesma massa da melee n3.
@export var range_batch: Dictionary = {
	1: [1],
	2: [1, 2],
	3: [1, 2, 3],
	4: [1, 2, 3, 3],
}

## REFORÇO +1 NÍVEL da Forja nível 2+ (a torre do dono mais perto dela solta a
## leva um nível acima). DORMENTE desde 2026-09-26: código intacto, desligado
## aqui. Ligar de volta = marcar. ver docs/notas/towers__forge_blessing.md
@export var forge_level_bonus_enabled: bool = false

## A FORJA/Altar central capturada: mesma regra da melee.
@export var forge_batch: Dictionary = {
	1: [1],
	2: [1, 1, 2],
	3: [1, 1, 1, 2, 2, 3],
	4: [1, 1, 1, 2, 2, 3, 3],
}

## Torre ESPECIAL: 1 corpo do próprio nível (Rainha, Beholder... são pesados).
@export var especial_batch: Dictionary = {
	1: [1],
	2: [2],
	3: [3],
	4: [3],
}

## RAINHA DO SLIME (especial): a ninhada da virada (1/2/3 crias = nível da
## torre) sai uma de cada vez, com este intervalo em segundos de JOGO.
## ver docs/notas/towers__slime_tower.md#queen-births
@export_range(0.1, 5.0, 0.1) var queen_birth_gap: float = 1.0

## Atraso, em segundos, de cada PELOTÃO por nível de tropa dentro da leva
## (0 = tudo sai junto, só com o desencosto dos irmãos). Zerado desde
## 2026-09-14 — ver docs/notas/towers__tower_reinforcements.md#sibling-index.
@export var level_delay: Dictionary = {
	1: 0.0,
	2: 0.0,
	3: 0.0,
}


func batch_for(table: Dictionary, level: int) -> Array:
	var raw: Variant = table.get(level, table.get(1, [1]))
	var out: Array = []
	if raw is Array:
		for entry in raw:
			out.append(int(entry))
	return out


func delay_for(level: int) -> float:
	return float(level_delay.get(level, 0.0))
