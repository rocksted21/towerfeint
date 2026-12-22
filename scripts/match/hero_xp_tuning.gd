extends Resource
class_name HeroXpTuning
## hero_xp_tuning.gd — XP e NÍVEL DO HERÓI (2026-10-01, ver scripts/match/hero_xp.gd).
## Instância em res://tuning/hero_xp_tuning.tres.
## ver docs/notas/match__hero_xp.md#cabecalho

## Desligado = o nível volta a ser só relógio (HeroLaneUnitTuning.level_for_turn) e ninguém ganha XP.
@export var enabled: bool = true

@export_group("De onde vem o XP")
## Só viradas: ambos os heróis sobem juntos. ver docs/notas/match__hero_xp.md#progressao-sincronizada
@export var turns_only: bool = true
## Cada virada que passa (a 1ª vale 0).
@export_range(0, 10, 1) var xp_per_turn: int = 3
## ATAQUE que ACERTA a torre. Pancada que quica no escudo/defesa não dá nada.
@export_range(0, 30, 1) var xp_per_hit: int = 0
## Abate do herói em campo (ULTIMATE). Pouco de propósito: o ULT mata MUITO.
## ver docs/notas/match__hero_xp.md#numeros
@export_range(0, 10, 1) var xp_per_kill: int = 0

@export_group("Níveis")
## Quanto CUSTA cada nível: nv2 / nv3 / nv4. Cada um mais caro que o anterior (pedido dele 10-01).
@export var level_cost: Vector3i = Vector3i(12, 15, 18)
## Subiu de nível no meio do ULTIMATE: o herói em campo já fica mais forte (vida na mesma %).
@export var ult_levels_up_live: bool = true

@export_group("O que o nível faz")
## O dano do ATAQUE na torre escala com o nível do herói. Desligado = sempre o de nv1.
@export var attack_scales: bool = true
## Multiplicador do dano do ATAQUE no nv1 / nv2 / nv3 / nv4. Igual à vida da torre
## (1 / 1,5 / 2) = "mesmo nível, 2 ataques". ver docs/notas/match__hero_xp.md#dano
@export var attack_mult_by_level: Vector4 = Vector4(1.0, 1.5, 2.0, 2.5)
## ULT GRÁTIS (10-01, pra fechar a partida): chegou neste nível, ganha `free_ults` ULTIMATE sem
## mana — a carta acende com GRÁTIS no lugar dos pips. 0 = desligado.
## ver docs/notas/heroes__hero_ultimate_gift.md
@export_range(2, 4, 1) var free_ult_level: int = 4
@export_range(0, 5, 1) var free_ults: int = 1

@export_group("Quadro na base")
## O QUADRO do herói na base: selo do nível + barra de MANA + barra de XP embaixo dela.
@export var plate_enabled: bool = true
## Centro da barra de MANA do quadro, a partir da célula-casa (azul em cima, vermelho embaixo).
@export var frame_offset: Vector2 = Vector2(0.0, -41.0)
@export var frame_offset_red: Vector2 = Vector2(0.0, 37.0)
## A barra de mana do quadro fica SEMPRE à mostra (desligado = só enquanto enche, como antes).
@export var mana_always: bool = true
## Corpo do número dentro do selo, px de mundo (12 = 24 na tela, 3x a grade da fonte pixel = nítido).
@export_range(6, 24, 1, "suffix:px") var plate_font_size: int = 12
## Respiro entre o selo e as barras.
@export_range(0.0, 8.0, 0.5, "suffix:px") var bar_gap: float = 3.0
## Altura da barra de XP (a de mana é a da casa, `bar_size`) e o respiro entre as duas.
@export_range(1.0, 8.0, 0.5, "suffix:px") var xp_bar_height: float = 4.0
@export_range(0.0, 4.0, 0.5, "suffix:px") var xp_bar_gap: float = 1.0
## Moldura dourada do selo e cor do XP; miolo e trilho vazio OPACOS (nada de chão vazando).
@export var frame_color: Color = Color("f4d35e")
@export var fill_color: Color = Color("251e2c")
@export var pip_empty_color: Color = Color("4a4256")
## SUBIU DE NÍVEL: o selo do quadro incha e clareia por este tempo (relógio de parede).
@export_range(0.1, 3.0, 0.05, "suffix:s") var level_up_seconds: float = 1.0
@export_range(0.0, 1.5, 0.05, "suffix:x") var level_up_swell: float = 0.45
## XP CHEGOU na barra: ela pisca branco por este tempo.
@export_range(0.1, 2.0, 0.05, "suffix:s") var gain_flash_seconds: float = 0.35

@export_group("+XP no campo")
## "+5 XP" sobe de onde o XP saiu (herói no ataque, tropa no abate) e uma bolinha voa até a barra.
@export var popup_enabled: bool = true
## Corpo 12 = o mesmo do selo e do LEVEL UP (um atlas de glifo só pros três).
@export_range(6, 24, 1, "suffix:px") var popup_font_size: int = 12
@export_range(0, 8, 1) var popup_outline: int = 4
@export var popup_color: Color = Color("ffe27a")
@export_range(0.2, 3.0, 0.05, "suffix:s") var popup_seconds: float = 1.0
@export_range(0.0, 60.0, 1.0, "suffix:px") var popup_rise: float = 16.0
## Altura do "+XP" do ataque acima do pé do herói.
@export var popup_hero_lift: Vector2 = Vector2(0.0, -34.0)
## A bolinha sai depois deste tempo e leva `orb_seconds` até a barra (aí o XP entra na barra).
@export_range(0.0, 1.0, 0.05, "suffix:s") var orb_delay: float = 0.2
@export_range(0.1, 2.0, 0.05, "suffix:s") var orb_seconds: float = 0.6
@export_range(1.0, 8.0, 0.5, "suffix:px") var orb_size: float = 5.0

@export_group("LEVEL UP")
## Aviso simples à esquerda do contador de nível na base, alinhado ao número.
@export var level_up_text: String = "LEVEL UP"
## Texto do benefício do ULT grátis; não acrescenta uma linha ao aviso de LEVEL UP.
@export var free_ult_text: String = "ULT GRÁTIS!"
@export_range(6, 24, 1, "suffix:px") var level_up_font_size: int = 12
@export var level_up_color: Color = Color("ffd84a")
@export_range(0.5, 4.0, 0.1, "suffix:s") var burst_seconds: float = 1.8
## Som do LEVEL UP (provisório: portal do pack 8-bit). Vazio = mudo.
@export var level_up_sound: AudioStream = preload("res://audio/512 sounds] By Juhani Junkala/Movement/Portals and Transitions/sfx_movement_portal3.wav")
@export_range(-30.0, 10.0, 0.5, "suffix:dB") var level_up_volume_db: float = -4.0
