# Notas de `scripts/net/net_freeze_pulse.gd`

> **2026-09-22:** a Fusion saiu (relay WebSocket próprio, ver
> `net_relay__relay_connection.md`). O socket em si NÃO morre mais com
> `Engine.time_scale = 0` — mas o pulso continua necessário, porque quem
> manda retrato é `net_match.host_stream`, chamado de dentro do laço da
> partida (`match_loop.gd`), e esse laço só anda nos quadros de pulso
> enquanto o mundo está parado. As menções à Fusion abaixo são históricas.

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
net_freeze_pulse.gd — O PULSO QUE MANTÉM A FUSION VIVA DENTRO DA JANELA
PARADA (2026-09-06, playtest: "no segundo turno tudo fica muito travado...
esperei uns 10 segundos, o host destravou e andou, mas o cliente ficou
travado").

─── A CAUSA ───
O congelamento do jogo é `Engine.time_scale = 0`. Isso não para só o mundo:
para a REDE. A Fusion roda o `service()` dela dentro de um `_process` normal
(ver scripts/net/net_pause_guard.gd, que descobriu o nó interno dela), e um
`_process` com `Engine.time_scale = 0` recebe delta ZERO — a simulação dela
não avança um tick sequer, nada sai pelo fio. Está medido e escrito no
CLAUDE.md do projeto desde a migração: "7 segundos de modal = 7 segundos de
Sent (Bps) = 0".

Até 2026-09-06 isso era um incômodo: a pausa era curta (3s) e acontecia só
nas viradas com algo a revelar. No mesmo dia a pausa virou a FASE DE DECISÃO
— VINTE segundos, TODA virada (ver TurnPhaseTuning.decision_seconds). Vinte
segundos de silêncio absoluto passam de qualquer prazo de keepalive de
transporte: o cliente para de receber, não tem como avisar que está vivo, e
a conexão simplesmente MORRE. Do lado de cá o host descongela e continua a
partida sozinho; do lado de lá a tela fica parada pra sempre. Foi exatamente
o que o playtest viu, e por que só acontecia a partir da SEGUNDA virada: a
primeira não abre janela (a preparação do Turno Zero já foi a decisão dela,
ver TurnPhase.note_window_skipped).

─── O PULSO ───
De tempos em tempos, UM punhado de quadros com o tempo normal. Só isso.
Nesses quadros a Fusion recebe delta de verdade, roda o tick dela e escoa o
que estava na fila (retrato pro cliente, ordem do cliente pro host,
keepalive do transporte nos dois sentidos). O MUNDO NÃO ANDA NELES: quem
decide se a virada/tropas/barras avançam deixou de ser o `time_scale` e
passou a ser `pulsing()` (ver MatchLoop.process) — o pulso é um quadro de
REDE, não de jogo. O que anda é só o que o motor anima sozinho (os
AnimatedSprite2D de cena), e em ~1 quadro a cada 400ms isso é imperceptível.

─── POR QUE NÃO get_tree().paused ───
É a correção "certa" (a árvore pausada não mexe no delta, e o nó da Fusion
já está em PROCESS_MODE_ALWAYS por causa do NetPauseGuard) — e continua
sendo o caminho pra depois. Só que ela mexe no SOLO também: a partida
inteira teria que virar PROCESS_MODE_ALWAYS pra continuar desenhando e
respondendo ao dock, e aí tropa e torre voltariam a animar durante a janela
(o oposto do que o usuário pediu ao ver a lane parada). É uma cirurgia de
outro tamanho, e o online está quebrado AGORA.

Nasce em match_bootstrap.gd (game.net_freeze_pulse = NetFreezePulse.new(game)).
```

<a id="pulse-scale"></a>
## `_pulse_scale`

```
Quanto de tempo o quadro de pulso ENTREGA — e por que isso não é 1.0.

─── O ERRO DA 1ª VERSÃO (achado no HUD, 2026-09-06) ───
O pulso devolvia `_live_scale()` (1.0): um quadro de tempo NORMAL. Só que
"um quadro" não é uma quantidade fixa de tempo — no host de 144fps um quadro
vale 6,9ms, e a Fusion precisa de 16,7ms pra avançar UM tick da simulação
dela. Ou seja: no PC rápido, três pulsos seguidos não completavam um tick.
A rede dentro da janela de decisão andava a menos de 3 ticks por segundo, o
laço de confirmação se arrastava, o timeout estourava e o host despejava
keyframe atrás de keyframe (`recup=15` no HUD dele). Quanto MAIS rápido o
PC, PIOR o online — o oposto do que qualquer um esperaria, e por isso não
apareceu em leitura de código.

Agora o pulso entrega TEMPO, não quadros: o time_scale deste quadro é
calculado pra que `delta * time_scale` valha uma FRAÇÃO do tempo de parede
que passou desde o último pulso. A fração existe porque este delta também
alimenta o que o motor anima sozinho (AnimatedSprite2D de cena, partícula,
tween): a 1,0 a lane voltaria a se mexer na janela — que é justamente o que
o usuário não quer. A 0,25, a Fusion recebe um quarto do tempo real (folga
de sobra: ~15 ticks/s) e o que anda sozinho anda a 25% da velocidade, que
lê como parado. 0 volta ao comportamento antigo (um quadro cru por pulso).
```

<a id="bloco-3"></a>
## `bloco-3`

```
Pulso a CADA QUADRO (freeze_pulse_seconds = 0, o padrão desde a 5ª rodada
de playtest): não há intervalo pra distribuir, o quadro vale ele mesmo —
o tempo do motor corre na fração pedida, sem tranco nenhum. Com fração
1.0 isto é simplesmente "o tempo não para", e quem segura o desenho é o
WorldAnimationGate.
```

<a id="should-pulse"></a>
## `_should_pulse`

```
Só no ONLINE, e só na JANELA DE DECISÃO. As outras pausas (cancelamento,
investida, relíquia) duram um a dois segundos, e a do ultimate dura a intro
da música do herói (~3s no Gorlas, ver HeroUltimateSystem._entry_seconds) —
todas abaixo de qualquer prazo de transporte, e todas CENAS: um quadro de
tempo normal no meio delas seria um tranco visível num gesto que existe pra
ser imóvel.
```

<a id="window-active"></a>
## `window_active`

```
O host está numa janela em que a rede só respira por PULSO? Lido por
net_match.host_stream pra afrouxar o ritmo de envio enquanto isso dura.

─── POR QUE ISSO EXISTE (2026-09-06, segundo playtest) ───
O pulso sozinho não bastou: "tudo fica muito travado e depois de uns 20
segundos acontece de uma vez só". A conta explica. O host produz
`snapshots_per_second` retratos por segundo pelo RELÓGIO DE PAREDE (ver
host_stream) — o congelamento não o segura. Mas quem ESCOA esses retratos é
a Fusion, e dentro da janela ela só roda nos quadros de pulso. A 20
retratos/s contra ~2,5 pulsos/s, a fila cresce 8x mais rápido do que drena:
o cliente recebe aos pingos durante a janela e leva o resto todo de uma
golfada quando o mundo descongela. Exatamente o que foi visto.

A correção é dos dois lados da conta: o pulso ficou mais frequente
(freeze_pulse_seconds) E a produção caiu pra freeze_snapshots_per_second
enquanto a janela dura. Isso não custa nada de fidelidade — o mundo está
PARADO na janela; o que precisa viajar é o pouco que muda (a ordem que o
cliente acabou de escolher, a placa da torre, o relógio da fase) e o
keepalive do transporte.
```
