@tool
extends Resource
class_name HeroLaneUnitTuning
## hero_lane_unit_tuning.gd — os números do HERÓI EM CAMPO (ver
## scripts/heroes/hero_lane_unit.gd). Instância padrão em
## res://tuning/hero_lane_unit_tuning.tres.
## ver docs/notas/heroes__hero_lane_unit.md#tuning

@export_group("Liga/desliga")
## Desligado, o ULTIMATE volta a ser só o golpe de sempre (o herói não desce
## pra faixa e nada disto acontece).
@export var enabled: bool = true

@export_group("A unidade")
## NÍVEL da unidade. 4 é o degrau que só o herói usa (ver TroopLevelTuning
## "Nível 4"); 1..3 o deixariam igual a uma tropa comprada.
@export_range(1, 4, 1, "suffix:de nível") var unit_level: int = 4
## Nível pela VIRADA em que ele desce (2026-09-23). Desligado, vale unit_level.
## ver docs/notas/heroes__hero_lane_unit.md#nivel-pela-virada
@export var level_by_turn: bool = true
@export_range(1, 40, 1, "suffix:ª virada") var level2_from_turn: int = 5
@export_range(1, 40, 1, "suffix:ª virada") var level3_from_turn: int = 10
@export_range(1, 40, 1, "suffix:ª virada") var level4_from_turn: int = 15

@export_group("Força do herói por nível")
## Régua da tropa (nv1 = 7 vida / 1 ataque; tropa nv2 = 14/7, nv3 = 28/14): o
## herói fica SEMPRE acima da tropa do mesmo nível. ver ...#forca-do-heroi
@export var hero_power_enabled: bool = true
@export_range(1, 600, 1, "suffix:de vida") var hero_level1_hp: int = 28
@export_range(1, 200, 1, "suffix:de ataque") var hero_level1_attack: int = 4
@export_range(1, 600, 1, "suffix:de vida") var hero_level2_hp: int = 40
@export_range(1, 200, 1, "suffix:de ataque") var hero_level2_attack: int = 9
@export_range(1, 600, 1, "suffix:de vida") var hero_level3_hp: int = 50
@export_range(1, 200, 1, "suffix:de ataque") var hero_level3_attack: int = 16
@export_range(1, 600, 1, "suffix:de vida") var hero_level4_hp: int = 56
@export_range(1, 200, 1, "suffix:de ataque") var hero_level4_attack: int = 21

@export_group("A unidade (resto)")
## Multiplicador de vida em cima da escada "Força do herói por nível" acima.
## Suba isto pra ele aguentar mais tempo sem mexer nos degraus.
@export_range(0.25, 6.0, 0.05, "suffix:x a porrada") var hp_mult: float = 1.0
## Velocidade de marcha em cima da tropa comum. Ele é o herói: anda um pouco
## mais rápido que a linha.
@export_range(0.2, 3.0, 0.05, "suffix:x a tropa") var speed_mult: float = 1.15
## Raio do corpo em pixel pra separação (ver TroopSeparation._radius_for). O
## padrão da tropa é 12; o herói é maior e tem que ocupar espaço de verdade.
@export_range(4.0, 48.0, 1.0, "suffix:px") var body_radius_pixels: float = 18.0

@export_group("A descida pra faixa")
## Coluna em que ele entra na faixa de CIMA (norte), contada a partir da
## PRÓPRIA base. Ele nascia colado na primeira célula da lane e brigava antes
## de dar um passo (pedido do usuário 2026-09-21: nascer na 2ª).
@export_range(0, 6, 1, "suffix:ª coluna") var entry_column: int = 2
## Idem pra faixa de BAIXO (sul). Ela é mais longe do platô do herói, então a
## descida fica torta se ele entrar na mesma coluna da de cima — por isso um
## degrau a mais.
@export_range(0, 6, 1, "suffix:ª coluna") var entry_column_south: int = 3
## Entrada fixa do GUERREIRO e do ATIRADOR nas duas faixas: coluna 1 a partir
## da base. Mantém norte e sul alinhados, sem herdar as entradas antigas.
@export_range(0, 6, 1, "suffix:ª coluna") var warrior_entry_column: int = 1
## Células A MAIS pra frente pro MAESTRO, que toma a frente da briga. O ATIRADOR
## e o SAQUE seguem nas colunas de cima; GUERREIRO e ATIRADOR usam esta coluna.
## ver docs/notas/heroes__hero_lane_unit.md#frente-da-batalha
@export_range(0, 8, 1, "suffix:células") var front_advance_columns: int = 2
## Piso e teto do tempo da descida do platô até a faixa escolhida.
@export_range(0.05, 3.0, 0.05, "suffix:s") var walk_in_min_seconds: float = 0.25
@export_range(0.1, 5.0, 0.05, "suffix:s") var walk_in_max_seconds: float = 1.1

@export_group("Movimento na faixa")
## Pequeno balanço lateral depois do pouso. Fica dentro da faixa escolhida e
## para durante a briga, para o herói parecer uma unidade viva sem perder a
## leitura de que ele é uma tropa nível 4.
@export var weave_enabled: bool = false
@export_range(0.0, 0.18, 0.005, "suffix:da faixa") var weave_amplitude: float = 0.06
@export_range(0.2, 4.0, 0.1, "suffix:ciclos/s") var weave_speed: float = 1.7

## Ajuste do pé do corpo-cena em relação ao centro da tropa. O herói parado na
## base usa outro lift; em campo ele precisa compartilhar o mesmo chão das
## tropas comuns.
@export_range(-24.0, 12.0, 1.0, "suffix:px") var lane_body_lift_px: float = -6.0

@export_group("O GOLPE ANTIGO (guardado pra LOJA)")
## O ultimate ANTIGO — o herói pousava e desferia os golpes da receita
## (scripts/heroes/ultimates/*.gd), limpando a faixa. DESLIGADO desde
## 2026-09-18: ficaram os dois misturados e o pedido foi "deixe apenas ela
## chegando lá e lutando junto com a tropa".
##
## As receitas continuam TODAS no projeto, intactas, e o loadout de ultimate
## continua funcionando — a ideia é elas virarem item de LOJA depois (ver
## GAME_DESIGN.md §LOJA). Ligar isto aqui devolve o comportamento antigo por
## cima da entrada nova, que é como a versão de loja vai funcionar.
## ver docs/notas/heroes__hero_lane_unit.md#golpe-antigo
@export var legacy_strikes_enabled: bool = false
## Quanto ele segura a pose de chegada antes de a cena baixar e ele virar
## tropa. Só vale com o golpe antigo DESLIGADO (com ele ligado quem manda no
## tempo é a receita).
@export_range(0.1, 4.0, 0.05, "suffix:s") var landing_hold_seconds: float = 0.25

@export_group("A barra de vida")
## Quanto a barra de vida dele sobe, em pixel, além da altura de tropa comum
## (24px acima do pé). O herói é bem mais alto que um esqueleto e a barra
## caía na cara dele.
## ver docs/notas/heroes__hero_lane_unit.md#barra-de-vida
@export_range(0.0, 60.0, 1.0, "suffix:px") var hp_bar_lift_px: float = 20.0
## Ele usa a barra da tropa ESPECIAL (larga, com moldura e tracinhos) em vez da
## barrinha da tropa comum — ele é a unidade mais cara do campo.
@export var hp_bar_especial: bool = true
## Selo com o NÚMERO do nível dele colado à esquerda da barra (ver HeroLevelBadge).
@export var level_badge_enabled: bool = true
@export_range(6, 24, 1, "suffix:px") var level_badge_font_size: int = 8
@export_range(0.0, 8.0, 0.5, "suffix:px") var level_badge_gap_px: float = 1.0
## Enquanto ele está na faixa, a PLACA (nome, ouro e cargas de interromper)
## some: em campo ele é uma tropa, não o herói do dock.
@export var hide_nameplate: bool = true
## E o INTERROMPER fica trancado: o herói não está em casa pra cancelar nada.
@export var blocks_interrupt: bool = true

@export_group("O corpo em campo")
## O corpo dele na faixa é a CENA pronta do herói (scenes/herois/.../
## <herói>_hero.tscn, um AnimatedSprite2D de verdade) em vez do recorte de
## folha quadro a quadro. Desligado, volta o desenho na unha — que é o que
## deixava a caminhada travada (ver scripts/heroes/hero_lane_body.gd).
@export var body_scene_enabled: bool = true
## Tamanho do corpo-cena em cima do tamanho de desenho do herói.
@export_range(0.25, 3.0, 0.05, "suffix:x o herói") var body_scene_scale: float = 1.0

@export_group("O contorno")
## Apagar o contorno colorido do herói enquanto ele está na faixa (pedido do
## usuário 2026-09-18: "pra ele se parecer melhor com as tropas"). Volta a
## acender sozinho quando ele sai.
@export var hide_outline: bool = true

@export_group("O núcleo")
## Ele pontua ao encostar no núcleo inimigo, como qualquer tropa? Desligado,
## ele só para na borda igual à TORRE MARCHANDO.
@export var scores_on_core: bool = true
## Dano EXTRA de núcleo por cima do que o nível dele já dá (o nível 4 clampa
## em 3 na conta de TroopMovement._score_on_core, então este campo é o que
## faz a chegada dele valer mais que a de uma tropa nível 3).
@export_range(0, 20, 1, "suffix:de dano") var core_damage_bonus: int = 2

@export_group("O fim")
## Ele sai de campo quando a virada fecha (ninguém mais brigando além dele),
## do mesmo jeito que a TORRE MARCHANDO — senão ele seguraria a virada
## sozinho, que é justo o problema que este redesenho veio resolver.
@export var leaves_when_field_clears: bool = true
## Campo limpo antes da hora (turno 2 ou 3, quase sem tropa): ele SEGUE
## marchando e cobra no núcleo em vez de voltar pra base na hora. A virada
## espera por ele.
@export var stays_to_score: bool = true
## O teto dessa corrida sozinho, em segundos. Estourou, ele volta pra base e a
## virada fecha — é o que impede a virada de ficar aberta se ele emperrar.
@export_range(2.0, 40.0, 0.5, "suffix:s") var solo_run_seconds: float = 12.0
## Segundos entre as varreduras de fim (nunca por quadro — regra do projeto).
@export_range(0.1, 3.0, 0.05, "suffix:s") var sweep_seconds: float = 0.5


## Nível com que ele desce na virada `turn` (ver level_by_turn).
func level_for_turn(turn: int) -> int:
	if not level_by_turn:
		return clampi(unit_level, 1, 4)
	if turn >= level4_from_turn:
		return 4
	if turn >= level3_from_turn:
		return 3
	if turn >= level2_from_turn:
		return 2
	return 1


## Vida e ataque do herói no nível `level`, na régua da tropa (ver hero_power_enabled).
func hero_hp_points(level: int) -> int:
	return [hero_level1_hp, hero_level2_hp, hero_level3_hp, hero_level4_hp][clampi(level, 1, 4) - 1]


func hero_attack_points(level: int) -> int:
	return [hero_level1_attack, hero_level2_attack, hero_level3_attack, hero_level4_attack][clampi(level, 1, 4) - 1]
