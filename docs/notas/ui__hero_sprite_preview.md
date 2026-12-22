# Notas de `scripts/ui/hero_sprite_preview.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
hero_sprite_preview.gd — mostra um herói (HERO_AVATAR_ART, ver
scripts/data/hero_avatar_art.gd) animando dentro de um Control de UI,
fora de uma partida. Nasceu pra colocar o Zarak (infernal) rodando na
Title.tscn — "vamos ver como fica" — então tudo exportado pro Inspector
em vez de const (ver feedback_tunable_via_inspector), pra trocar herói/
animação/direção sem editar código.

Frame-stepping e a ordem de linha (0=sul, 1=norte, 2=lado) copiam
match_renderer._draw_character_frame/_direction_row — mesma convenção,
só que desenhado num Control (draw_texture_rect_region) em vez de
direto no Node2D da partida.

`play()`/`animation_finished` (2026-09-04): o card de escolha de herói
(hero_card.gd) precisa intercalar idle<->attack no hover/clique sem
"spamar" o attack sem parar — a política de QUANDO trocar é do chamador,
mas o "a animação de UMA passada terminou" só quem sabe é este nó (é ele
que conhece frame_count/SPRITE_FPS). Por isso o sinal mora aqui: o
chamador plugado nele decide o que vem a seguir, este nó só avisa.
```

<a id="play"></a>
## `play`

```
Troca de animação reiniciando o relógio (senão o frame inicial da nova
animação seria o índice "herdado" da anterior, quase sempre errado — as
animações não têm o mesmo frame_count). `do_loop = false` é o modo "toca
uma vez e avisa" que hero_card.gd usa pro attack/idle avulso do hover.
```
