extends Resource
class_name SlimeBossSuctionTuning
## slime_boss_suction_tuning.gd — números da SUCÇÃO do Slime Chefe (ver
## slime_boss_suction.gd), num Resource editável pelo Inspector (regra do
## projeto: valor de tuning vira .tres).
## Instância padrão em res://tuning/slime_boss_suction_tuning.tres.
## ver docs/notas/troops__slime_boss_suction_tuning.md#cabecalho

## Segundos entre uma sucção e a próxima. Ela é o "evento" do Chefe, não o
## ataque dele (o ataque é a Ninhada, que continua saindo no ritmo normal): se
## sair toda hora, deixa de ser evento e o campo vira um liquidificador.
@export_range(1.0, 30.0, 0.5) var cooldown: float = 7.0

## Quanto tempo a boca fica aberta puxando, em segundos. É a janela inteira: o
## que estiver dentro do raio no começo desliza pra boca durante ela.
@export_range(0.3, 4.0, 0.1) var suction_duration: float = 1.2

## Alcance da sucção, em grids. Pega dos DOIS times — aliado e inimigo (ver o
## cabeçalho do módulo pro porquê).
@export_range(0.5, 6.0, 0.1) var suction_radius: float = 2.6

## Quantos corpos ele consegue puxar por sucção, por visual_level (índice 0 =
## nível 1).
@export var victims_by_level: PackedInt32Array = PackedInt32Array([1, 2, 3])

## --- A BOCA (o pedido do "frame 5 volta pro 4") ------------------------ A animação…
## ver docs/notas/troops__slime_boss_suction_tuning.md#bloco-2
@export_range(0, 15, 1) var mouth_frame_a: int = 3
@export_range(0, 15, 1) var mouth_frame_b: int = 4
## Segundos em cada um dos dois quadros.
@export_range(0.02, 0.5, 0.01) var mouth_flap_interval: float = 0.09

## ONDE fica a boca, em pixels, contados do centro do corpo do Chefe (X positivo = à…
## ver docs/notas/troops__slime_boss_suction_tuning.md#mouth-offset
@export var mouth_offset: Vector2 = Vector2(34.0, 4.0)

## --- O CUSPE ----------------------------------------------------------
## Espera entre engolir e começar a cuspir (o instante de bochecha cheia).
@export_range(0.0, 2.0, 0.05) var spit_delay: float = 0.35

## Intervalo entre um corpo cuspido e o próximo.
@export_range(0.0, 1.0, 0.05) var spit_stagger: float = 0.18

## Tempo de voo do corpo cuspido, em segundos.
@export_range(0.1, 1.5, 0.05) var spit_travel_time: float = 0.45

## (O ARCO do cuspe não mora aqui: a altura vem da metadata "travel_arc_height" da…
## ver docs/notas/troops__slime_boss_suction_tuning.md#bloco-4

## Dano de cada corpo cuspido em quem ele acertar. Vale pros dois casos (corpo
## aliado ou inimigo): quem leva a paulada é o alvo, não o cuspido.
@export_range(0.0, 30.0, 1.0) var spit_damage: float = 4.0

## Fração da vida com que a SLIME ALIADA cuspida volta ao campo (ela não morre
## na boca — é reciclada, e continua lutando de onde caiu). O inimigo engolido
## não volta: pra ele, ser cuspido é o fim.
@export_range(0.1, 1.0, 0.05) var ally_return_hp_ratio: float = 1.0

## Alcance, em grids, que o corpo cuspido procura por um alvo. Sem ninguém, ele
## é arremessado pra frente assim mesmo (o aliado precisa cair em algum lugar).
@export_range(1.0, 10.0, 0.5) var spit_target_reach: float = 4.0
