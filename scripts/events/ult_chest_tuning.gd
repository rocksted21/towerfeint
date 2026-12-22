extends Resource
class_name UltChestTuning
## ult_chest_tuning.gd — números do BAÚ DA ULTIMATE (ver scripts/events/ult_chest.gd).
## Tudo editável no Inspector em res://tuning/ult_chest_tuning.tres.
## ver docs/notas/events__ult_chest.md#cabecalho

## Desliga o baú inteiro (agenda, toque, IA e desenho).
@export var enabled: bool = true

@export_group("Agenda")
## Janelas de virada (de, até) — cada baú nasce numa virada SORTEADA dentro da
## sua janela, pra jogador experiente não decorar ("não pode ser número estático").
@export var windows: Array[Vector2i] = [Vector2i(3, 6), Vector2i(7, 12), Vector2i(13, 16)]
## Quantos baús a partida sorteia (entre min e max). Com menos baús que janelas,
## as janelas que ficam vazias também são sorteadas.
@export_range(0, 5, 1) var count_min: int = 2
@export_range(0, 5, 1) var count_max: int = 3
## Segundos de COMBATE até ele aparecer (relógio do jogo, acompanha o 3x).
@export_range(0.0, 20.0, 0.1) var delay_seconds: float = 4.0

@export_group("Prêmio (surpresa)")
## Peso de cada prêmio no sorteio. 0 tira o prêmio do baú.
@export_range(0, 10, 1) var weight_ult: int = 1
@export_range(0, 10, 1) var weight_gold: int = 1
@export_range(0, 10, 1) var weight_wave: int = 1
@export_range(0, 10, 1) var weight_forca: int = 1
@export_range(0, 10, 1) var weight_velocidade: int = 1
## Quantos usos de ULTIMATE o prêmio ULT dá.
@export_range(1, 3, 1) var ultimate_uses: int = 1
@export_range(5, 100, 5) var gold_amount: int = 30
## Nível das tropas da WAVE grátis (1-3) e quantas waves de 3 tropas.
@export_range(1, 3, 1) var wave_level: int = 1
@export_range(1, 3, 1) var wave_count: int = 1
## Valor do buff da CÉLULA DE FORÇA (o mesmo da célula de evento).
@export_range(1, 200, 1) var forca_value: int = 30
## Multiplicador da marcha da CÉLULA DE VELOCIDADE (1.5 = +50%).
@export_range(1.0, 3.0, 0.05) var velocidade_value: float = 1.5
## A palavra grande embaixo do ícone na revelação (curta: é celular).
@export var word_ult: String = "+1 ULTIMATE"
@export var word_gold: String = "+%d OURO"
@export var word_wave: String = "WAVE GRÁTIS"
@export var word_forca: String = "Tropas 30% + Dano"
@export var word_velocidade: String = "Tropas 50% + Velocidade"

@export_group("Revelação (time stop)")
## Duração inteira do congelamento: caça-níquel + prêmio parado + voo.
@export_range(1.0, 10.0, 0.1) var reveal_seconds: float = 6.6
## Quanto dela o rolo gira, e quanto o prêmio fica parado grande antes de voar.
@export_range(0.3, 5.0, 0.05) var reel_seconds: float = 2.6
@export_range(0.2, 5.0, 0.05) var land_seconds: float = 2.8
## Tamanho do ícone (px de tela) no rolo e no pouso.
@export_range(24.0, 160.0, 1.0) var reel_icon_px: float = 64.0
@export_range(1.0, 3.0, 0.05) var land_scale: float = 1.6
@export_range(16, 60, 1) var word_size: int = 36
## A linha de cima do prêmio: quem ganhou, na perspectiva de quem olha.
@export var reveal_you_text: String = "VOCÊ GANHOU"
@export var reveal_rival_text: String = "RIVAL GANHOU"
@export_range(16, 48, 1) var reveal_who_size: int = 26
## Altura (px de tela) do rolo acima do baú.
@export_range(0.0, 300.0, 1.0) var reel_lift_px: float = 110.0
## Altura do arco do voo até o destino.
@export_range(0.0, 400.0, 1.0) var flight_arc_px: float = 120.0
## Estouro no destino depois que o prêmio chega (segundos de parede).
@export_range(0.1, 2.0, 0.05) var burst_seconds: float = 0.5

@export_group("IA")
## Ganância-base ao abandonar ritual real: sem ritual vivo, a IA sempre pega;
## durante um ritual, a chance cai até este valor conforme a barra avança.
@export_range(0.0, 1.0, 0.05) var ai_greed: float = 0.7
## Quanto a IA demora pra reagir depois que o baú aparece (segundos de jogo).
@export_range(0.0, 10.0, 0.1) var ai_react_min: float = 0.8
@export_range(0.0, 10.0, 0.1) var ai_react_max: float = 2.5
## Lance da IA no leilão: sorteado nesta faixa e arredondado pro passo do leilão.
@export_range(0, 100, 5) var ai_bid_min: int = 5
@export_range(0, 100, 5) var ai_bid_max: int = 25

@export_group("Arte")
## Coluna da folha chests.png (0-9). A 3 é a do SAQUE; a 1 é o baú arcano de olho vermelho.
@export_range(0, 9, 1) var chest_column: int = 1
@export_range(8.0, 64.0, 1.0) var chest_size_px: float = 30.0
@export var chest_offset: Vector2 = Vector2(0.0, -4.0)
@export_range(0.0, 8.0, 0.5) var bob_px: float = 2.0
@export_range(0.0, 3.0, 0.05) var bob_hz: float = 0.6
## Tampa abrindo (linhas 1 -> 3 da folha) quando alguém leva, e o sumiço depois.
@export_range(0.1, 3.0, 0.05) var open_seconds: float = 0.6
@export_range(0.1, 3.0, 0.05) var fade_seconds: float = 0.5
## Anel no chão na cor de quem mandou buscar.
@export_range(4.0, 30.0, 0.5) var claim_ring_radius: float = 14.0
@export_range(1.0, 6.0, 0.5) var claim_ring_width: float = 2.5
## Tremida do "OU BLEFA, OU BAÚ" (toque recusado).
@export_range(0.0, 8.0, 0.5) var shake_px: float = 3.0
@export_range(0.05, 1.0, 0.05) var shake_seconds: float = 0.35

@export_group("Toque")
## Distância (células, Manhattan) do toque ao baú que ainda conta como tocar nele.
@export_range(0, 2, 1) var tap_reach: int = 1
## Frase do toque recusado por blefe de pé.
@export var lock_text: String = "OU BLEFA, OU BAÚ!"
## Tamanho da frase recusada, em vezes a letra dos avisos do tabuleiro.
@export_range(1.0, 4.0, 0.25) var lock_font_scale: float = 2.0

@export_group("Leilão")
@export var auction_title: String = "LEILÃO DO BAÚ SURPRESA"
@export_range(16, 48, 1) var auction_title_size: int = 34
@export_range(16, 36, 1) var auction_caption_size: int = 24
@export_range(20, 80, 1) var auction_bid_size: int = 56
@export_range(16, 40, 1) var auction_button_size: int = 28
## A regra do leilão, sempre na janela (era o modal "O Perdedor recebe o Gold
## que o outro apostou!!" do leilão antigo).
@export var auction_rule_text: String = "PERDEU? LEVA O LANCE DELE!"
@export_range(16, 40, 1) var auction_gold_size: int = 28
## Barra regressiva embaixo do OK: quando zera, valem os lances que estão na tela.
@export_range(3.0, 30.0, 0.5) var auction_seconds: float = 10.0

@export_group("Resultado do leilão")
## A faixa grande que diz quem levou, nos dois aparelhos, enquanto as moedas voam.
@export_range(1.0, 8.0, 0.1) var result_seconds: float = 3.2
@export var result_won_text: String = "VOCÊ LEVOU O BAÚ!"
@export var result_lost_text: String = "RIVAL LEVOU O BAÚ"
@export var result_tie_text: String = "EMPATE: NINGUÉM LEVA"
## "%d" = seu lance, depois o do rival.
@export var result_score_text: String = "VOCÊ %d x %d RIVAL"
## Linha de quem perdeu ("%d" = o lance do vencedor, que vem pra ele).
@export var result_loser_text: String = "+%d DO LANCE DELE"
@export var result_tie_line: String = "OS DOIS LANCES QUEIMAM"
@export_range(16, 48, 1) var result_title_size: int = 30
@export_range(16, 32, 1) var result_line_size: int = 20

@export_group("Depuração")
## Uma linha no log por EVENTO do baú (nasce, vai, leilão, revela). Nunca por quadro.
@export var debug_log: bool = false
