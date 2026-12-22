extends Resource
class_name BeatAnnounceTuning
## beat_announce_tuning.gd — os números do ANÚNCIO DE VIRADA (2026-09-06).
## ver docs/notas/ui__beat_announce_tuning.md#cabecalho

@export_group("Tempo")
## Quanto o cartaz fica PARADO no meio da tela antes de partir. É o anúncio
## propriamente dito — o resto é só a viagem até o dock.
@export var hold_seconds: float = 0.95
## Quanto dura o voo até o compartimento do turno no dock direito.
@export var flight_seconds: float = 0.75
## Tempo de entrada (o cartaz abrindo) e de saída (ele fechando). Curtos: o
## cartaz precisa CHEGAR, não deslizar.
@export var open_seconds: float = 0.18
## Altura do arco do voo. Sem ele o número vai em linha reta e o movimento
## fica seco; com o arco ele é LANÇADO pro dock.
@export var arc: float = 46.0

@export_group("Cartaz")
## Corpo da palavra "TURNO", a legenda de cima.
@export var label_font_size: int = 15
## Corpo do NÚMERO no auge, no meio da tela. Ele encolhe até o tamanho do
## número parado no dock durante o voo.
@export var number_font_size: int = 52
## Corpo da palavra EVENTO que entra EMBAIXO do número quando a virada traz um
## evento de mapa (ver scripts/events/event_stage.gd). Menor que o número e
## maior que a legenda: ela é a segunda coisa que o olho lê, não a primeira.
@export var word_font_size: int = 30

## Respiro entre a legenda e o número.
@export var line_gap: float = 6.0
## Margem entre o texto e a borda da faixa escura.
@export var pad: Vector2 = Vector2(26.0, 12.0)
## Quanto o cartaz ESTOURA de tamanho ao nascer, antes de assentar em 1.0. É o
## soquinho que faz o olho ir até ele.
@export var pop: float = 0.14
## Quanto ele sobe (em pixel) enquanto assenta.
@export var rise: float = 10.0

@export_group("Cores")
## Fundo da faixa. Escuro e opaco o bastante pra o texto não competir com o campo de…
## ver docs/notas/ui__beat_announce_tuning.md#plate-color
@export var plate_color: Color = Color(0.03, 0.02, 0.07, 0.9)
## As duas réguas de ouro que fecham a faixa em cima e embaixo. São elas que
## fazem a coisa ler como PLACA e não como sombra atrás do texto.
@export var rule_color: Color = Color("ffd36b")
@export var rule_width: float = 2.0
## Quanto as réguas passam da faixa pros lados — o rabicho que dá largura ao
## anúncio sem precisar de uma faixa gigante.
@export var rule_overhang: float = 34.0
## Cor da legenda "TURNO".
@export var label_color: Color = Color(0.86, 0.80, 0.62, 0.92)
## Cor do número.
@export var number_color: Color = Color("ffd36b")
## Contorno preto atrás de tudo (o "ring" de NameplateText: a letra desenhada
## quatro vezes nas diagonais). A Press Start 2P é fina de traço e some em
## fundo claro sem isto — mesma razão do outline em UIKit.label.
@export var outline: float = 2.0
## Halo colorido em volta do número, por cima do contorno preto. Zero desliga.
@export var glow: float = 3.0
@export_range(0.0, 1.0, 0.05) var glow_alpha: float = 0.35
