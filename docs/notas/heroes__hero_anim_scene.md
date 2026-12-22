# Notas de `scripts/heroes/hero_anim_scene.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
hero_anim_scene.gd — o herói COMO CENA (uma por herói, geradas por
tools/build_hero_anim_scenes.py).

Pedido do usuário 2026-09-07: "não temos uma cena de um herói específico,
está tudo no código (...) preciso de uma cena de herói com todas as
animações — ataque, movimento, idle, morte, vitória, stun — os quatro
arquivos, mesmo que não funcione, pra você poder se basear; replica no
código".

─────────────────────── O QUE ELA É (E O QUE NÃO É) ───────────────────────
Ela NÃO entra na partida. Em jogo o herói continua sendo desenhado na unha
pelo MatchRenderer (_draw_hero / _draw_character_frame), recortando a mesma
folha quadro a quadro — zero nós, mesma folha servindo herói e tropa.

Esta cena é a FONTE DA VERDADE VISUAL: o mesmo SpriteFrames, o mesmo fps do
jogo (SPRITE_FPS = 12) e o mesmo quadro de impacto que impact_frames.gd
anota. Abra no editor, dê play, pare no quadro do contato — o que você vê
aqui é o que o renderer tem que reproduzir. Quando os dois discordarem, o
errado é o código.

─────────────────────── POR QUE ELA IMPORTA AGORA ───────────────────────
O efeito de ultimate estava saindo DEPOIS do golpe: o FX é disparado por
tempo (segundos de receita) enquanto o sprite acerta por QUADRO (o impacto
de impact_frames.gd). Com a cena na mão dá pra ler o instante certo em
segundos — `impact_time()` abaixo devolve exatamente isso — e alinhar o FX
nesse número em vez de no chute.

`ImpactPoint` (o Marker2D filho) é o outro lado da mesma conta: ONDE, em
pixels, a arma encosta no quadro do impacto. É de onde o FX do ultimate
deveria nascer. Arraste no editor até encostar na ponta do machado.
```

<a id="impact-frame-index"></a>
## `impact_frame_index`

```
Índice (base 0) do quadro em que o golpe acerta — MESMA conta do
MatchRenderer._hero_attack_impact_frame: número anotado em
impact_frames.gd, ou 3/4 da folha (HERO_ATTACK_IMPACT_RATIO) pra quem não
está na tabela. Fora de uma animação de ataque, devolve -1.
```
