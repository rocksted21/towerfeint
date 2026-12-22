extends Node2D
## Marcador de DESTINO da rota do herói — o "anelzinho"/estouro no fim da
## linha tracejada que aparece quando você manda o herói fazer uma ação.
## ANTES era desenho procedural (`game.draw_arc` de raio 16) em MatchRenderer
## (_draw_queued_move_preview / _draw_active_routes); virou CENA editável a
## pedido do usuário 2026-08-27 (scenes/effects/RouteMarker.tscn).
## ver docs/notas/effects__route_marker.md#cabecalho

@onready var _ring: Line2D = get_node_or_null("Ring")
@onready var _particles: CPUParticles2D = get_node_or_null("CPUParticles2D")

## color = cor do time dono da ordem (a MESMA que o CastRing recebe: game.BLUE
## / game.RED, ou game.GOLD num interromper).
func apply(color: Color) -> void:
	if _ring != null:
		_ring.default_color = color
	# Mantém o alfa do .color do editor (o color_ramp continua multiplicando),
	# igual ao cast_ring.gd.
	if _particles != null:
		_particles.color = Color(color.r, color.g, color.b, _particles.color.a)
