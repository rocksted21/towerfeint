extends Resource
class_name WarHeroTuning
## war_hero_tuning.gd — os números do HERÓI DE GUERRA (ver
## scripts/match/war_hero.gd) num Resource editável pelo Inspector.
## Instância padrão em res://tuning/war_hero_tuning.tres.
## ver docs/notas/match__war_hero.md#tuning

## Desligado = ninguém ganha coroa, e o jogo volta a ser o de antes.
@export var enabled: bool = true

## Quantas brigas a tropa precisa vencer (matar o inimigo com o próprio golpe
## ou tiro) pra ganhar a coroa.
@export_range(1, 6, 1) var wins_to_crown: int = 2

## Pontos A MAIS que a coroada tira do núcleo quando pontua.
@export_range(0, 5, 1) var bonus_core_damage: int = 1

## A coroada que pontua volta coroada na próxima leva da torre que a soltou,
## no lugar de um recruta novo. Desligado, a coroa acaba quando ela pontua.
@export var return_on_score: bool = true


@export_group("Coroa")
## PNG da coroa (a do pack de tesouro do CraftPix). Vazio = a coroa é
## desenhada em código (ouro chapado, pedra na cor do time).
@export var crown_texture: Texture2D = null

## Tamanho em pixels do campo, antes da escala do corpo. O PNG é 17×15 —
## manter a proporção, senão a coroa sai torta.
@export_range(6.0, 60.0, 1.0) var crown_width: float = 11.0
@export_range(4.0, 40.0, 1.0) var crown_height: float = 10.0

## Quanto a coroa flutua acima do pé da tropa. Multiplica pela escala do corpo
## (nível e especial), então tropa maior leva a coroa mais alto sozinha.
@export_range(10.0, 80.0, 1.0) var lift: float = 13.0

## Deslocamento fino em pixels, por cima do lift. X positivo = direita,
## Y positivo = desce. Não escala com o corpo — é ajuste fixo de posição.
@export_range(-40.0, 40.0, 1.0) var offset_x: float = 0.0
@export_range(-40.0, 40.0, 1.0) var offset_y: float = 0.0

## A coroa cresce junto com o corpo? 0 = tamanho fixo pra todo nível.
@export_range(0.0, 1.0, 0.05) var scale_with_body: float = 0.0

## Balanço leve pra cima e pra baixo.
@export_range(0.0, 6.0, 0.25) var bob_amplitude: float = 1.5
@export_range(0.0, 10.0, 0.25) var bob_speed: float = 3.0

## O "pulo" de quando a coroa aparece.
@export_range(0.0, 1.5, 0.05) var pop_seconds: float = 0.35
@export_range(1.0, 2.5, 0.05) var pop_overshoot: float = 1.5

@export var gold: Color = Color("f4c542")
@export var outline: Color = Color("3a2410")
@export_range(0.5, 4.0, 0.5) var outline_width: float = 2.0
## A pedra do meio pega a cor do time; desligado, fica vermelha.
@export var gem_uses_team_color: bool = true


@export_group("Placa +1")
## A placa "+1 HERÓI DE GUERRA" quando a coroada pontua. Desligado = só o
## número normal do núcleo.
@export var banner_enabled: bool = true

## Tempo de leitura, em segundos de RELÓGIO DE PAREDE (o 3x não encurta).
@export_range(1.0, 6.0, 0.1) var banner_seconds: float = 3.0
@export_range(0.1, 1.0, 0.05) var banner_open_seconds: float = 0.45
@export_range(0.1, 1.0, 0.05) var banner_close_seconds: float = 0.4
## Respiro depois de um palco com névoa (level up da Forja, evento...) antes
## da placa entrar. Placa no ar quando o palco começa sai e volta depois dele.
@export_range(0.0, 3.0, 0.1) var banner_stage_gap_seconds: float = 1.0

## Deslocamento vertical a partir do CENTRO da tela. Negativo sobe.
@export_range(-300.0, 300.0, 2.0) var banner_nudge_y: float = -40.0

## REGRA ZERO: não cabe grande = resume o texto, nunca encolhe a fonte.
@export var banner_points_text: String = "+1"
@export var banner_title_text: String = "HERÓI DE GUERRA"
@export_range(28, 96, 1) var banner_points_size: int = 48
@export_range(18, 40, 1) var banner_title_size: int = 22
## Linha de abates embaixo da fita: quantas tropas o herói já executou
## (conta desde antes da coroa e segue quando ele volta pela torre). Vazio = sem linha.
@export var banner_kills_text: String = "%d ABATES"
@export_range(14, 32, 1) var banner_kills_size: int = 20

## A coroa da placa: o PNG GRANDE do pack (17×15), em múltiplo inteiro
## (pixel nítido). Vazio = usa a mesma do campo.
@export var banner_crown_texture: Texture2D = null
@export_range(1, 8, 1) var banner_crown_zoom: int = 4

## Raios de luz girando atrás da coroa.
@export_range(0, 24, 1) var banner_ray_count: int = 12
@export_range(40.0, 400.0, 5.0) var banner_ray_length: float = 150.0
@export_range(0.0, 2.0, 0.05) var banner_ray_speed: float = 0.35
@export_range(0.0, 1.0, 0.02) var banner_ray_alpha: float = 0.22

@export var banner_gold: Color = Color("ffd257")
@export var banner_cream: Color = Color("fff4d6")
## A faixa pega a cor do time escurecida por este tanto (0 = cor pura).
@export_range(0.0, 0.9, 0.05) var banner_ribbon_darken: float = 0.45
