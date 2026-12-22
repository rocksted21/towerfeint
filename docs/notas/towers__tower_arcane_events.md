# Notas de `scripts/towers/tower_arcane_events.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
tower_arcane_events.gd — pedaço de tower_system.gd (quebra de 2026-09-09):
o que o TABULEIRO faz com as torres sozinho, sem ninguém mandar. O relógio
das torres caladas (profanada/apagada), a imunidade pós-captura, o APAGÃO
TOTAL inteiro (telegrafia, entrada, duração, saída), o SURTO ARCANO
(telegrafia, escolha de alvos, cacho) e a evolução automática da torre
neutra.

Tudo aqui é HOST-ONLY por natureza (roda dentro dos ticks da simulação) —
ao mexer, conferir se o efeito tem `record_*` correspondente no retrato de
rede, senão o cliente não vê nada (ver o checklist do ONLINE no CLAUDE.md).
```

<a id="tick-arcane-events"></a>
## `_tick_arcane_events`

```
EVENTOS ARCANOS + AUTOEVOLUÇÃO DO ALTAR. Uma vez por turno, logo depois de
_tick_disabled_towers (o selo do Surto entra no mesmo game.disabled_towers e
é decrementado por aquela função). Roda ANTES de MapEventSystem
.on_beat_start (ver game._start_beat), então é aqui que se decide quem fica
com o palco da virada — ver game.event_stage_beat.
```

<a id="bloco-3"></a>
## `bloco-3`

```
3) CONTADOR DO APAGÃO TOTAL. Regride até 0; ao zerar, desliga TODAS as
torres por game._apagao_silence_beats() e volta pro topo (game.BLACKOUT_CYCLE_
TURNS). O primeiro da partida sai lá na virada game.BLACKOUT_FIRST_BEAT —
ver o comentário grande em arcane_feint_match.gd pro bug do "número no
turno zero" que isso corrigiu.
O SURTO ARCANO foi desligado (muita coisa junta, aviso não explicava nada);
seu código fica guardado (_trigger_surto_arcano / _telegraph_surto /
_surto_targets / _surto_cluster / _is_surto_beat) pra voltar de outro jeito.
```

<a id="tick-blackout"></a>
## `_tick_blackout`

```
O apagão é O EVENTO do mapa (2026-08-30, pedido do usuário: "precisamos
fazer desse evento O EVENTO... sinalizar bem"), então ele exige o palco:
  - se uma relíquia/célula está acesa no tabuleiro, ele SEGURA a contagem em
    1 e cai na virada seguinte, em vez de dividir a atenção;
  - a virada em que cai (e a do aviso) fica marcada em game.event_stage_beat,
    e a relíquia não nasce numa virada marcada (ver MapEventSystem
    .on_beat_start) — mesma regra que já valia pra evolução da Forja.
```

<a id="drawn"></a>
## `drawn`

```
UM EVENTO POR RUN (2026-09-03, turno zero): o apagão só existe na partida
em que o caça-níquel sorteou a face "apagao" — ver turn_zero_system.gd.
"all" é o modo legado (tutorial / turno zero desligado no .tres) e mantém
o comportamento de antes.

Basta parar a contagem: game.blackout_turns_left fica parado no valor
inicial (BLACKOUT_FIRST_BEAT = 20), muito acima da janela de aviso
(BLACKOUT_WARNING_TURNS = 1), e MatchRenderer._draw_blackout_marker já
esconde o marcador fora dessa janela. Nada mais precisa ser desligado.
2026-09-08: a soltura de 2026-09-07 ("o apagão não depende mais do
caça-níquel") era a MESMA leitura errada revertida em MapEventSystem.
_run_allows — ela é que fazia os TRÊS eventos aparecerem na mesma run,
porque o apagão ficava por cima do que o caça-níquel tinha sorteado.
Volta a valer UM EVENTO POR RUN: só a run "apagao" (e o "all" legado —
tutorial / turno zero desligado) tem apagão. NO_EVENT também cai aqui.
```

<a id="bloco-6"></a>
## `bloco-6`

```
JÁ ZEROU E ESTÁ ESPERANDO O GERADOR DECIDIR (ver game.blackout_deploy_
pending / _deploy_blackout_if_due, chamada logo depois de MapEventSystem.
on_orders_committed, ainda dentro de game._start_beat): não decrementa de
novo, nem re-mostra aviso nenhum — só devolve e espera aquela outra
função soltar o apagão quando a célula finalmente resolver (grant/lost/
empate — hoje isso é quase sempre NA HORA, ver decisão 2 em map_event_
system.gd; só um leilão aberto empurra pra virada seguinte).
```

<a id="announces"></a>
## `announces`

```
As duas viradas em que o apagão TOMA A PALAVRA: a chegada do marcador (=
aviso, já que BLACKOUT_WARNING_TURNS = 1) e o disparo. Só essas precisam
do palco — as viradas mudas do meio da contagem podem dividir a cena com
qualquer outra coisa.
```

<a id="stage-busy"></a>
## `stage_busy`

```
O GERADOR (blackout_shield.gd) é o único evento de mapa que NÃO disputa o
palco com o apagão: ele É o apagão, ocupa a mesma célula e vive
exatamente dentro desta janela de aviso. Sem esta exceção o guard abaixo
veria game.map_event cheio e seguraria a contagem pra sempre a partir da
virada em que o próprio apagão acendeu a célula.
```

<a id="bloco-9"></a>
## `bloco-9`

```
Palco ocupado — relíquia/célula acesa no tabuleiro, ou a Forja subindo
de nível nesta mesma virada (_tick_neutral_tower_evolve roda logo
antes e marca game.event_stage_beat). A contagem SEGURA onde está e o
apagão inteiro escorrega uma virada pra frente.
```

<a id="bloco-10"></a>
## `bloco-10`

```
CHEGADA DO EVENTO (2026-09-04, reescrito: a antiga janela de 3 viradas de
aviso — "APAGÃO EM 3 TURNOS", depois "TUDO SE APAGA NO PRÓXIMO TURNO" uma
virada antes do disparo — era resto de um design que o jogo não usa mais.
Pedido do usuário: "o evento vai aparecer e no turno seguinte da
blackout... o player tem que decidir entre ir lá se defender naquele
momento ou não, igual célula de força ou spawn extra". Agora só existe
UMA virada de aviso, e o marcador já nasce dizendo a coisa certa: o
apagão é no PRÓXIMO turno, sem contagem pra decorar). Ganha o mesmo
tratamento da relíquia e da célula (pedido do usuário 2026-08-30: "faça
com que o blackout seja parte dos EVENTOS... parar o tempo e avisar, de
um jeito bem resumido") — congela, mostra o letreiro e some. Quem explica
O QUE é fica na plaquinha embaixo do marcador, que dali em diante vive no
tabuleiro (ver MatchRenderer._draw_blackout_marker).
```

<a id="bloco-11"></a>
## `bloco-11`

```
Sem aviso flutuante: quem diz o que é agora é a janela de chegada, e
quem diz ONDE é o holofote + o feixe de luz (2026-09-07, 3ª passada).
GERADOR (2026-09-03): a partir de agora a célula é CLICÁVEL — quem
mandar o herói até ela atravessa o apagão com as torres acesas. Nasce
aqui, na virada do letreiro — a ÚNICA virada de aviso que existe,
então é a única chance de reagir (ver MapEventSystem._is_target_
window_open). O herói anda a virada inteira seguinte; o apagão só
checa quem chegou no FIM dela, não no começo — ver
_deploy_blackout_if_due, 2026-09-05.
```

<a id="bloco-12"></a>
## `bloco-12`

```
CHEGADA DE EVENTO (2026-09-07, ver scripts/events/event_stage.gd):
cartaz "TURNO NN / EVENTO", janela de 20s com OK dos dois, e o mapa
em P&B com o GERADOR pulsando. TODA vez, não só na primeira —
relato do usuário jogando com amigos: "ninguém entendeu nada". O
aviso de uma vez só (blackout_intro_shown) era metade do problema:
quem entrou no jogo depois nunca via a explicação, e quem viu já
tinha esquecido na segunda vez.

O EventStage abre o congelamento por conta própria (pelo tempo do
cartaz) e depois passa o bastão pra janela, então aqui não sobra nem
freeze nem modal pra chamar.
```

<a id="bloco-13"></a>
## `bloco-13`

```
CONTAGEM ZEROU. Ainda NÃO dispara aqui (2026-09-05, ver o comentário
grande em game.BLACKOUT_WARNING_TURNS): esta função (_tick_blackout) roda
CEDO em game._start_beat, antes de blue_active/red_active desta virada
existirem — checar a defesa agora seria checar antes de sabermos quem
foi mandado pro gerador. Só marca a intenção; quem solta o apagão de
fato é _deploy_blackout_if_due, chamada MAIS TARDE na MESMA virada
(arcane_feint_match._start_beat), logo depois de MapEventSystem.
on_orders_committed já saber quem foi mandado.
```

<a id="deploy-blackout-if-due"></a>
## `_deploy_blackout_if_due`

```
Solta o apagão que _tick_blackout deixou pendente — chamada mais tarde na
MESMA virada (arcane_feint_match._start_beat), logo depois de
MapEventSystem.on_orders_committed. Só espera enquanto uma disputa ainda
não revelou o vencedor (`contest_pending` ou leilão aberto). Quando `won_by`
já foi gravado, a imunidade também já está decidida; o marcador pode ficar no
tabuleiro durante a caminhada do herói sem atrasar o apagão para outra
virada.
```

<a id="bloco-15"></a>
## `bloco-15`

```
Gancho da trilha calma -> agressiva (pedido do usuário 2026-09-02): em
vez de cortar a música no meio de uma faixa qualquer no relógio de
parede, a troca espera o Apagão Total — o único "evento com pausa" que
se repete sozinho a cada ~84s (ver BLACKOUT_CYCLE_TURNS/BEAT_LENGTH) —
e troca bem na hora do flash/congelamento. Não-op se ainda não passou
do threshold ou se a agressiva já estiver tocando (ver MusicManager
.enter_aggressive_phase_if_due).
```

<a id="bloco-16"></a>
## `bloco-16`

```
Quem religou o gerador já está gravado em game.blackout_immune_team a
esta altura — inclusive quando a decisão saiu de um leilão do gerador:
este guard só chega até aqui depois que game.blackout_shield.is_open()
virou false, e isso só acontece depois que resolve_contest() já rodou.
```

<a id="bloco-17"></a>
## `bloco-17`

```
O momento em si: zumbido + congelamento com zoom/P&B no centro do
tabuleiro (o mesmo tratamento dos eventos de mapa, kind "event", ver
MatchUI._update_event_dim_and_zoom) + o letreiro. O X e o esmaecimento
em cima de cada torre são desenhados enquanto arcane_blackout_beats > 0
(ver MatchRenderer._draw_sealed_tower_marks / _update_disabled_tower_fx).
```

<a id="bloco-18"></a>
## `bloco-18`

```
Corte de agudos enquanto o apagão dura (ideia do usuário 2026-08-30:
"cortar as frequências de 3kHz pra cima") — o mundo fica abafado, como se
a energia tivesse caído no som também. Desligado quando o silêncio acaba,
no passo 1 de _tick_arcane_events.
```

<a id="is-arcane-event-beat"></a>
## `_is_arcane_event_beat`

```
SEM PLACA E SEM ZOOM no instante do apagão (2026-09-07, 2ª passada). O
usuário mandou tirar os dois: "poluição visual, tira todas essas merdas
daí... esses avisos em texto remova", e o zoom ficou reservado pro
INTERROMPER/feint e pra torre neutra. O que sinaliza o apagão agora é o
TABULEIRO: X vermelho em cada torre apagada com a barra de tempo colada
nele (ver MatchRenderer._draw_sealed_tower_marks) — a informação foi pra
onde a consequência está, em vez de uma placa no meio do mapa.
O som continua: zumbido + corte de agudos.
```

<a id="bloco-20"></a>
## `bloco-20`

```
Não empilha em cima de um evento de mapa que ainda está no tabuleiro
(relíquia/célula acesa): espera o próximo turno pra ter o palco só pra si
(pedido do usuário 2026-08-29: "espacar mais os eventos"). Como esta função
roda todo turno e game.beat já passou do alvo, ela dispara no turno seguinte.
```

<a id="foot"></a>
## `foot`

```
Destaque curto (pedido do usuário 2026-08-29): "Forja Nível N" com o N
piscando (blink_tail), ABAIXO da base da forja (y_shift positivo) pra não
cobrir a torre, mais o congelamento/zoom leve dos eventos de mapa. O aviso
some junto com o time-stop (expire_with_freeze), não fica pendurado depois.

2026-09-24: virou palco próprio de 2s (ver towers__tower_level_up_stage.md).
```

<a id="bloco-22"></a>
## `bloco-22`

```
Palco tomado nesta virada: nenhuma relíquia/célula nasce por cima (pedido
do usuário 2026-08-30, ver game.event_stage_beat). O guard de map_event
logo acima só cobria a relíquia que JÁ estava acesa — a que ainda ia
nascer nesta mesma virada passava batido, porque MapEventSystem
.on_beat_start roda depois desta função.
```

<a id="surto-targets"></a>
## `_surto_targets`

```
As torres (uma por lado) que o Surto vai selar. Só torre CONSTRUÍDA — não a
neutra, não capturada (mesma regra do PROFANAR). Critério determinístico:
maior nível → mais perto da coluna central → construída primeiro (ordem de
iteração de game.towers). O jogador prevê olhando o tabuleiro.
```
