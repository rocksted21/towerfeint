extends Resource
class_name EmoteTuning
## emote_tuning.gd — número do COOLDOWN COMPARTILHADO do leque de emote (ver
## scripts/ui/emote_system.gd) num Resource editável pelo Inspector sem mexer
## em código (regra do projeto: valor de tuning vira .tres, não const espalhado
## pelo script — ver [[feedback_tunable_via_inspector]]). Instância padrão em
## res://tuning/emote_tuning.tres, carregada via preload em emote_system.gd —
## ver docs/notas/ui__emote_tuning.md#cabecalho

## Segundos que TODAS as reações ficam indisponíveis depois que qualquer uma é
## disparada. Pedido do usuário 2026-09-03: 6s, compartilhado.
@export_range(0.5, 20.0, 0.5) var shared_cooldown_seconds: float = 6.0
