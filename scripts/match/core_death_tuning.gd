extends Resource
class_name CoreDeathTuning
## core_death_tuning.gd — números da MORTE DO NÚCLEO (ver
## scripts/match/core_death_sequence.gd), num Resource editável pelo Inspector
## como manda a regra do projeto. Instância padrão em
## res://tuning/core_death_tuning.tres.
## ver docs/notas/match__core_death_tuning.md#cabecalho

## Desligue pra voltar ao comportamento antigo (painel na hora).
@export var enabled: bool = true
## Quanto tempo o tabuleiro fica na tela depois do golpe final, antes do painel subir.
## ver docs/notas/match__core_death_tuning.md#panel-delay
@export var panel_delay: float = 1.6
## Quantos estouros nascem em cima do núcleo, um atrás do outro.
@export var blast_count: int = 4
## Intervalo entre um estouro e o seguinte.
@export var blast_interval: float = 0.16
## Escala do primeiro estouro e quanto cada um cresce em relação ao anterior —
## a explosão ABRE, não repete do mesmo tamanho.
@export var blast_scale: float = 1.6
@export var blast_scale_step: float = 0.55
## Espalhamento aleatório de cada estouro em torno do núcleo, em pixels.
@export var blast_spread: float = 14.0
## Quantas vezes o pulso de dano do núcleo é reaplicado durante a sequência (ver…
## ver docs/notas/match__core_death_tuning.md#pulse-hits
@export var pulse_hits: int = 4
## Som do momento da morte.
## ver docs/notas/match__core_death_tuning.md#death-sound
@export var death_sound: String = "TimeStop"
