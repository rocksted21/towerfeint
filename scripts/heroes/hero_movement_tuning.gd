extends Resource
class_name HeroMovementTuning
## hero_movement_tuning.gd — os números de COMO O HERÓI SE MOVE, num Resource
## editável pelo Inspector (regra do projeto: valor de tuning vira .tres, não
## const espalhado pelo script — mesmo padrão de HeroNameplateTuning/
## TroopVisualTuning). Instância padrão em
## res://tuning/hero_movement_tuning.tres.
## ver docs/notas/heroes__hero_movement_tuning.md#cabecalho

## ─────────────────────── CAMINHADA NORMAL ─────────────────────── Segundos que o…
## ver docs/notas/heroes__hero_movement_tuning.md#step-seconds
@export var step_seconds: float = 0.113
## Multiplicador SÓ da animação de caminhada (pernas/ciclo do sprite), aplicado sobre…
## ver docs/notas/heroes__hero_movement_tuning.md#walk-anim-speed
@export var walk_anim_speed: float = 2.8
## De quantas em quantas células o PASSO toca (ver ritual_system._start_hero_walk /…
## ver docs/notas/heroes__hero_movement_tuning.md#step-sound-every
@export var step_sound_every: int = 2

## ──────────────── INVESTIDA DO INTERROMPER (time stop) ────────────────
## Duração BASE da investida, em segundos de relógio de parede (o mundo está
## em Engine.time_scale = 0 durante ela — ver InterruptDash).
@export var dash_seconds: float = 0.34
## Acréscimo por célula de distância, pra um alvo do outro lado do mapa não
## virar um borrão de um frame só. O total é limitado por dash_seconds_max.
@export var dash_seconds_per_cell: float = 0.014
@export var dash_seconds_max: float = 0.62
## Curva da investida: 1 = velocidade constante, >1 = sai como um tiro e
## desacelera na chegada (é o que lê como "raio", e o que deixa o último
## quadro parado em cima do alvo antes do golpe).
@export var dash_ease: float = 2.2
## Pausa em cima do alvo, DEPOIS de chegar e antes da cena de cancelamento começar.
## ver docs/notas/heroes__hero_movement_tuning.md#dash-hold-seconds
@export var dash_hold_seconds: float = 0.18
## Velocidade PRÓPRIA por herói (2026-09-05, ideia do usuário: "cada um dos heróis tem…
## ver docs/notas/heroes__hero_movement_tuning.md#dash-seconds-by-hero
@export var dash_seconds_by_hero: Dictionary = {}

## ─────────────────── RASTRO DA INVESTIDA (clones) ─────────────────── Cópias…
## ver docs/notas/heroes__hero_movement_tuning.md#ghost-count
@export var ghost_count: int = 9
## Quanto tempo cada clone leva pra apagar, contado de quando o herói passou por…
## ver docs/notas/heroes__hero_movement_tuning.md#ghost-life
@export var ghost_life: float = 0.2
## Opacidade com que o clone NASCE. Ele nasce exatamente embaixo do herói (que
## o cobre), então nascer opaco não pipoca — o que se vê é ele já apagando.
@export var ghost_alpha: float = 0.42
## Cada clone INCHA um tiquinho enquanto apaga — dissipa como fumaça em vez de
## piscar (mesmo truque do GROW do eco de fúria do orc).
@export var ghost_grow: float = 0.1
## Cor do rastro: por padrão a ASSINATURA do herói (HeroUltimates.COLORS — o ouro do…
## ver docs/notas/heroes__hero_movement_tuning.md#ghost-use-hero-color
@export var ghost_use_hero_color: bool = true
@export var ghost_color: Color = Color(0.72, 0.86, 1.0)
## (Cada clone também congela o QUADRO do ciclo de corrida que o herói tinha naquele…
## ver docs/notas/heroes__hero_movement_tuning.md#streak-enabled
@export var streak_enabled: bool = true
@export var streak_width: float = 2.4
@export var streak_alpha: float = 0.45
## Velocidade do ciclo de corrida DENTRO da investida, multiplicando
## walk_anim_speed. Ele está correndo mais que andando.
@export var dash_anim_speed: float = 2.0

## ─────────────── ESTACIONAR NO CANTO DO DOCK (2026-09-08) ─────────────── O herói…
## ver docs/notas/heroes__hero_movement_tuning.md#draw-lift
@export var draw_lift: float = -8.0

@export_group("Estacionar no dock")
@export var park_enabled: bool = true
## ONDE O HERÓI MORA, em CÉLULAS a partir do canto da fileira-cantinho…
## ver docs/notas/heroes__hero_movement_tuning.md#park-cell-blue
@export var park_cell_blue: Vector2i = Vector2i(-1, 0)
## Espelho do de cima pro herói VERMELHO (que mora na coluna COLS-2, lado
## direito): x com o sinal trocado, pra ele sair pro lado de fora do campo dele.
@export var park_cell_red: Vector2i = Vector2i(1, 0)
