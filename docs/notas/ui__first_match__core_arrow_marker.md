# ui/first_match/core_arrow_marker.gd

## cabecalho

A **setona da guia** (2026-09-09). Aponta a COISA da etapa, e quem diz o que
marcar é o coach (`marker_active` / `marker_world_rect` / `marker_color` /
`marker_button_rect`) — este arquivo não decide nada:

- `"spawn"`: o núcleo inimigo (`CoreHitbox.rect`), em vermelho;
- `"evolve"`: a primeira torre do jogador, em AZUL;
- `"interrupt"`: o ritual que o oponente está lançando + o **anel no botão
  INTERROMPER** do dock (`Button.get_global_rect`, coordenadas de tela) — o par
  "olhe isto / aperte aquilo".

Duas coisas: anéis pulsando saindo da moldura do hitbox do núcleo
(`CoreHitbox.rect`, a mesma verdade que a tropa persegue) e uma seta grande
batendo na direção dele, vinda do lado do meio da tela. Contorno preto por
baixo dos dois, senão some no cenário.

Relógio de PAREDE: nesta etapa o delta do `_process` chega zerado.

Knobs: subgrupo "Setona do núcleo inimigo" em `first_match_coach_tuning.gd`.
