# Notas de `scripts/match/turn_phase_tuning.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
turn_phase_tuning.gd — números da SEPARAÇÃO ENTRE DECIDIR E ASSISTIR
(ver scripts/match/turn_phase.gd) num Resource próprio, editável pelo
Inspector sem mexer em código (regra do projeto: valor de tuning vira
.tres, não const espalhada). Instância padrão em
res://tuning/turn_phase_tuning.tres.

─── DE ONDE VEIO (2026-09-06, playtest com 3 amigos) ───
Dois dos três acharam o jogo "corrido, atropelado, sem entender direito".
A causa não era falta de tempo: era SOBREPOSIÇÃO. Decidir a próxima ação e
assistir o combate aconteciam na MESMA janela (os 7s de BEAT_LENGTH), então
o jogador pagava dois impostos de atenção ao mesmo tempo e não fazia nenhum
dos dois direito. Pior: como ele PODIA agir a qualquer instante, ficava em
alerta o turno inteiro e nunca relaxava pra ver o próprio show que o jogo
estava dando.

A correção é de RITMO, não de relógio: o turno vira duas fases explícitas.
  1. DECISÃO — mundo parado (é a antiga FASE DE REVELAÇÃO, ver
     reveal_phase.gd, esticada e agora aberta TODA virada). O jogador lê o
     que os dois heróis vão fazer e escolhe a ação dele com calma.
  2. COMBATE — o mundo roda e o dock inteiro fica travado. Não dá pra fazer
     nada, então o cérebro para de vigiar e assiste.

Nenhum destes números foi jogado/testado ainda (a regra do projeto é nunca
rodar o jogo pra economizar tokens, ver [[feedback_no_game_testing]]) — são
chutes de partida. O Inspector é justamente pra ajustar depois de sentir na
mão, sem precisar de código novo.
```

<a id="decision-seconds"></a>
## `decision_seconds`

**2026-09-16:** com o BANCO DE TEMPO ligado (`DecisionBankTuning.enabled`,
ver `docs/notas/match__decision_bank.md`) este número NÃO é lido — a janela
vira `base_seconds + maior banco` (14 + até 10 = 24s de teto).
Só volta a valer desligando o banco.

```
Segundos da FASE DE DECISÃO. UM número só, e isso é regra, não economia.

2026-09-06, segunda rodada: por algumas horas existiram TRÊS durações — 7s
com ordem nova, 5s numa virada sem nada a revelar, 3s no anúncio de uma obra
que terminava no meio da virada. O usuário cortou na hora: "esses turnos com
tempo diferentes está me deixando confuso... às vezes eu posso não fazer nada
no de 7 segundos, e escolher começar uma construção nova no de 3". Ele está
certo, e o erro era meu: a mudança inteira existe pra criar um COMPASSO que o
jogador internalize sem pensar, e compasso que muda de tamanho não é
compasso. Uma janela que às vezes dá pra construir e às vezes não é pior do
que a janela curta de antes.

Era 7.0 (igual a BEAT_LENGTH: dois tempos iguais, 7 pensando e 7
assistindo). Virou 10 em 2026-09-06, jogando: "ainda me sinto meio coagido a
jogar rápido no meu turno antes de acabar o tempo... quando eu clico na
torre e no chão esse tempo já é comido... na hora do turno de fight eu fico
tentando criar algo já, só pra não perder o tempo do turno de criação com
medo dele acabar rápido".

O diagnóstico dele está certo e é sobre O PIOR CASO, não sobre a média: uma
ordem custa dois cliques (ação + alvo) e, com 7s, a virada em que ele
PRECISA pensar é a mesma em que o relógio aperta. Aí ele age por medo de
perder a janela, que é exatamente o comportamento que a separação
decisão/combate veio matar. Os 3s a mais são teto, não obrigação — quem já
decidiu fecha a janela no ESPAÇO, e a virada sem nada a decidir se pula
sozinha (ver auto_advance_scheduled_seconds).

Virou 15 em 2026-09-06 (3ª rodada, jogando de novo): "ainda acho que está
corrido o tempo de construção de torre". Mesmo diagnóstico do salto
anterior, só que os 10s ainda não cobriam o pior caso — a virada em que ele
lê o resultado, decide E clica duas vezes. A regra do UM número só continua
valendo.

─── O QUE ISTO CUSTA, EM NÚMERO ───
A pausa da decisão NÃO é descontada do relógio de parede da partida (só o
menu é, ver MatchPauseClock) — de propósito. Então cada virada passa de
~14s (7 decidindo + 7 lutando) pra ~22s, e o mesmo teto de 420s
(ComebackLaneTuning.match_time_limit_seconds) passa a caber ~19 viradas em
vez de ~30; a faixa de virada, que abre aos 240s, chega na 11ª em vez de na
17ª. Se a partida começar a parecer curta em NÚMERO DE JOGADAS, o conserto
é subir aqueles dois números na mesma proporção (~+57%: 240 -> 375 e
420 -> 660), e não voltar esta janela.

Virou 20 em 2026-09-06 (4ª rodada). O usuário cortou o meio-termo: "se for
pra mudar, vamos mudar pra 20 segundos logo — depois eu arrumo punição se o
player ficar sempre enrolando". Ele está certo em ir de uma vez: os saltos
de 3 e de 5 estavam comprando meia solução por rodada de playtest, e o teto
generoso é reversível — o freio contra enrolação vai ser uma PUNIÇÃO por
demorar, não uma janela apertada pra todo mundo. Quem já decidiu continua
fechando a janela no ESPAÇO, e a virada sem nada a decidir se pula sozinha
(ver auto_advance_scheduled_seconds).

Custo em número, atualizado: a virada passa a ~27s (20 decidindo + 7
lutando), e os 420s de ComebackLaneTuning.match_time_limit_seconds cabem
~15 viradas. Se a partida ficar curta em NÚMERO DE JOGADAS, o conserto
continua sendo subir aqueles dois números (faixa de virada aos 240s e teto
de 420s), não voltar esta janela.

Continua sendo UM número só pra fase inteira, e isso é regra (ver o
histórico das três durações acima).
```

<a id="always-open"></a>
## `always_open`

```
Abre a FASE DE DECISÃO em TODA virada, mesmo quando não há entrada nenhuma
pra revelar (nenhum herói fazendo nada). Sem isto, a virada silenciosa
passa direto pro combate e — com o dock travado no combate — o jogador
ficaria 7s sem poder fazer NADA, que é o oposto do que queremos. Só
desligue junto com lock_actions_in_combat.
```

<a id="read-seconds"></a>
## `read_seconds`

```
Sub-fase de LEITURA no começo da janela: durante estes segundos o mundo já
está parado e as placas de revelação estão subindo, mas o dock continua
travado.

Existe porque "ver o resultado da escolha passada" e "escolher a próxima"
são as MESMAS duas coisas competindo que causaram o problema original — se
as duas abrirem no mesmo instante, o aperto volta dentro de um espaço menor.
Aqui a ordem fica: resolve o turno anterior (curto) -> abre a decisão limpa.
Casa com REVEAL_FIRST_DELAY/REVEAL_STAGGER, que é o tempo que as placas
levam pra terminar de entrar. 0 devolve o comportamento de "tudo liberado
desde o primeiro frame da pausa".
0 desde 2026-09-06 (3ª passada, pedido dele): "o jogo pausava NA HORA, eu
podia mandar meu herói daquela torre direto pra outra". Qualquer valor > 0
aqui é tempo em que o mundo já parou mas o dock ainda não responde — e é
exatamente o atraso entre a pausa e a ordem que ele perdeu. O anúncio
continua tocando por cima (announce_seconds), só que sem travar ninguém.
```

<a id="announce-seconds"></a>
## `announce_seconds`

```
Quanto tempo o ANÚNCIO fica na tela: o véu escuro + as placas de ordem
(ver MatchRenderer._draw_order_reveal). É INDEPENDENTE da duração da janela.

O desenho da revelação foi feito quando a janela tinha 3 segundos e existia
só pra anunciar — véu e placas viviam exatamente o tempo dela, e isso estava
certo. Quando a janela virou a FASE DE DECISÃO e foi pra 7s, o anúncio foi
junto por tabela: o jogador passava o turno inteiro decidindo com a tela
escurecida e uma placa grande por cima do tabuleiro. Palavras dele: "tira
essa porra de aviso que fica o turno inteiro, e por que o jogo está cinza
escuro quando tá na hora de construir".

NASCE EM 0 = SEM ANÚNCIO NENHUM, por decisão dele: "TIRA ESSA MERDA". Nada
de véu, nada de placa grande — a janela de decisão mostra o tabuleiro e mais
nada, e quem conta a fase é o dock (ver scripts/ui/turn_phase_dock.gd).

A informação não se perdeu: o ritual do rival continua visível NO TABULEIRO
o tempo todo (anel de cast, alvo, barra de progresso — ver
ritual_system._sync_cast_rings). A placa era encenação por cima disso.

Um valor > 0 devolve o anúncio por esses segundos, com o fade que já
existia. Ele NÃO deve voltar a durar a janela inteira.
```

<a id="lock-actions-in-combat"></a>
## `lock_actions_in_combat`

```
Trava TODO input de ação (dock, clique no tabuleiro, menu de torre) fora da
fase de decisão. É o coração da mudança: enquanto o jogador puder agir a
qualquer instante, ele fica em alerta e não assiste. Emote continua livre
(é social, não é jogada) e o menu de opções também.
```

<a id="ultimate-combat-only"></a>
## `ultimate_combat_only`

```
O ULTIMATE de herói anda AO CONTRÁRIO do resto do dock, igualzinho ao
INTERROMPER: apagado na janela de decisão, aceso no COMBATE (pedido do
usuário 2026-09-06: "o ultimate vai ficar apagado durante a fase construção
de torre, ele só vai ficar aceso durante o combate").

Faz sentido pelo mesmo motivo que faz no INTERROMPER (ver
TurnPhase.can_interrupt): construir é um verbo de janela parada — você
compromete ouro contra o que ainda não viu. O ultimate não compromete nada:
ele RESPONDE a uma coisa que já está acontecendo na tela, e a única
informação que decide se agora é a hora (quantas tropas encostaram no
núcleo, e se elas vão furar) só existe com o combate rolando. Aceso na
janela, ele virava um botão que se aperta "por via das dúvidas"; aceso no
combate, ele é a leitura de que a linha vai cair.

Histórico: nasceu true como "no combate não se faz nada", foi pra false em
2026-09-06 junto com a queda da carga, e no mesmo dia virou esta chave — que
não é mais uma TRAVA e sim a JANELA dele. false = liberado a partida inteira.
```

<a id="allow-early-end"></a>
## `allow_early_end`

```
ESPAÇO/ENTER cortam a fase de decisão pra quem já decidiu e quer ver o
combate logo (ver reveal_phase._end_reveal_early). Com a janela mais longa
isso deixa de ser conveniência e vira parte do ritmo: quem já sabe jogar
não fica preso nos 7s.
```

<a id="auto-advance-scheduled-seconds"></a>
## `auto_advance_scheduled_seconds`

```
AUTO-AVANÇO QUANDO NÃO HÁ O QUE DECIDIR (2026-09-06, pedido do usuário: "eu
não tenho que ficar apertando ESPAÇO pra passar o turno — a ação que eu
quero já está setada lá, deve passar direto". 2ª passada, com print: "não
funcionou... ação agendada, herói parado na base ocioso").

Segundos de respiro antes de a janela de decisão fechar SOZINHA quando o
jogador chega nela sem nada em curso de decisão E o herói dele já está
comprometido (ordem selada esperando a vez, ordem em execução, ou ritual em
andamento). Nessas janelas o ESPAÇO não muda nada — a ordem já está dada.
Ver TurnPhase._auto_advance_scheduled / _local_commitment_in_flight.

Encostar no dock durante o respiro cancela o auto-avanço daquela janela (dá
pra usar o tempo pra enfileirar a próxima ordem). Uma janela de herói OCIOSO
sem nada na fila nunca é pulada.

0.0 = fecha no primeiro frame (nem pisca a revelação). < 0 desliga o
auto-avanço e devolve o ESPAÇO manual turno após turno.
```

<a id="bloco-10"></a>
## `bloco-10`

```
─── CUSTO NO ONLINE, LEIA ANTES DE SUBIR decision_seconds ───
A pausa da decisão é `Engine.time_scale = 0`, e com o tempo em 0 a Fusion do
HOST para de escoar a fila — ele não envia nem recebe nada durante a janela
inteira (ver arcane_feint_match.begin_net_freeze_grace, que documenta o
problema e a mitigação parcial: um retrato disparado na hora, antes de o
tempo parar).

Isso JÁ acontecia com os 3s da revelação; com os 20s de hoje a janela é
quase sete vezes maior, toda virada. O que NÃO quebra: a ordem do cliente continua chegando a tempo
— ele clica durante a janela (o cliente não congela, só o host), o pacote
espera o degelo e o host consome no `_start_beat` seguinte, exatamente a
mesma virada de antes. O que PIORA: a fila estoura de uma vez quando o tempo
volta, e o cliente passa mais tempo sem retrato novo. Se o playtest online
mostrar engasgo no fim da janela, o caminho é encurtar ISTO — ou trocar o
congelamento por `get_tree().paused` (que não mexe no delta e deixa a Fusion
viva, já que ela está em PROCESS_MODE_ALWAYS por NetPauseGuard). A troca é a
correção de verdade, e é refatoração à parte.

─── VÁLVULA DE SEGURANÇA (não tem knob, é regra) ───
A trava do combate só pega quem JÁ TEVE a janela desta virada (ver
TurnPhase.can_act). Virada em que a janela não abriu — por qualquer motivo,
inclusive um retrato perdido no cliente — fica com o input livre. Travar de
verdade é bug pior do que o conforto que a trava dá.
```
