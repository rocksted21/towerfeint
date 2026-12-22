# hero_lane_body.gd — o corpo do herói em campo é a cena dele

## cabecalho
Quando o ULTIMATE bota o herói na faixa (ver `heroes__hero_lane_unit.md`), o
corpo dele parou de ser desenhado na unha.

**O que era (e por que travava).** `RenderHeroes._draw_hero` recortava a folha
de sprites quadro a quadro, e o índice do quadro saía de
`(animation_clock - started) * SPRITE_FPS`. `started` é reancorado toda vez que
a POSE muda — e na faixa a pose pisca o tempo todo (anda → pega par de briga →
anda de novo, a cada varredura). Resultado: a caminhada recomeçava no quadro 0
sem parar. Era esse o "travado", não a posição (essa já vinha contínua da tropa).

**O que é agora.** Uma instância da cena pronta do herói —
`scenes/herois/<Herói>/<herói>_hero.tscn`, a mesma que a bancada usa — dentro
da `HeroLayer`. O `AnimatedSprite2D` toca `walk_side` / `idle_side` /
`attack_side` em laço e o motor avança sozinho, junto de `Engine.time_scale`
(o 3x e a pausa continuam valendo sem código nenhum).

`RenderHeroes._draw_hero` sai cedo enquanto o corpo-cena está em campo, senão
haveria DOIS heróis no mesmo ponto. Fora da faixa nada muda: o herói do
tabuleiro continua desenhado como sempre.

## sync
Chamado por `HeroLaneUnit._drive_pose` a cada tick. Dois cuidados:
- `play()` só quando a animação MUDA. Chamar `play()` do mesmo nome todo quadro
  reiniciaria a animação — seria o mesmo travamento com outro nome.
- a posição vem de `HeroMotion.draw_pos` + `CENTER_LIFT` (−12 px), que é
  exatamente o centro que `_draw_hero` usava; o nó é `centered`.

`game.hero_animation` continua sendo escrito pela `HeroLaneUnit`: a placa de
nome, o retrato de rede e o desenho na unha (se o corpo-cena for desligado no
tuning) leem dali.

## tuning
`res://tuning/hero_lane_unit_tuning.tres`, grupo "O corpo em campo":
- `body_scene_enabled` — desligado, volta o desenho na unha.
- `body_scene_scale` — tamanho em cima de `MatchRenderer.HERO_DRAW_SIZE`.
