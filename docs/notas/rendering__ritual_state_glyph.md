# Notas de `scripts/rendering/ritual_state_glyph.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
ritual_state_glyph.gd — o SELO DE ESTADO do ritual sobre a torre: só EVOLUIR
tem selo — uma seta pra cima, dourada, SUBINDO E DESCENDO sozinha. É o
movimento que diz "está subindo de nível"; a seta parada some no meio do
resto do bloco.

2026-09-08, pedido do usuário: a palavra "Construindo"/"Evoluindo" que
piscava sobre o alvo foi DESLIGADA (BADGE_TUNING.show_ritual_action_word,
dormente — o código do texto continua lá em
MatchRenderer._draw_ritual_action_word). No lugar dela entra este selo, um
passo mais pra fora que o ícone de arquétipo (RitualTypeGlyph) na MESMA
pilha — pilha essa que é espelhada entre norte e sul (sul desce abaixo da
barra, norte sobe pra dentro).

2026-09-08, segundo passe: CONSTRUIR perdeu o selo (o martelo saiu do
projeto). Construir é o caso comum — quem não tem selo está construindo, e a
ausência lê mais rápido que um segundo desenho competindo com o ícone de
arquétipo logo acima. Sobrou o selo de EVOLUIR (real e blefe); captura,
profanação e hino seguem sem nada. Igual ao RitualTypeGlyph: cores originais
da arte, sem tinta de time, `alpha` é o pisca compartilhado com o resto do
bloco. Arte trocável no Inspector (TowerBadgeTuning.ritual_state_evolve_icon).

2026-09-15: a seta da evolução acompanha o progresso real do ritual (também
no blefe). Cresce suavemente até 1,5x e pisca variando a intensidade RGB/I,
sem reduzir a transparência. Em HDR 2D, o pico passa de 1.0; em LDR vai de
mais escura até branco. A partir de 70%, acelera e recebe clarão claro no
pico, inclusive em LDR/mobile. Os números do par continuam no tamanho original.
```

<a id="bob-offset"></a>
## `_bob_offset`

```
Deslocamento vertical do balanço, em px, pro instante atual. Negativo é pra
cima. Relógio de PAREDE (Time.get_ticks_msec) de propósito: o selo continua
flutuando com o mundo congelado — ver o bloco de fase de decisão, onde
`time_scale` vai a zero e o delta do _process morre.
```

<a id="construir-2026-09-16"></a>
## `construir` (2026-09-16)

```
CONSTRUIR voltou a ter selo. Pedido do usuário: "criar um ícone pra sinalizar
construção de torres, assim como a setinha piscando quando tá evoluindo, no
mesmo layout e paleta". O martelo (ui/icones/botoes_ui/ritual_estado_construir.png)
é 16×16 desenhado com as MESMAS 5 cores da seta (#0c0910 contorno, #fff0ba
brilho, #ffc74a ouro, #e99620 sombra, #a35a12 base) e passa pelo mesmo
RitualStateGlyph.draw: balanço, crescimento com o progresso e clarão no fim.
Knob: TowerBadgeTuning.ritual_state_build_icon (null volta ao "sem selo").
```
