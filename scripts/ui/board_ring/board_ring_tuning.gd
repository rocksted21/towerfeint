extends Resource
class_name BoardRingTuning
## board_ring_tuning.gd — números do ANEL NO TABULEIRO (2026-09-24, a ideia do
## Kingdom Rush com desenho nosso): toca no chão/torre/herói e as opções abrem
## em volta dele.
## Instância em res://tuning/board_ring_tuning.tres.
## ver docs/notas/ui__board_ring__board_ring.md#cabecalho

## A CHAVE: ligado = anel no tabuleiro e as duas docks somem; desligado = a
## dock de antes, inteira, sem nada do anel.
@export var enabled: bool = true
## Ligado = a aula (TUTORIAL e partida de ensino) volta pra DOCK. Desde
## 2026-09-24 a guia sabe o anel (trava, setona e véu), então fica desligado.
@export var dock_in_tutorial: bool = false
## 2026-09-28: EVOLUIR e CONSTRUIR do anel selam direto, sem a barra
## VERDADE/MENTIRA em cima. Ligado = a barra volta (adormecida, não apagada).
@export var confirm_bar: bool = false

@export_group("Anel")
## Raio do círculo onde as opções pousam, em pixel de tela. Grande o bastante
## pro preço de cima não encostar na opção de baixo nas diagonais.
@export var ring_radius: float = 84.0
## Lado da placa de cada opção (quadrada, canto suave do kit). Dedo: nunca
## menos que ~56.
@export var option_size: float = 76.0
## A opção menor (VENDER): fica embaixo, longe do dedo que vai no ENVIAR.
@export var small_option_size: float = 60.0
## Canto da placa: o MESMO dos botões e cartões do jogo (UIKit.BLOCK_CORNER).
@export var option_corner: int = 14
## Lado do ícone na tela. Arte de 64 sai em 1x; a de 32 sai em 2x exato.
@export var icon_px: float = 64.0
## Preço embaixo da placa, numa plaquinha escura própria.
@export_range(16, 28, 1) var price_font_size: int = 18
## Respiro entre a placa e o preço ("o gold foi comido pelo ícone").
@export var price_gap: float = 8.0
## Ângulos (graus, 0 = direita, -90 = em cima) de cada anel, na ordem das opções.
## CONSTRUIR: base, elite, alcance, especial — nas quatro diagonais.
@export var build_angles: PackedFloat32Array = PackedFloat32Array([-135.0, -45.0, 135.0, 45.0])
## MINA DE OURO (10-02): a 5ª opção do CONSTRUIR, entre as duas de baixo (90 = embaixo).
@export var mine_angle: float = 90.0
## TORRE SUA: EVOLUIR, ENVIAR e VENDER. O ENVIAR aponta pro lado do inimigo
## (espelhado no vermelho); o VENDER fica embaixo.
@export var tower_angles: PackedFloat32Array = PackedFloat32Array([-90.0, 0.0, 90.0])
## ENVIAR TORRE no anel (2026-09-28: fora). Desligado = a opção sai e as outras
## ficam no mesmo lugar; o verbo e o código do ENVIAR seguem inteiros.
## ver docs/notas/ui__board_ring__board_ring.md#enviar-fora
@export var send_in_ring: bool = false
## HERÓI: ULTIMATE, EMOTE.
@export var hero_angles: PackedFloat32Array = PackedFloat32Array([-135.0, -45.0])
## FORJA: CAPTURAR.
@export var capture_angles: PackedFloat32Array = PackedFloat32Array([-90.0])
## BASE: AFIAR em cima, RECRUTAR pro lado do campo, GUARDAR embaixo — nas
## pontas do anel (em -60/60 as de cima/baixo tampavam o número do herói).
@export var base_angles: PackedFloat32Array = PackedFloat32Array([-90.0, 0.0, 90.0])
## Centro do anel da BASE em relação ao herói (pixel de tela, lado do campo;
## espelhado no vermelho): o anel abre AO LADO dele, sem cobrir o herói nem a
## plaquinha de ouro — o GUARDAR se decide olhando o ouro.
@export var base_ring_offset: Vector2 = Vector2(135.0, -10.0)
## Folga mínima entre o anel e a borda da tela (o anel escorrega pra dentro).
@export var screen_margin: float = 8.0
## Entrada do anel (escala + alfa), em segundos.
@export_range(0.0, 0.5, 0.01) var open_seconds: float = 0.12
## Opção sem efeito agora: alfa baixo = desligado (só com `disabled_grey` desligado).
@export_range(0.1, 1.0, 0.05) var disabled_alpha: float = 0.35
## TRANCADA = CINZA OPACA (2026-10-01, pedido dele: "não quero transparente"), como
## as cartas apagadas. O preço vermelho diz quando é o ouro que falta.
@export var disabled_grey: bool = true
## Cor que sobra na trancada (0 = cinza puro) e o brilho dela (<1 afunda um pouco).
@export_range(0.0, 1.0, 0.05) var locked_saturation: float = 0.0
@export_range(0.3, 1.2, 0.05) var locked_brightness: float = 0.7

@export_group("Construção")
## 2026-09-28: o anel da construção PENDURA no vão ao lado da zona, preso por um
## fio à coluna tocada, que fica à vista. Desligado = em volta do toque, como antes.
## ver docs/notas/ui__board_ring__board_ring.md#pendurado
@export var build_ring_hangs: bool = true
## Respiro entre a zona e o anel pendurado, em pixel de tela.
@export var hang_gap: float = 12.0
## Fio da coluna tocada até o aro do anel.
@export var tether_width: float = 3.0
## Os cantos dourados nascem deste tamanho (× a coluna) e TRAVAM nela.
@export_range(1.0, 3.0, 0.05) var lock_on_from: float = 1.8
## Quanto os cantos levam pra travar (0 = já nascem no lugar).
@export_range(0.0, 0.6, 0.01) var lock_on_seconds: float = 0.22

@export_group("Círculo")
## O CÍRCULO DE RITUAL (não a corrente do Kingdom Rush): aro fino na cor do
## time, um tracejado dourado por dentro, runas entre as opções e um fio do
## centro até cada opção.
@export_range(0.0, 1.0, 0.05) var circle_alpha: float = 0.9
@export var circle_width: float = 2.0
@export var dash_color: Color = Color(1.0, 0.83, 0.42, 0.7)
@export var dash_width: float = 2.0
## Distância do tracejado pra dentro do aro.
@export var dash_inset: float = 9.0
@export var dash_length: float = 7.0
@export var dash_gap: float = 7.0
## Losangos entre uma opção e a outra.
@export var rune_size: float = 5.0
## Fio do centro até cada opção.
@export_range(0.0, 1.0, 0.05) var spoke_alpha: float = 0.45
@export var spoke_width: float = 1.5

@export_group("Cores")
## Placa de cada opção.
@export var plate_color: Color = Color(0.1, 0.09, 0.14, 0.95)
@export var plate_border: float = 3.0
## Aro da opção de torre (os verbos usam a cor deles, ver ActionButtonAccent).
@export var build_accent: Color = Color(1.0, 0.83, 0.42)
@export var price_color: Color = Color(1.0, 0.83, 0.42)
## Fundo da plaquinha do preço.
@export var price_backdrop: Color = Color(0.03, 0.02, 0.06, 0.82)
## Os cantos em volta da célula/torre que o anel está servindo.
@export var target_color: Color = Color(1.0, 0.95, 0.7, 0.95)
@export var target_width: float = 3.0
## Marca da escolha GUARDADA (feita no combate, entra quando a janela abre).
@export var buffered_color: Color = Color(0.95, 0.72, 0.3, 0.95)

@export_group("Herói")
## Toque no herói: raio em pixel de MUNDO em volta do corpo.
@export var hero_hit_radius: float = 18.0
## Centro do corpo em relação à posição de desenho (o sprite sobe do pé).
@export var hero_hit_offset: Vector2 = Vector2(0.0, -10.0)

@export_group("Tela sem dock")
## O INTERROMPER no canto de baixo à DIREITA (polegar com o celular deitado):
## distância da borda direita e da de baixo, em pixel de tela — preso ao canto,
## vale pra qualquer largura de tela (a 960 virou 1080 em 2026-09-24).
@export var interrupt_corner_margin: Vector2 = Vector2(6.0, 16.0)
## Tamanho igual ao da dock: o vestuário (cargas, pulso) é o dela.
@export var interrupt_size: Vector2 = Vector2(100.0, 62.0)
## O ULTIMATE no canto de baixo à ESQUERDA (espelho do INTERROMPER, longe dele
## pra não apertar um no lugar do outro): distância da borda esquerda e da de baixo.
@export var ultimate_corner_margin: Vector2 = Vector2(6.0, 16.0)
## O relógio da janela de decisão vira a MOLDURA DA TELA esvaziando.
@export var timer_inset: float = 3.0
## RELÓGIO + VIRADA no meio do topo, com a ENGRENAGEM do lado (2026-09-29): as
## colunas das bordas ficam só com ouro/mana, núcleo e cartas. false = cantos de antes.
@export var top_bar_centered: bool = true
@export var top_bar_gap: float = 8.0
## CANTOS DE CIMA (2026-09-29): engrenagem + virada numa placa em cima do ouro do P1,
## o 2x em cima do ouro do P2; o relógio segue no meio. false = engrenagem no rodapé.
## ver docs/notas/ui__board_ring__gear_turn_plate.md
@export var gear_turn_corner: bool = true
## Faixa dos cantos: topo e altura (os dois painéis de ouro descem pra baixo dela).
@export var corner_top: float = 4.0
@export var corner_height: float = 52.0
## Corpo do número da virada na placa.
@export_range(16, 32, 1) var corner_turn_size: int = 20
## Largura da caixa do relógio quando a virada sai dela.
@export var clock_width: float = 76.0
@export var timer_corner_radius: float = 14.0

@export_group("Textos")
## A placa RITUAL DE TORRE da preparação, no lugar de "toque na torre da dock".
@export var call_body: String = "toque num lugar vazio"
@export var call_hint: String = "e escolha a torre"
