# Notas de `scripts/heroes/hero_swing_clock.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
hero_swing_clock.gd — O RELÓGIO DE UM GOLPE: quantos quadros tem a folha de
ataque do herói, QUAL deles é o do contato, e que quadro desenhar num dado
instante do golpe. Só conta — não desenha, não causa dano, não sabe o que é
ultimate.

─────────────── POR QUE ISTO EXISTE (2026-09-07) ───────────────
Pedido do usuário: "o herói bate e o efeito do ultimate vem depois (...)
quando bater o sétimo frame da animação, o efeito do ultimate dispara. São
quatro ou cinco ataques que ele faz, então cada ataque tem que respeitar o
sétimo da animação."

Antes disto havia DOIS relógios brigando: o efeito saía por TEMPO (a cada
TICK_INTERVAL da receita, ver hero_ultimate_system._run_strikes) e o sprite
corria SOLTO em loop pelo game.animation_clock. Como 9 quadros a 12 fps dão
0,75s e o intervalo do Gorlas é 0,689s, os dois deslizavam um sobre o outro
e o estouro caía ora antes ora depois do machado.

Agora existe UM relógio só: o motor marca o instante em que o golpe COMEÇA,
o quadro é uma conta a partir daí (`pose_frame`), e o efeito sai quando esse
quadro chega no do contato (`impact_delay`). Quem desenha e quem causa dano
leem a MESMA função — é isso que garante que efeito e machado sejam a mesma
coisa.

O quadro do contato é o mesmo de sempre (scripts/data/impact_frames.gd,
contado como o artista conta: começa em 1 — Gorlas = 7), e a folha pode ser
conferida quadro a quadro na cena do herói (scenes/herois/Orc/orc_hero.tscn)
ou na bancada (scenes/herois/HeroAnimLab.tscn).
```

<a id="impact-index"></a>
## `impact_index`

```
Índice (base 0) do quadro em que a arma encosta — a MESMA conta que o
renderer sempre fez: número anotado em ImpactFrames pro apelido de arte do
herói, ou 3/4 da folha (HERO_ATTACK_IMPACT_RATIO) pra quem não está na
tabela.
```
