extends Resource
class_name LoadingScreenTuning
## loading_screen_tuning.gd — ritmo das DUAS etapas da tela de loading
## (barra do jogo e barra do jogador), editável pelo Inspector em
## res://tuning/loading_screen_tuning.tres. Regra do projeto: valor de tuning
## vira Resource, nunca const no código.
## ver docs/notas/ui__loading__loading_screen_tuning.md#cabecalho

## Quantos quadros de respiro entre dois passos pesados da etapa 1.
@export var step_frames: int = 2

## Velocidade com que a barra ALCANÇA o alvo (fração da barra por segundo).
@export var bar_speed: float = 2.2

## Tempo MÍNIMO da etapa 1 na tela. Sem ele, num PC rápido a barra do jogo
## aparece e some no mesmo piscar e o jogador só vê um flash.
@export var min_stage_seconds: float = 0.8

## Quanto da barra do JOGADOR vale cada marco da conexão.
@export var peer_ratio_connected: float = 0.3
@export var peer_ratio_local_ready: float = 0.6

## Depois de quantos segundos esperando o outro jogador a tela solta a partida
## mesmo assim. 0 = espera pra sempre.
@export var peer_wait_timeout: float = 25.0

## ─────────── TELA DE ABERTURA (scenes/ui/BootLoading.tscn) ───────────
## Tempo MÍNIMO da abertura na tela. É o único lugar onde o jogador vê a marca
## do jogo antes do título, então ela não pode piscar e sumir.
@export var boot_min_seconds: float = 1.4

## Quanto tempo o nome fica sozinho, com a barra cheia, antes de abrir o
## título.
@export var boot_hold_seconds: float = 0.35

## Quanto tempo a placa "VAI!" (os dois prontos) fica antes da troca de cena.
@export var go_hold_seconds: float = 0.45

## Velocidade da pulsação do título e do rastro da barra.
@export var pulse_speed: float = 2.4
