# Notas de `scripts/ui/match_clock_dock.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
match_clock_dock.gd — o cronômetro e o contador de virada, agora DENTRO do
dock direito (2026-09-05, pedido do usuário: "essa caixa de contador de
tempo e turno dá pra gente pôr em alguma das docks né, tirando poluição
visual do jogo").

─── DE ONDE VEIO ───
Era uma placa flutuando no rodapé do TABULEIRO, desenhada em espaço de mundo
por scripts/rendering/match_clock_plate.gd (2026-09-01). Funcionava, mas
ocupava o único lugar da tela onde o jogo acontece: qualquer tropa ou torre
na fileira de baixo passava por trás dela. Os dois docks laterais existem
justamente pra carregar informação persistente — e o topo do RightDock (y
0–48, acima do Action_Feint) estava vazio desde que o 1x/3x saiu dali em
2026-08-31. É o espelho exato da linha de OURO no topo do LeftDock: recurso
de um lado, relógio do outro.

─── O QUE NÃO MUDOU ───
O número da virada continua NASCENDO GRANDE NO MEIO DA TELA e voando até o
compartimento dele — é isso que impede o anúncio de virar uma troca silenciosa
num canto do dock, que ninguém veria. Só o destino do voo mudou de lugar. Quem
desenha o voo é o scripts/ui/match_beat_flight.gd, um Control de tela cheia
irmão desta caixa; o DESTINO dele vem daqui (ver beat_slot_global). Os dois
têm que terminar no mesmo pixel e no mesmo tamanho de fonte, senão o pouso dá
um saltinho — é pra isso que beat_font_size existe.

─── A FONTE (2026-09-06) ───
Era ThemeDB.fallback_font — a Arial do sistema, num jogo inteiro de pixel
art. Passa a ser a fonte do TÍTULO (Press Start 2P, via NameplateText), a
mesma troca que a placa de nome do herói fez em 2026-09-04 pelo mesmo
motivo. Ela é mais LARGA que a fallback no mesmo corpo, então os tetos aqui
embaixo desceram junto — quem garante que cabe continua sendo o encolhimento
automático do _draw, não os números.

O número da virada também ganhou uma CÁPSULA atrás (ver _draw): relato do
usuário, "eu nem consigo ver o número do turno". Dois números claros lado a
lado no mesmo tom, separados só por um risco, não davam a leitura de "são
duas informações diferentes" — o fundo dá.
```

<a id="clock-px"></a>
## `clock_px`

```
ENCOLHER ATÉ CABER (2026-09-05). Os tamanhos lá em cima são o TETO, não a
verdade: com os corpos cheios o par "6:58" + "01" passa da largura da caixa
e o número da virada era desenhado FORA dela — no jogo aparecia só
"6:58 |", com o compartimento da direita vazio pra sempre. Medir e descer
de 1 em 1 resolve pra qualquer relógio ("10:00" é mais largo que "0:59") e
pra qualquer largura de dock, sem number mágico novo. Vale em dobro desde
que a fonte virou a Press Start 2P, que é mais larga no mesmo corpo.
```

<a id="beat-font-size"></a>
## `beat_font_size`

```
Tamanho da fonte do número parado — o voo termina exatamente neste tamanho.
É o valor DEPOIS do encolhimento automático (ver _draw): devolver o teto aqui
faria o número pousar maior do que o que fica na caixa, com um pulo no
último frame.
```

<a id="clock-color"></a>
## `_clock_color`

```
Branco de sempre; âmbar quando a partida acabou; vermelho PULSANTE no minuto
final. Usa game.animation_clock, o mesmo relógio de animação que já pulsa
outros elementos da UI — sincroniza sozinho no online sem estado novo no
retrato de rede.
```

<a id="fim-por-virada"></a>
## `fim-por-virada` — o cronômetro CRESCE (2026-09-16)

```
Com o fim por virada (CombatPhaseTuning.match_turn_limit, ver
docs/notas/match__combat_phase.md) o relógio de parede não encerra mais a
partida. Numa tarde a caixa virou só a cápsula "02/20" e o usuário mandou
voltar o cronômetro: "deixe ele lá mas começando do zero, quero medir quanto
tempo vai levar uma partida inteira agora, não pause ele durante as fases".
Então: _match_elapsed_seconds() crescendo (é o mesmo relógio de sempre —
desconta menu, acompanha o 3x, e NÃO para na janela nem no combate), sem
o vermelho do minuto final. A cápsula voltou a ser só "02": "02/20" junto do
cronômetro não cabe nos 100px (fonte Press Start 2P é ~1em por glifo:
"6:54"+"02/20" precisaria de ~120px mesmo no piso de 10px). O "+10s" do
banco de tempo também morou aqui por uma tarde e saiu ("marcador de turno
fora de esquadro") — o banco é a moldura dourada do dock (TurnPhaseDock).
```

<a id="ficha-do-rival"></a>
## A 2ª linha: FICHA DO RIVAL (2026-09-23)

```
A caixa ganhou uma linha embaixo: máscara + MENTIRAS resolvidas de cada time
(feint_tally_row.gd). Ele pediu "na dock, com o relógio" depois de reprovar o
placar colado no herói.

Pra caber sem encolher fonte (REGRA ZERO), a caixa cresceu de 38 pra 46
(y 6..52) e o Slot_Emote na MatchHUD.tscn desceu de 50 pra 58 — ficou com 54
de altura (era 62). O "!" dele tem 44 e continua centrado com folga; 54 segue
acima do piso de ~50 de alvo de toque. As folgas de 6 entre caixa, EMOTE e
CAPTURAR continuam iguais.

Relógio e virada agora centralizam na faixa de cima (top_h = altura - 20); um
fio dourado fraco, igual à divisória vertical, separa as duas faixas. O voo do
número da virada pousa sozinho no lugar novo (beat_slot_global é calculado no
_draw).
```

<a id="efeito-ficha"></a>
## O efeito da FICHA DO RIVAL (2026-09-23, 3ª passada)

```
build() também pendura o feint_tally_fx.gd na RAIZ da HUD (tela inteira,
mouse ignorado): a máscara nasce no tabuleiro e voa até esta caixa, então ela
não pode morar dentro da dock. O tick dela sai do _process desta caixa (que já
redesenhava todo quadro pelo cronômetro) — nenhum _process novo.
feint_icon_global(team) diz onde a máscara de cada time está, em tela; é o
destino do voo.
```

## virada-na-engrenagem

2026-09-29: com `turn_badge` (a placa da engrenagem, `gear_turn_plate.gd`) a caixa
desenha SÓ o relógio, centrado, e repassa `beat_slot_global`/`beat_font_size` pra
placa — o voo do número pousa lá sem mudar nada no `match_beat_flight.gd`.
