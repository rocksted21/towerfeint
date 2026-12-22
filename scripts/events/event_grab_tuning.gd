extends Resource
class_name EventGrabTuning
## event_grab_tuning.gd — os números da COMEMORAÇÃO DE EVENTO (2026-09-05), num
## Resource editável pelo Inspector (regra do projeto: valor de tuning vira
## .tres, não const espalhada — mesmo padrão de HeroMovementTuning /
## HeroNameplateTuning). Instância padrão em
## res://tuning/event_grab_tuning.tres.
## ver docs/notas/events__event_grab_tuning.md#cabecalho

## Duração do congelamento da comemoração, em segundos. O usuário pediu "~2s".
@export var freeze_seconds: float = 2.0

## ─────────────────── ARTE ACIMA DA CABEÇA ─────────────────── Deslocamento (em…
## ver docs/notas/events__event_grab_tuning.md#icon-offset
@export var icon_offset: Vector2 = Vector2(0.0, -72.0)
## Fração do congelamento gasta na "subida" da arte (escala 0→1 com um leve
## exagero no fim). Depois disso ela fica parada até o fecho.
@export var icon_rise_fraction: float = 0.28
## Quanto a arte PASSA de 1.0 no pico da subida antes de assentar (o
## "ease-out-back" — dá o plim de conquista). 0 = sobe seca até 1.0.
@export var icon_overshoot: float = 0.35
## Fração FINAL do congelamento em que a arte encolhe/some (0 = fica até o
## corte). Some junto com o descongelamento.
@export var icon_exit_fraction: float = 0.18

## ─────────────────── MARCADOR DO CHÃO ───────────────────
## Fração do congelamento em que o ícone do tile no chão vai de alfa 1 → 0. O
## usuário: "o ícone do tile no mapa vai sumir em alpha".
@export var marker_fade_fraction: float = 0.45

## ─────────────────── POSE DE VITÓRIA DO HERÓI ───────────────────
## Altura (px) do pulinho de comemoração no primeiro quique.
@export var hop_height: float = 12.0
## Quantos quiques ao longo do congelamento (cada um menor que o anterior).
@export var hop_count: float = 2.0
## Achatamento no toque do chão (squash): 0 = nenhum, 0.12 = 12% mais baixo/largo
## no instante do pouso de cada quique.
@export var hop_squash: float = 0.12
## O herói também cresce um tiquinho durante a comemoração (destaque), some no
## fecho junto com tudo.
@export var hero_grow: float = 0.06
## Velocidade do ciclo de "attack" na pose de vitória (multiplica SPRITE_FPS).
## O mundo está congelado (game.animation_clock parado), então o quadro sai do
## relógio de parede da janela de congelamento. Baixo = pose mais contemplativa.
@export var victory_anim_speed: float = 0.5

## ─────────────────── ESTOURO NO CHÃO ───────────────────
## Anel de choque procedural saindo da célula no início do congelamento (além
## do que a cena EventGrabCelebration.tscn tiver). Desligue pra usar só a cena.
@export var burst_enabled: bool = true
@export var burst_radius: float = 34.0
@export var burst_width: float = 3.0
@export var burst_seconds: float = 0.45
