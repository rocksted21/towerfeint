# Notas de `scripts/heroes/hero_ultimate_echo.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
hero_ultimate_echo.gd — o RASTRO do herói durante o ultimate: cópias
congeladas do quadro que ele está mostrando, apagando pra trás enquanto ele
avança pela lane. Pedido do usuário 2026-08-31 (2ª rodada de ajustes):
"deixar uns clones atrás, tipo o efeito que o orc tem quando começa a ficar
com pouca vida".

Esse efeito do orc é o ECO DA FÚRIA (ver scenes/effects/fury_echo.gd) — e é
exatamente o mesmo script que roda aqui: ele não desenha nada próprio, só
recebe um Sprite2D com uma textura e cuida de apagar/derivar/inchar. O que
muda entre os dois é de ONDE vem o quadro:
 - na tropa, o corpo é um AnimatedSprite2D de verdade e basta pedir a
   textura do frame atual (ver TroopVisuals._spawn_fury_echo);
 - o HERÓI não tem nó nenhum — ele é desenhado na unha pelo MatchRenderer a
   partir de uma folha de sprites (ver _draw_character_frame). Então aqui o
   eco é um Sprite2D com `region_rect` recortando a MESMA célula da folha
   que o renderer acabou de desenhar.

Por isso os argumentos são os mesmos que _draw_hero já tem na mão no frame:
quem chama é o próprio _draw_hero (uma linha), e o motor só decide QUANDO
(ver HeroUltimateSystem.wants_echo).
```

<a id="spawn"></a>
## `spawn`

```
`center`/`size`/`flip_h` são exatamente os que o renderer usou pra desenhar
o herói neste frame; `tint` é a cor de assinatura do herói (ver
HeroUltimates.COLORS) — o eco da tropa é laranja fixo porque descreve
FÚRIA, aqui ele descreve o golpe daquele herói.
```

<a id="bloco-3"></a>
## `bloco-3`

```
TUDO adiado: quem chama é o _draw() do herói (é lá que os números exatos
do quadro existem), e pendurar nó novo na árvore no meio do desenho é
pedir problema. call_deferred/set_deferred são despachados na ORDEM em
que entram na fila, então a sequência abaixo acontece certinho no fim do
frame: entra na árvore -> start() (que precisa da árvore pro create_tween)
-> a cor do herói por cima.
```

<a id="bloco-4"></a>
## `bloco-4`

```
Depois do start(): ele grava o laranja da fúria no modulate, e a cor do
herói tem que sobrescrever isso. O tween só anima o ALFA (e só amostra a
propriedade no primeiro passo dele, no frame seguinte), então mexer no
RGB agora não briga com ele.
```
