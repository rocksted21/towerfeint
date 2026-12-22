# Notas de `scripts/rendering/tower_hint_chips.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
tower_hint_chips.gd — os avisos que ficam PENDURADOS numa torre, agora como
SELO DE CANTO em vez de palavra (2026-09-05).

─── POR QUE deixou de ser texto ───
Prints do usuário: o "CAPTURÁVEL" da Forja atravessando a barra de vida do
herói parado ao lado dela, e a placa "AGENDADA: 1 Turno" caindo em cima do
rótulo de hover da torre. Nos dois casos a palavra estava voando ACIMA da
torre (foot.y - CELL*1.9), que é exatamente a faixa mais disputada do
tabuleiro: ali já moram a barra do CastRing, a palavra do ritual
("Evoluindo"), a bandeira de dono e a placa do herói de passagem.

A saída não foi empurrar mais alguns pixels (o histórico do arquivo é feito
disso: "-30 pra -34", "+14 no EVOLUÍVEL") e sim tirar a palavra da coluna
do meio: quem tem NÚMERO ou VERBO pra dizer (barra + palavra do ritual)
fica no meio; quem só diz "dá pra fazer isto aqui" virou um selo redondo no
canto superior direito da torre, que não disputa espaço com ninguém.

─── POR QUE ícone de AÇÃO e não um desenho novo ───
O selo de "capturável" é o MESMO PNG do botão CAPTURAR no dock da direita
(game.ACTION_ICONS.capture, ver TowerStats). Repetir o ícone é o que ensina
sozinho: o aviso na torre e o botão que se aperta viram a mesma coisa. O
"evoluível" NÃO tem botão de dock (evoluir sai do menu da torre), então ele
é desenhado em código — duas setas empilhadas, silhueta que não se confunde
com a seta única do capturar.

Números todos em res://tuning/tower_badge_tuning.tres.
```

<a id="view"></a>
## `view`

```
Presa na TELA, não no retângulo do tabuleiro (2026-09-05). A Forja mora na
fileira de cima, e a trava antiga (ORIGIN.y + margem) segurava o selo lá
embaixo, no meio do corpo da torre, brigando com a placa de ouro/vida do
herói — era o print do usuário. Acima do tabuleiro ainda há chão de cena
desenhado; quem sabe onde a tela realmente acaba é o renderer.
```

<a id="draw-aura"></a>
## `_draw_aura`

```
A AURA na cor do dono atrás do ícone: círculos concêntricos do maior (quase
transparente) pro menor (mais forte), o que dá um degradê macio saindo de
trás do desenho em vez de um anel com borda. Sem shader de propósito — isto
roda dentro de uma _draw() de CanvasItem, não num nó com material próprio
como o contorno do herói.
```

<a id="draw-capture-hint"></a>
## `draw_capture_hint`

```
──────────────────── MARCA DE POSSE DA FORJA ────────────────────
A relíquia central (e qualquer torre que tenha nascido neutra) carrega este
selo a partida INTEIRA — não é mais só a dica "dá pra tomar aqui".

2026-09-05, pedido do usuário: "a bandeirinha de território da torre neutra,
vamos tirar ela, e fazer a torre ser sinalizada pelo próprio ícone de
Capturar que ela tem... quando tiver neutra deixa cinza e redonda, e quando
tiver capturada fica na cor do player que a capturou... e talvez transforma
o ícone que fica em torno dela pra bandeira que vamos remover, aí apontando
pro lado do P2 que domina além da cor". É exatamente o que esta função faz:
o PNG do botão CAPTURAR continua no meio (é ele que ensina qual botão
apertar), o ANEL diz de quem é, e a FLÂMULA diz pra que lado.

Duas coisas que a bandeirinha fazia e continuam vivas aqui, porque eram
boas: a captura em andamento nasce GRANDE e assenta conforme a barra enche
(piscando, com a cor derretendo pra do capturador), e o instante da captura
dá um estouro branco (game.capture_flag_flashes).
```

<a id="bloco-5"></a>
## `bloco-5`

```
PISCA SEMPRE, capturada ou não (2026-09-05, pedido do usuário: "quando
terminar de dominar a torre neutra, pode deixar piscando ainda, pra
indicar que é capturável sempre"). A Forja troca de dono a partida
inteira — quem a tomou também pode perdê-la — então o convite nunca
deixa de valer, só muda de destinatário. Antes o pisco parava assim
que ela deixava de ser capturável PELO TIME LOCAL, e ela virava um
enfeite parado justo pro jogador que tinha mais a perder ali.
```

<a id="draw-upgrade-hint"></a>
## `draw_upgrade_hint`

```
─────────────────────────── EVOLUÍVEL ───────────────────────────
Selo na PRIMEIRA torre de cada time (pedido do usuário 2026-09-05, depois
de ver um amigo se perder no meio da partida sem saber que dava pra evoluir
torre). Mira SEMPRE a mesma célula (game.first_blue_tower_cell/
first_red_tower_cell) até ela deixar de cumprir a condição — nível > 1
(o objetivo foi cumprido) ou a torre trocou de dono. Não reaparece em outra
torre: é dica de ONDE MEXER PRIMEIRO, não regra permanente como o
capturável da Forja.

Sai no TUTORIAL (que ensina isso com passos/seta próprios) e enquanto a
torre está em ritual (a barra do CastRing já ocupa a atenção ali).
```

<a id="draw-double-chevron"></a>
## `_draw_double_chevron`

```
Duas setas empilhadas apontando pra cima = "sobe de nível". Desenhadas em
código e não com PNG porque não existe botão de dock pra evoluir (a ação
sai do menu da torre) — não há ícone pra repetir, e uma silhueta de duas
pontas é o que garante que este selo nunca se confunda com o de capturar,
cujo PNG é uma seta ÚNICA.
```

<a id="draw-schedule-chip"></a>
## `draw_schedule_chip`

```
─────────────────────── ORDEM AGENDADA (carimbo) ───────────────────────
Substitui a placa "AGENDADA: 3 Turnos" em caixa preta (usuário 2026-09-05:
"achando bem feio"). O que muda:
  • some a MOLDURA fechada e a palavra — sobra ampulheta + o número, que é
    a única parte da placa que o jogador realmente lia;
  • o contraste INVERTE: chapa de ouro com tinta escura, em vez de texto
    claro em caixa preta. Isso o encaixa na mesma família do tracejado
    dourado que já cerca a célula alvo — os dois viram um carimbo só, em
    vez de "um contorno + um aviso de sistema por cima dele";
  • PRONTA (ordem já paga, sai na virada seguinte) perde o texto
    "PRONTA: PRÓXIMO TURNO" e vira o mesmo carimbo com um VISTO, pulsando.
    Só ela pulsa: é a única das duas que tem novidade.

Pra voltar ao texto antigo, TowerBadgeTuning.schedule_compact = false.

`anchor` já é o CENTRO final do carimbo em MUNDO — quem chama (MatchRenderer.
_schedule_chip_anchor) é que resolve o espelho norte/sul e soma o
schedule_offset. Antes essa soma vivia aqui e o carimbo saía sempre pra cima,
caindo em cima do tile nas torres do sul (print do usuário 2026-09-06).
```

<a id="convite"></a>
## `convite`

2026-09-25 (tela sem dock, `invite_tuning.enabled`): os selos passaram a obedecer o
CONVITE DA JANELA (ver `ui__board_ring__invite__invite_wave.md`).

- Forja: PARADA (sem o pisca eterno — "o que pisca sempre vira cenário") e só
  pula/pulsa na janela quando dá pra tomar e o ouro paga. Cor continua a do DONO.
- EVOLUIR: as duas setas vão em TODA torre sua que o ouro evolui, só na janela,
  pulando; a regra antiga (só a 1ª torre nv1, piscando pros dois lados) fica pra
  quando o convite está desligado (dock, aula).
