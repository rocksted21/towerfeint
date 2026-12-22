@tool
extends Resource
class_name HeroUltimateStageTuning
## hero_ultimate_stage_tuning.gd — A MOLDURA DA CENA DO ULTIMATE (2026-09-18,
## pedido do usuário: "teríamos que mexer no visual do ult também, deixar mais
## contido, pensado pra fazer em uma lane só").
##
## Eram const dentro de hero_ultimate_stage.gd. Viraram Resource porque o
## "quanto contido" é comparação na tela, não número que se acerta de primeira
## — e regra da casa é que valor de tuning se ajusta no Inspector com o jogo
## rodando (ver [[feedback_tunable_via_inspector]]).
##
## O DEFAULT JÁ VEIO MAIS CONTIDO que o de antes: zoom 1,85 -> 1,55, véu de
## chegada 1,0 -> 0,82 e tarja 0,105 -> 0,072. O golpe agora cai numa FAIXA
## só, e a moldura de "a tela inteira parou" era grande demais pro tamanho do
## que acontece. Os números antigos estão em cada campo, pra voltar é um
## arrastão de slider.
## Instância padrão em res://tuning/hero_ultimate_stage_tuning.tres.
## ver docs/notas/heroes__hero_ultimate_stage_tuning.md#cabecalho

@export_group("Câmera")
## Zoom RELATIVO ao de repouso (game.camera_base_zoom, hoje 2.0). Antes: 1.85.
@export_range(1.0, 3.0, 0.01, "suffix:x") var zoom_entry: float = 1.55

@export_group("Véu (dessaturação do fundo)")
## Cheio na chegada. Antes: 1.0 — a tela inteira virava cinza.
@export_range(0.0, 1.0, 0.01) var veil_entry: float = 0.82
## Leve durante o golpe: o mundo volta a ter cor e o herói continua sendo o
## ponto mais aceso. Antes: 0.34.
@export_range(0.0, 1.0, 0.01) var veil_show: float = 0.26

@export_group("Tarjas de cinema")
## Altura de cada tarja em fração da tela. É o sinal mais barato de "isto é
## uma cena". Antes: 0.105. Zero tira as tarjas de vez.
@export_range(0.0, 0.25, 0.001) var letterbox_ratio: float = 0.072
## Segundos que elas levam pra entrar e sair. Antes: 0.22.
@export_range(0.05, 1.0, 0.01, "suffix:s") var letterbox_slide: float = 0.22

@export_group("Holofote")
## Raio do círculo aceso em volta do herói, em pixel de mundo. Antes: 58.
@export_range(16.0, 160.0, 1.0, "suffix:px") var spotlight_radius: float = 50.0
## Quanto a borda dele esfuma. Antes: 52.
@export_range(4.0, 160.0, 1.0, "suffix:px") var spotlight_edge: float = 46.0

@export_group("Tremor")
## Teto do tremor em pixel de MUNDO (32 = uma célula inteira). Antes: 7.0.
@export_range(0.0, 20.0, 0.5, "suffix:px") var shake_max: float = 5.5

@export_group("Repetição (ULT sem limite)")
## Cena inteira (card + música + tela parada) só no 1º ULT de cada time; do 2º em
## diante, balão com o nome do golpe e ele desce andando. ver docs/notas/heroes__hero_ultimate_repeat.md
@export var full_show_first_only: bool = true
@export_range(0.5, 6.0, 0.1, "suffix:s") var repeat_call_seconds: float = 2.4
@export_range(16, 32, 1) var repeat_call_font_size: int = 18
## Ponta do rabinho a partir do centro do herói (negativo = acima), igual à skill.
@export var repeat_call_lift: Vector2 = Vector2(0.0, -44.0)
