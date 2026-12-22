extends Resource
class_name TurnZeroTuning
## turn_zero_tuning.gd — o RITMO da abertura de partida (ver
## turn_zero_system.gd), 2026-09-03. Instância padrão em
## res://tuning/turn_zero_tuning.tres.
## ver docs/notas/match__turn_zero__turn_zero_tuning.md#cabecalho

## Desmarcar pula a abertura inteira: a partida abre como antes e TODOS os
## eventos voltam a rodar juntos (ver arcane_feint_match.turn_zero_event_id ==
## "all"). É o interruptor de emergência, e é o que o TUTORIAL usa.
@export var enabled: bool = true

## SPLASH herói vs herói, com o "VS" no meio.
## ver docs/notas/match__turn_zero__turn_zero_tuning.md#bloco-2
@export_range(0.5, 20.0, 0.1) var splash_seconds: float = 8.0

## APRESENTAÇÃO DOS HERÓIS (2026-09-03, pedido do usuário): cada herói ENTRA na tela…
## ver docs/notas/match__turn_zero__turn_zero_tuning.md#bloco-3
@export_range(0.0, 6.0, 0.05) var hero_cue_blue_seconds: float = 0.4
@export_range(0.0, 12.0, 0.05) var hero_cue_red_seconds: float = 4.0

## O TAMBOR entre um nome e o outro (2026-09-03, pedido do usuário: "tem um som de…
## ver docs/notas/match__turn_zero__turn_zero_tuning.md#bloco-4
@export_range(0.0, 12.0, 0.05) var hero_drum_seconds: float = 3.0

## ─────────────── CADÊNCIA LENTA (um herói fala mais que os outros) ───────────…
## ver docs/notas/match__turn_zero__turn_zero_tuning.md#slow-hero-id
@export var slow_hero_id: String = "slime"
@export_range(0.0, 12.0, 0.05) var slow_drum_seconds: float = 4.0
@export_range(0.0, 16.0, 0.05) var slow_cue_red_seconds: float = 6.0
@export_range(0.5, 24.0, 0.1) var slow_splash_seconds: float = 9.0

## Quanto dura a ENTRADA de cada herói (o deslize de fora da tela + o estalo
## branco apagando). Curto de propósito: é um soco, não uma transição.
@export_range(0.1, 2.0, 0.05) var hero_intro_seconds: float = 0.45

## MÚSICA da abertura. É o NOME DE UM NÓ MusicTrack em MusicManager.tscn (mesmo padrão…
## ver docs/notas/match__turn_zero__turn_zero_tuning.md#music-track
@export var music_track: String = ""

## SORTEIO: o "VS" some em alpha, o baú entra sacudindo e os nomes dos eventos
## passam por cima dele cada vez mais devagar, até parar num.
@export_range(0.5, 10.0, 0.1) var draw_seconds: float = 3.0

## O quanto do sorteio é FREADA (0.6 = os últimos 60%). É o que faz o resultado
## parecer sorteado em vez de escolhido.
@export_range(0.0, 1.0, 0.05) var draw_brake: float = 0.65

## RESULTADO: o baú cheio, o nome do evento e — embaixo — A REGRA EM ~5 PALAVRAS.
## ver docs/notas/match__turn_zero__turn_zero_tuning.md#bloco-7
@export_range(0.5, 12.0, 0.1) var result_seconds: float = 4.6

## PREPARAÇÃO: o timer curto antes da batida 1 (pedido do usuário 2026-09-03, "timer…
## ver docs/notas/match__turn_zero__turn_zero_tuning.md#bloco-8
@export_range(3.0, 40.0, 1.0) var prep_seconds: float = 12.0

## O SUMIÇO da tela de herói vs herói, em segundos (2026-09-03, pedido do usuário…
## ver docs/notas/match__turn_zero__turn_zero_tuning.md#bloco-9
@export_range(0.0, 4.0, 0.05) var outro_seconds: float = 0.8

## Quanto o jogo espera pela PRIMEIRA batida depois que a preparação acaba.
## ver docs/notas/match__turn_zero__turn_zero_tuning.md#bloco-10
@export_range(0.0, 10.0, 0.5) var first_beat_delay_seconds: float = 0.0

## Qual dos 10 baús da folha (res://tilesets/treasure-32x32-objects-and-icons…
## ver docs/notas/match__turn_zero__turn_zero_tuning.md#bloco-11
@export_range(0, 9, 1) var chest_column: int = 3

## ───────── A SOMBRA NA LANE DE COMBATE (ver turn_zero_lane_dim.gd) ─────────…
## ver docs/notas/match__turn_zero__turn_zero_tuning.md#prep-lane-dim-color
@export var prep_lane_dim_color: Color = Color(0.34, 0.34, 0.42, 1.0)

## Quanto o campo demora ACENDENDO de volta quando a partida começa. Em tween e
## não de um frame pro outro: a volta acontece junto da primeira batida, e o
## acender é parte do "vai".
@export_range(0.0, 3.0, 0.05) var prep_lane_dim_fade_seconds: float = 0.6
