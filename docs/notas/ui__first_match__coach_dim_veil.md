# ui/first_match/coach_dim_veil.gd

## cabecalho

O VÉU ESCURO da aula do combate. Nasceu dentro da `CombatCallPlaque`
(2026-09-13) e saiu no mesmo dia: desenhado junto com a placa, ficava POR CIMA
do filminho e da setona e apagava justamente o que a aula manda olhar — "o
ícone do núcleo sumiu, o filminho sumiu de escurecimento".

Hoje é o **primeiro filho** do `FirstMatchCoachLayer` (tudo da aula desenha por
cima) e abre FURO nos recortes apontados:

- o alvo da setona no mundo (`coach.marker_world_rect()` passado pelo
  `get_global_transform_with_canvas` da partida) — só enquanto
  `coach.marker_active()`;
- o MENU DE CONTEXTO da torre, enquanto ele estiver aberto (`game.tower_menu`):
  a etapa EVOLUIR manda tocar na torre, e o quadrado do upgrade ficava no
  escuro junto com o resto (pedido do usuário 2026-09-13);
- o botão do dock que a etapa manda apertar (`coach.marker_button_rect()`, já em
  coordenadas de tela).

Cada furo cresce `dim_hole_pad` px pra o escuro não encostar na peça. A
janelinha do filminho NÃO precisa de furo: ela é desenhada depois.

O recorte em si é `CoachChrome.draw_dim(ci, tela, a, furos)` — véu em tiras
horizontais, cada tira pulando os pedaços protegidos. Sem shader, sem máscara.

A fade é a mesma da placa (`combat_call_active()`), no relógio de PAREDE — a
aula roda com `time_scale` 0.

Fotografar: `res://tools/CoachShot.tscn -- etapa=evolvemenu` (etapa EVOLUIR com
o menu aberto) e `etapa=spawn` (núcleo apontado + filminho).
