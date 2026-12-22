extends Resource
class_name TowerBaselineTuning
## tower_baseline_tuning.gd — A RÉGUA das torres (2026-09-11). Um número só por
## ARQUÉTIPO, igual pros 4 heróis: a base do Slime bate igual à base do
## Vampiro. O herói fica com a cor, a textura e o VERBO (gruda, queima,
## invoca) — nunca com o número.
##
## Por que existe: cada herói tinha crescido a própria tabela de dano
## (SLIME_ACID_STATS dava 9/18/30, INFERNAL_CAULDRON_STATS dava 2) e não havia
## régua pra comparar nada. Enquanto `enabled` estiver ligado estas tabelas
## MANDAM, e as dos heróis viram só efeito.
##
## Desliga tudo em `enabled` pra voltar ao comportamento antigo em 1 clique.
## Instância padrão em res://tuning/tower_baseline_tuning.tres.
## ver docs/notas/towers__tower_baseline_tuning.md#cabecalho
@export var enabled: bool = true
## O LEQUE: a elite acerta TODOS da janela dela de uma vez, não o mais perto.
## É o que separa a elite da base — sem isso ela é só uma base com menos
## alcance. Ver tower_range_shape.gd.
@export var elite_hits_all: bool = true
## MIRA EM QUEM ANDA (2026-09-14): enquanto houver inimigo MARCHANDO no
## alcance, a torre ignora quem está preso numa briga de tropa. A torre
## defende o caminho; executar quem já está ocupado era o que transformava
## toda leva em cadáver no meio do campo. Desligue pra voltar ao antigo.
@export var target_marching_first: bool = true
## Por quantos segundos depois do último quadro travado a tropa ainda conta
## como "presa" (a marca é carimbada quadro a quadro, ver TroopMovement).
@export_range(0.0, 2.0, 0.05, "suffix:s") var pinned_grace_seconds: float = 0.35

## ALVO "MAIS VIDA TOTAL" (ver scripts/towers/tower_aim.gd): de quanto em
## quanto tempo a torre RECONFERE se apareceu alguém mais gordo. Entre uma
## conferida e outra ela fica TRAVADA no alvo — é o que evita a torre trocando
## de alvo a cada tiro, e é o que mantém a conta longe do quadro a quadro.
@export_range(0.1, 3.0, 0.05, "suffix:s") var aim_recheck_seconds: float = 0.6

## ESTACA — a régua do jogo: tiro rápido e fraco, um alvo.
@export_group("Base (estaca)")
@export var base_damage_l1: int = 4
@export var base_damage_l2: int = 6
@export var base_damage_l3: int = 8
@export var base_damage_l4: int = 10
## RECARGA POR NÍVEL (2026-09-25): a RAPIDA acelera com o nível. Número CRU —
## o ritmo da partida (match_pace_tuning.tower_attack_speed_mult, hoje 1.4)
## divide por cima: 0.98/0.84/0.70 = 0.7s/0.6s/0.5s na tela.
@export_range(0.1, 8.0, 0.01, "suffix:s") var base_cooldown: float = 0.98
@export_range(0.1, 8.0, 0.01, "suffix:s") var base_cooldown_l2: float = 0.84
@export_range(0.1, 8.0, 0.01, "suffix:s") var base_cooldown_l3: float = 0.70
@export_range(1, 6, 1) var base_shots: int = 1

## LEQUE — quem cresce com o nível aqui é o NÚMERO DE ALVOS
## (elite_max_targets_*), não a pancada; por isso esta tabela é a mais plana do
## arquivo. Era 5/8/11/14 antes de 2026-09-18.
## ver docs/notas/towers__tower_baseline_tuning.md#elite-max-targets
@export_group("Elite (leque)")
@export var elite_damage_l1: int = 5
@export var elite_damage_l2: int = 6
@export var elite_damage_l3: int = 7
@export var elite_damage_l4: int = 8
## TETO DO LEQUE, POR NÍVEL (teste 2026-10-01): quantos alvos a salva pega,
## do mais PERTO pro mais longe. É o SABOR de nível da elite, igual nos 4
## heróis — 0 = sem teto. Teste reduzido para 2/4/6 projéteis.
@export_range(0, 16, 1) var elite_max_targets_l1: int = 2
@export_range(0, 16, 1) var elite_max_targets_l2: int = 4
@export_range(0, 16, 1) var elite_max_targets_l3: int = 6
## Nível 4 só existe na Forja capturada (ver TowerState._tower_level): segue o 3.
@export_range(0, 16, 1) var elite_max_targets_l4: int = 6
## EM LEQUE, NÃO NO MESMO QUADRO: quanto da recarga a salva inteira ocupa se
## espalhando. Como é fração, 2 e 6 tiros duram o mesmo — o que muda é o
## espaço entre eles. 0 volta a soltar tudo de uma vez.
## ver docs/notas/towers__elite_fan_cadence.md#cabecalho
@export_range(0.0, 0.9, 0.05) var elite_fan_spread_of_cooldown: float = 0.5
@export_range(0.1, 8.0, 0.05, "suffix:s") var elite_cooldown: float = 1.4
@export_range(1, 6, 1) var elite_shots: int = 1
## SALVA CHEIA (2026-09-28): a elite solta SEMPRE o teto do nível (agora 2/4/6),
## com ou sem inimigo. Cada inimigo no alcance leva um tiro certo; o que
## sobra cai em ponto aleatório da própria lane e fere quem estiver ali.
## É o que anuncia "torre em área" sem texto. Desligado = só atira com alvo.
## ver docs/notas/towers__elite_volley.md#cabecalho
@export var elite_full_volley: bool = true
## Raio (em grids) do tiro que cai no chão aleatório.
@export_range(0.2, 2.0, 0.05) var elite_ground_hit_radius: float = 0.6

## FAIXA — é EFEITO, não dano cru: cobre 6 células (3x as outras), então o
## número é de propósito o menor da tabela.
@export_group("Especial (faixa)")
@export var especial_damage_l1: int = 3
@export var especial_damage_l2: int = 4
@export var especial_damage_l3: int = 5
@export var especial_damage_l4: int = 8
@export_range(0.1, 8.0, 0.05, "suffix:s") var especial_cooldown: float = 2.4
@export_range(1, 6, 1) var especial_shots: int = 1
## Recarga da especial trocada por herói (cru, igual ao especial_cooldown). Religiosos
## 2026-10-01: Relicário "demorando muito" -> metade de 2.4 (disparo 2x; a pomba não muda).
@export var especial_cooldown_by_hero: Dictionary = {"religiosos": 1.2}

## AGULHA — tiro raro e forte: o dobro da pancada da base, no dobro do tempo.
## O HIT STOP é a assinatura dela: quem leva a pancada CONGELA por este prazo,
## na pose de dor (ver TroopHitStop). Zero desliga. Só o arquétipo alcance tem —
## é o que faz a agulha PARECER a pancada mais pesada do jogo.
@export_group("Alcance (agulha)")
@export_range(0.0, 1.0, 0.01, "suffix:s") var alcance_hit_stop_seconds: float = 0.2
@export var alcance_damage_l1: int = 8
@export var alcance_damage_l2: int = 12
@export var alcance_damage_l3: int = 16
@export var alcance_damage_l4: int = 20
## RECARGA POR NÍVEL (2026-09-25, trocou o multiplicador 1.7x/2.5x que
## deixava a agulha nv3 mais rápida que a RAPIDA). Número CRU, o ritmo da
## partida divide por cima: 1.96/1.68/1.54 = 1.4s/1.2s/1.1s na tela.
@export_range(0.1, 8.0, 0.01, "suffix:s") var alcance_cooldown: float = 1.96
@export_range(1, 6, 1) var alcance_shots: int = 1
@export_range(0.1, 8.0, 0.01, "suffix:s") var alcance_cooldown_l2: float = 1.68
@export_range(0.1, 8.0, 0.01, "suffix:s") var alcance_cooldown_l3: float = 1.54


## A régua vale pra torre de HERÓI. Torre neutra (Altar/Forja), torre
## capturada e golpe sem dono (carga de tropa, cell -1) ficam de fora — não
## são torre de arquétipo, têm painel próprio.
func applies(hero: String) -> bool:
	return enabled and hero in ["orc", "vampire", "infernal", "slime", "religiosos", "natureza", "reino_humano"]


## Dano de UM golpe do arquétipo naquele nível.
func damage(slot: String, level: int) -> int:
	var by_level: Array[int] = _damage_row(slot)
	return by_level[clampi(level, 1, 4) - 1]


func cooldown(slot: String, level: int = 1, hero: String = "") -> float:
	match slot:
		"melee_especial":
			return elite_cooldown
		"alcance":
			return _by_level(level, alcance_cooldown, alcance_cooldown_l2, alcance_cooldown_l3)
		"especial":
			return float(especial_cooldown_by_hero.get(hero, especial_cooldown))
	return _by_level(level, base_cooldown, base_cooldown_l2, base_cooldown_l3)


## Recarga do nível; nível 4 (só a Forja capturada) segue o 3.
func _by_level(level: int, l1: float, l2: float, l3: float) -> float:
	match clampi(level, 1, 4):
		2:
			return l2
		3, 4:
			return l3
	return l1


## Quanto tempo o alvo desta torre fica congelado. Só a AGULHA congela.
func hit_stop_seconds(slot: String) -> float:
	return alcance_hit_stop_seconds if slot == "alcance" else 0.0


## Quantos alvos a salva da elite pega neste nível. 0 = sem teto.
func elite_max_targets(level: int) -> int:
	match clampi(level, 1, 4):
		2:
			return elite_max_targets_l2
		3:
			return elite_max_targets_l3
		4:
			return elite_max_targets_l4
	return elite_max_targets_l1


func shots(slot: String) -> int:
	match slot:
		"melee_especial":
			return elite_shots
		"alcance":
			return alcance_shots
		"especial":
			return especial_shots
	return base_shots


## Arquétipo desconhecido cai em melee_base — mesmo fallback de
## TowerSystem._tower_slot.
func _damage_row(slot: String) -> Array[int]:
	match slot:
		"melee_especial":
			return [elite_damage_l1, elite_damage_l2, elite_damage_l3, elite_damage_l4]
		"alcance":
			return [alcance_damage_l1, alcance_damage_l2, alcance_damage_l3, alcance_damage_l4]
		"especial":
			return [especial_damage_l1, especial_damage_l2, especial_damage_l3, especial_damage_l4]
	return [base_damage_l1, base_damage_l2, base_damage_l3, base_damage_l4]
