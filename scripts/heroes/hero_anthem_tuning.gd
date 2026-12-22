extends Resource
class_name HeroAnthemTuning
## hero_anthem_tuning.gd — números do EMOTE DO HINO num Resource editável pelo
## Inspector (regra do projeto: valor de tuning vira .tres, não const espalhada
## pelo script — ver [[feedback_tunable_via_inspector]]). Instância padrão em
## res://tuning/hero_anthem_tuning.tres, carregada via preload em
## scripts/heroes/hero_anthem_system.gd. Mesmo padrão de EventGrabTuning /
## ver docs/notas/heroes__hero_anthem_tuning.md#cabecalho

## Turnos que o herói fica preso dançando depois de CHEGAR na célula. 1 = "o
## turno todo" ao pé da letra (chega numa virada, dança até a próxima). Sobe
## pra deixar o herói mais tempo exposto no centro.
@export_range(1, 5, 1) var hold_beats: int = 1

## ─────────────────── POSE DE DANÇA DO HERÓI ─────────────────── Multiplicador de…
## ver docs/notas/heroes__hero_anthem_tuning.md#dance-anim-speed
@export var dance_anim_speed: float = 1.0
## Altura (px) do balanço em Y do herói enquanto dança — sobe e desce no ritmo.
@export var dance_bob_height: float = 6.0
## Frequência (batidas por segundo) do balanço acima.
@export var dance_bob_speed: float = 1.6

## ─────────────────── DUPLA DE tocando.tscn ─────────────────── Posição do violonista…
## ver docs/notas/heroes__hero_anthem_tuning.md#guitarrista-offset
@export var guitarrista_offset: Vector2 = Vector2(-22.0, -8.0)
@export var dancer_offset: Vector2 = Vector2(20.0, -8.0)
## Escala aplicada nos dois NPCs (a arte base é 32x48 / 48x48).
@export var npc_scale: float = 1.0
## z_index dos NPCs (o busker antigo usava 2).
@export var npc_z_index: int = 2
