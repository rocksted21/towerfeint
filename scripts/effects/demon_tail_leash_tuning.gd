extends Resource
class_name DemonTailLeashTuning
## demon_tail_leash_tuning.gd — tuning do RABO DE DEMÔNIO da Torre Infernal
## MeleeBase (ver demon_tail_leash.gd). Instância em
## res://tuning/demon_tail_leash.tres, editável pelo Inspector (regra do
## projeto: valor de ajuste vira Resource, não const no código).
## ver docs/notas/effects__demon_tail_leash_tuning.md#cabecalho

@export_group("Repouso (a ponta girando)")
## Raio do giro da ponta em volta da base, parada, sem inimigo.
@export var idle_radius: float = 9.0
## Velocidade do giro, em rad/s.
@export var idle_speed: float = 2.2
## Quanto o raio "respira" durante o giro (0 = círculo perfeito, que lê
## mecânico demais pra uma coisa viva).
@export var idle_breath: float = 2.0

@export_group("Bote")
## Recuo ANTES do golpe (fração do caminho, negativa): a ponta se encolhe pra
## trás um instante antes de esticar. É a antecipação — sem ela o bote não
## tem peso, só teleporta.
@export var windup: float = 0.28
## Tempo desse recuo.
@export var windup_time: float = 0.05
## Tempo do bote em si, do recuo até encostar no alvo. Curto de propósito:
## é um chicote, não um braço.
@export var lash_time: float = 0.07
## Distância máxima que a ponta alcança, mesmo se o alvo estiver mais longe.
## Segurança visual: sem teto, um alvo distante estica o rabo pelo mapa.
@export var max_reach: float = 72.0
## Tempo até a ponta voltar a girar em repouso.
@export var recover_time: float = 0.24

@export_group("Corda")
## Em quantos pedaços a corda é quebrada pra desenhar. Abaixo de ~8 a
## ondulação vira zigue-zague de canto vivo.
@export_range(4, 40, 1) var rope_links: int = 14
## Espessura do traço quente (o de dentro).
@export var rope_width: float = 1.8
## Espessura do brilho por fora (desenhado antes, alpha baixo).
@export var rope_glow_width: float = 5.0
## Amplitude da ondulação perpendicular à corda, em pixels.
@export var wave_amplitude: float = 3.0
## Quantas ondas inteiras cabem na corda.
@export var wave_count: float = 1.6
## Velocidade com que a onda corre pela corda (rad/s).
@export var wave_speed: float = 6.0
## A onda é multiplicada por isto no auge do bote — o estalo do chicote.
@export var lash_wave_boost: float = 2.6
## Barriga que a corda faz pra baixo (gravidade fingida).
@export var sag: float = 3.0

@export_group("Ponta")
## Raio do miolo branco-quente.
@export var tip_radius: float = 2.4
## Raio do halo em volta.
@export var tip_glow: float = 6.5
## Quanto a ponta pulsa (0 = tamanho fixo).
@export var tip_pulse: float = 0.16

@export_group("Brasas")
## Rastro contínuo que a ponta larga enquanto gira.
@export var trail_amount: int = 8
## Estouro no instante em que a ponta encosta no inimigo.
@export var burst_amount: int = 14

@export_group("Cores")
## Miolo da ponta e das brasinhas correndo pela corda.
@export var color_core: Color = Color(1.0, 0.93, 0.72, 1.0)
## Corpo quente da corda.
@export var color_hot: Color = Color(1.0, 0.45, 0.12, 1.0)
## Halo externo — alpha baixo de propósito.
@export var color_glow: Color = Color(0.85, 0.18, 0.05, 0.3)

@export_group("Por nível")
## Multiplicador de tamanho (ponta, espessura, raio de repouso) por nível.
## Índice 0 = nível 1.
@export var level_scale: PackedFloat32Array = PackedFloat32Array([1.0, 1.18, 1.4])
## Multiplicador de alcance do bote por nível.
@export var level_reach: PackedFloat32Array = PackedFloat32Array([1.0, 1.1, 1.25])
## Quanto tempo a ponta fica CRAVADA no inimigo antes de voltar a girar,
## por nível. É o peso do golpe; no nível 1 é quase um toque.
@export var level_hold: PackedFloat32Array = PackedFloat32Array([0.05, 0.1, 0.2])


@export_group("Chicotes por nível")
## Quantos chicotes a torre tem em cada nível (2026-09-16: 1/2/3). Em repouso
## eles giram espalhados em volta da base, nunca um em cima do outro.
@export var whips_by_level: PackedInt32Array = PackedInt32Array([1, 2, 3])
## No ataque, um chicote por vez: a rajada se espalha por esta fração da
## recarga (1.0 = o último bate logo antes da próxima rajada). Ver
## infernal_altar_whips.gd.
@export_range(0.1, 1.0, 0.05) var whip_spread_of_cooldown: float = 0.8
## Liga: o dano da tabela é repartido entre os chicotes (mesmo dano total,
## só mais golpes). Desliga: cada chicote bate o golpe inteiro.
@export var split_damage_between_whips: bool = true


func whips_for_level(level: int) -> int:
	if whips_by_level.is_empty():
		return 1
	return maxi(whips_by_level[clampi(level - 1, 0, whips_by_level.size() - 1)], 1)


## Leitura segura das tabelas por nível (nível 1..3 -> índice 0..2).
func for_level(values: PackedFloat32Array, level: int, fallback: float) -> float:
	if values.is_empty():
		return fallback
	return values[clampi(level - 1, 0, values.size() - 1)]
