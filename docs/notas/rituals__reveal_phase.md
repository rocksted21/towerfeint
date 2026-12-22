# Notas de `scripts/rituals/reveal_phase.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
reveal_phase.gd — bloco da FASE DE REVELAÇÃO tirado do arcane_feint_match.gd
(2026-08-31, refactor de lógica — bloco 2/4 do plano em REFACTOR_NOTES.md).

A virada se parte em duas (2026-08-29): _start_beat escolhe/revela as
ordens e chama `_begin_order_reveal()`; a metade de baixo (_resolve_beat:
relíquia, barras, spawn, renda) só roda quando a pausa termina, lá no
_process. Aqui mora só a montagem das entradas e o liga/desliga da pausa:
`_begin_order_reveal` (monta `game.reveal_entries` e liga o freeze
kind="reveal"), `_reveal_entry` (o que cada herói tem a mostrar),
`_update_reveal_cues` (deixas de som em tempo real, chamadas do ramo
congelado do _process), `_end_reveal_early` (ESPAÇO/ENTER cortam),
`reveal_focus_world` (pra onde a câmera se inclina) e
`_reveal_seconds_for_beat`.

O ESTADO continua no Node2D da partida (`game.reveal_until_ms`,
`game.reveal_entries`, `game.reveal_enabled`, as consts `game.REVEAL_*`,
`game.REVEAL_VERBS`): match_renderer, net_match, ritual_system e os testes
leem tudo isso direto por `game.<nome>`, então mover só faria trabalho.
`game` é a referência de volta — mesmo padrão dos outros delegates.

Nasce em arcane_feint_match.gd (reveal_phase := RevealPhase.new(self), ver
_ready()). O match script mantém `_end_reveal_early` e `reveal_focus_world`
como repasses de 1 linha (order_planning e MatchUI chamam por `game.`);
`reveal_active()` continua definido lá também porque muita gente o chama.
```

<a id="reveal-seconds-for-beat"></a>
## `_reveal_seconds_for_beat`

```
Uma pausa só, do primeiro ao último turno, e agora também UM TAMANHO só.

Histórico curto: o degrau que esticava pra 4s no turno 40 e 5s no 60 saiu em
2026-09-01. Em 2026-09-06 a pausa deixou de ser demonstrativa e virou a FASE
DE DECISÃO (ver scripts/match/turn_phase.gd) — e, por algumas horas, teve
três durações diferentes conforme o caso. O usuário cortou: uma janela que
às vezes dá pra construir e às vezes não é pior que a janela curta de antes.
Hoje é sempre TurnPhaseTuning.decision_seconds.
```

<a id="begin-order-reveal"></a>
## `_begin_order_reveal`

```
Monta as entradas e liga a pausa. Devolve false quando não há revelação a
fazer — aí a virada resolve na hora, como antes de 2026-08-29.
UMA chamada por virada, do topo de _start_beat — e desde 2026-09-06 ela
abre a janela DEPOIS da CONCLUSÃO e ANTES do compromisso (ver
arcane_feint_match._conclude_beat / _commit_orders). Ou seja: o que as
placas mostram aqui é o que ACABOU DE FECHAR, não o que está por vir. O que
está por vir é decidido dentro desta janela e só aparece no combate, que é
onde o rival pode responder com INTERROMPER.
```

<a id="bloco-4"></a>
## `bloco-4`

```
Carimba a virada como "já teve janela" — senão a válvula de segurança
de TurnPhase.can_act() lê "esta virada nunca teve janela" e destrava
o dock durante o combate inteiro (bug relatado pelo usuário
2026-09-06: agir com a luta acontecendo, logo no 2º turno).
```

<a id="bloco-5"></a>
## `bloco-5`

```
Modal de confirmação dupla aberto (1ª relíquia/célula de atributo, ver
MatchUI._begin_dual_confirm): ele pausa com Engine.time_scale = 0 SEM
passar por freeze_until_ms, então sem este gate a revelação começava
por cima dele e _begin_dramatic_freeze (chamada logo abaixo) tomava de
volta o time_scale que o modal tinha acabado de zerar — o jogo seguia
andando com o aviso ainda aberto na tela (bug 2026-08-31).
```

<a id="bloco-6"></a>
## `bloco-6`

```
CHEGADA DE EVENTO ainda no ar (cartaz TURNO/EVENTO, antes da janela de
aviso existir — ver scripts/events/event_stage.gd). Ela não passa por
freeze_until_ms nem por dual_confirm_kind nessas fases, então sem este
gate a fase de DECISÃO abria por baixo do cartaz: o jogador escolhia a
ordem dele e só então via qual era o evento (relato 2026-09-08). A
decisão tem que vir DEPOIS de saber que há evento — quem retenta é o
MatchLoop, no quadro em que holding_time() cair.
```

<a id="bloco-7"></a>
## `bloco-7`

```
`fresh` (havia ordem NOVA nesta janela) saiu daqui em 2026-09-06: a
duração deixou de depender dele — é UMA só, sempre, ver
TurnPhaseTuning.decision_seconds. A flag continua viva DENTRO de cada
entrada (_reveal_entry a escreve), que é quem o renderer lê pra saber se
desenha o anúncio grande ou o aviso de progresso.
```

<a id="bloco-8"></a>
## `bloco-8`

```
VIRADA SILENCIOSA (nenhum herói com nada a mostrar): antes era motivo pra
não abrir pausa nenhuma — ela existia só pra AVISAR, e não havia aviso.
Desde 2026-09-06 a janela também é o único momento em que o jogador AGE
(ver scripts/match/turn_phase.gd), então pular aqui deixaria a virada
inteira sem nada que ele possa fazer. A janela abre vazia: sem placas,
só o mundo parado e o dock aceso.
```

<a id="reveal-entry"></a>
## `_reveal_entry`

```
O que este herói tem pra mostrar nesta virada. Prioridade:
  1. ordem NOVA revelada agora (o caso que justifica a pausa longa);
  2. ordem antiga ainda em execução (o herói continua andando pro alvo);
  3. ritual já em andamento (mostra o alvo e o progresso N/M).
O caso 3 é metade do motivo da pausa existir: na virada 70 o jogador perde
o fio de "o que aquele herói está fazendo lá parado" — agora ele lê isso
uma vez por turno, sem precisar caçar a barrinha no meio do tabuleiro.
```

<a id="bloco-10"></a>
## `bloco-10`

```
SEM "aviso de progresso" (caso 3) QUANDO JÁ HÁ A PRÓXIMA ORDEM SELADA
NESTA MESMA TORRE (pedido do usuário 2026-09-01, bug real): agendar o
upgrade seguinte enquanto a torre ainda constrói (ver
arcane_feint_match._consume_blue_queued_order, trava de ação pacífica)
já mostra isso o tempo todo pela placa "AGENDADA/PRONTA" (ver
match_renderer._draw_premeditated_order_marker) — o lembrete periódico
"CONSTRUIR TORRE ... EM ANDAMENTO" (quiet, uma vez por virada) virava
ruído redundante bem na virada em que o projeto completa, disparando
logo ANTES do anúncio de verdade da próxima ordem (o "EVOLUIR TORRE"
fresh que _consume_blue_queued_order abre) — os dois um atrás do outro
liam como "dois avisos, um deles errado" (o jogador só ia evoluir,
nunca construir de novo). Só suprime este caso 3 quando "team" é
"blue" — o inimigo/IA nunca mostra a placa pré-marcada de qualquer
jeito (ver _draw_premeditated_order_marker, só lê game.queued_order,
que é sempre do jogador local).
```

<a id="bloco-11"></a>
## `bloco-11`

```
Ultimate de herói não mira célula nenhuma — sem alvo, sem footprint
piscando. A placa mostra só o verbo ("ULTIMATO") em cima do próprio
herói (a lane que ele vai escolher só se sabe quando disparar de
verdade, ver HeroUltimateSystem._pick_target_lane).
```

<a id="bloco-12"></a>
## `bloco-12`

```
EVENTO DE MAPA (relíquia / célula de atributo): mandar o herói buscar o
prêmio é uma ordem "move" comum por dentro (ver
map_event_system._is_hero_committed), então sem este caso a placa dizia
só "AVANÇAR" e o jogador não fazia ideia do que ele ia buscar
(reportado pelo usuário 2026-08-29). O nome sai do PRÓPRIO prêmio — o
mesmo texto que o marcador já mostra no tabuleiro, pra os dois baterem.
```

<a id="slot"></a>
## `slot`

```
"where" agora carrega SÓ o TIPO da torre (pedido do usuário 2026-08-30):
a coordenada da célula ("E5", "6:2") era ruído puro pro jogador. Vale
pra toda ação de torre — construir, evoluir, capturar, profanar. Quando
a ordem não traz "slot" (captura/evolução/profanação miram torre que já
existe), o tipo sai da própria célula alvo.
```

<a id="bloco-14"></a>
## `bloco-14`

```
As células que devem PISCAR: o footprint inteiro da torre alvo
(captura/profanação/evolução/interromper) ou, numa construção nova,
o footprint que a torre VAI ocupar — é o "deixar a torre piscando"
pedido pelo usuário, e a versão dele pro caso de construir.
```

<a id="ticks-needed"></a>
## `ticks_needed`

```
ÚLTIMA VIRADA DO RITUAL (2026-09-06, bug reportado pelo usuário com
print: "progresso completou, mas deu próximo turno e o cast ainda
está lá... daí eu clico pra criar outra torre e perco o progresso").

A janela de decisão é montada em _start_beat; quem FECHA o ritual é
ritual_system._advance_projects, lá dentro de _resolve_beat, ou seja
DEPOIS que a janela termina. Durante a janela inteira a barra já está
cheia (ver _project_progress_ratio, que trava no pico justamente pra
não cair) mas a placa dizia "EM ANDAMENTO" — dois sinais opostos, e o
jogador conclui que travou. Aí ele manda outra ordem, que ABANDONA o
ritual pronto (a trava de ação pacífica não cobre este caso: ela só
vale entre tower/upgrade, e uma CAPTURA em andamento não é nenhum dos
dois). Perde o cast, perde o ouro e ainda perde a virada seguinte com
o herói atravessando o mapa de volta.

Era mentira de 3s antes de 2026-09-06 e virou mentira de 7s com a
fase de decisão. Aqui a placa passa a dizer a verdade: este ritual
fecha no instante em que a janela fechar.
```

<a id="bloco-16"></a>
## `bloco-16`

```
JÁ CONCLUÍDO? (2026-09-06) Desde que a janela passou a abrir DEPOIS da
conclusão e ANTES do compromisso (ver arcane_feint_match._conclude_beat /
_commit_orders), a ordem que aparece aqui é a que o jogador mandou na
janela anterior — e ela quase sempre JÁ FECHOU, no topo desta virada.
Sem esta marca a placa dizia "CONSTRUIR TORRE" no infinitivo pra uma
torre que já estava de pé: o mesmo tipo de mentira de tempo verbal que
fez o usuário abandonar um cast pronto achando que tinha travado.

"Quase sempre" porque o herói pode não ter chegado no combate passado (o
alvo era longe): aí o projeto nem começou, a ordem continua ativa, e a
placa tem que dizer que ainda está a caminho. Por isso a marca é
derivada do estado, não assumida.
```

<a id="update-reveal-cues"></a>
## `_update_reveal_cues`

```
Deixas de som da revelação, uma por herói acendendo. Contadas em tempo REAL
e chamadas de dentro do ramo congelado do _process — igual às deixas do
INTERROMPER (ver ritual_system._update_freeze_audio), porque com
Engine.time_scale = 0 não existe delta pra pendurar nada.
Precisa de um nó "UI/RevelarOrdem" na cena AudioManager.tscn (mesmo formato
dos irmãos Clique/Hover/VirouBatida). Sem o nó, play_ui devolve null e nada
toca, sem quebrar.
```

<a id="bloco-18"></a>
## `bloco-18`

```
ANÚNCIO DESLIGADO (TurnPhaseTuning.announce_seconds <= 0): sem véu e sem
placas na tela, a deixa de som "RevelarOrdem" tocaria sozinha uma vez por
virada, sem nada visual pra acompanhar. Mesmo corte que
MatchRenderer._draw_order_reveal faz.
```

<a id="end-reveal-early"></a>
## `_end_reveal_early`

```
Corta a pausa na hora (ver order_planning._unhandled_input: ESPAÇO/ENTER). O
congelamento em si é desfeito por ritual_system._thaw no frame seguinte,
quando _update_freeze vê que o prazo já passou — e é ele quem devolve o
Engine.time_scale, então nada aqui pode mexer nisso à mão.
```

<a id="bloco-20"></a>
## `bloco-20`

```
PISO DE LEITURA (2026-09-06, ver TurnPhaseTuning.early_end_min_seconds):
com a janela mais longa, apertar ESPAÇO por reflexo no primeiro frame
apagava a revelação antes de ela terminar de entrar na tela. Guardado
aqui, e não no chamador, pra valer pra qualquer caminho futuro.
```

<a id="bloco-21"></a>
## `bloco-21`

```
DAQUI PRA FRENTE QUEM MANDA É A FASE (2026-09-06, 2ª passada). O corpo
que existia aqui — apagar a janela na mão, com um ramo por papel de rede —
virou TurnPhase.end_window_now/commit_now, que é a MESMA porta do "selei
a ordem". Motivo: o ramo do CLIENTE simplesmente voltava sem fazer nada
("cortar só apagaria a janela local"), e o playtest cobrou exatamente
isso — ESPAÇO no cliente não passava o turno. Agora ele MANDA um
"PASSEI" pro host e o host fecha assim que os dois tiverem decidido.
```
