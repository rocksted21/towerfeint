# Notas de `scripts/effects/route_marker.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
Marcador de DESTINO da rota do herói — o "anelzinho"/estouro no fim da
linha tracejada que aparece quando você manda o herói fazer uma ação.
ANTES era desenho procedural (`game.draw_arc` de raio 16) em MatchRenderer
(_draw_queued_move_preview / _draw_active_routes); virou CENA editável a
pedido do usuário 2026-08-27 (scenes/effects/RouteMarker.tscn).

Instanciado, posicionado e liberado por RitualSystem._sync_route_markers —
um nó por herói (game.route_marker_blue / game.route_marker_red). A linha
tracejada da rota continua sendo desenho procedural no MatchRenderer; só
este marcador do fim virou cena.

COR: sempre a mesma do CastRing (ver cast_ring.gd) — RitualSystem passa a
cor do time e este apply() pinta tanto um Line2D "Ring" quanto uma
CPUParticles2D, do mesmo jeito que o CastRing pinta os dele. Trocar a arte
no editor é seguro desde que os nós continuem com esses nomes/tipos.
```
