extends Resource
class_name AuctionPayoutTuning
## auction_payout_tuning.gd — os números da CENA DE PAGAMENTO DO LEILÃO
## (2026-09-08), num Resource editável pelo Inspector (regra do projeto: valor
## de tuning vira .tres, não const espalhada). Instância padrão em
## res://tuning/auction_payout_tuning.tres.
## ver docs/notas/match__auction_payout_tuning.md#cabecalho

## Duração do congelamento da cena, em segundos. O usuário pediu "uns 4".
@export var freeze_seconds: float = 4.0
## Empate (os dois lances queimam): pausa MAIS CURTA, sem rio — só as moedas
## caindo pra fora das duas placas e um baque duplo.
@export var burn_freeze_seconds: float = 1.6

## ─────────────────── O RIO DE MOEDAS ─────────────────── Quantas moedas o rio mostra…
## ver docs/notas/match__auction_payout_tuning.md#coin-min
@export var coin_min: int = 4
@export var coin_max: int = 20
## Lance (em ouro) que já satura em coin_max. Acima disso continua coin_max.
@export var coin_saturation_bid: int = 60

## Fração da janela de freeze usada pra LANÇAR moedas (o resto é a última moeda
## completando o voo + um respiro antes de descongelar).
@export var stream_fraction: float = 0.62
## Quanto dura o voo de UMA moeda, em segundos (relógio de parede).
@export var coin_flight_seconds: float = 0.5
## Altura do arco do voo, em pixels de mundo (a moeda sobe e desce).
@export var arc_height: float = 30.0
## Lado do sprite da moeda, em pixels de mundo. Subiu de 8 pra 20 em 2026-09-08
## ("aumente o tamanho da escala da moedinha que está sendo transferida porque
## está muito pequena") — a 8px ela sumia contra o campo.
@export var coin_size: float = 20.0
## Giro da moeda em voo, em voltas por segundo (só visual).
@export var coin_spin_hz: float = 1.4
## Dispersão aleatória do ponto de partida/chegada em cada placa (px), pra a
## pilha não sair de um pixel só.
@export var scatter: float = 5.0

## ─────────────────── SOM ─────────────────── Toca "UI/Moeda" (play_ui_local) a cada…
## ver docs/notas/match__auction_payout_tuning.md#sound-every
@export var sound_every: int = 2
## Teto de sons de moeda por frame (um frame lento não deve disparar 10 de uma
## vez).
@export var sound_max_per_frame: int = 2

## ─────────────────── POUSO ───────────────────
## Raio do brilho que pisca na placa do perdedor a cada moeda que chega.
@export var land_flash_radius: float = 7.0
@export var land_flash_seconds: float = 0.22
