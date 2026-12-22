# Notas de `scripts/events/event_stage.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
event_stage.gd — A CHEGADA DE EVENTO (2026-09-07).

O PROBLEMA (usuário, depois de jogar com amigos): "EVENTOS! está meio
confuso... ninguém entendeu nada". Cada um dos três eventos de mapa chegava
do seu jeito — a relíquia com um aviso flutuante, a célula com um modal que
só aparecia UMA vez na partida inteira, o apagão com uma contagem no
tabuleiro. Nenhum deles dizia, no mesmo lugar e do mesmo jeito, as duas
coisas que faltavam: QUE é um evento, e ONDE ele é.

A CHEGADA AGORA É UMA SÓ, PRA QUALQUER EVENTO, E UMA COISA DE CADA VEZ NA
TELA (regra da 3ª passada, 2026-09-07: "o número do
turno aparece, o número sai, e entra a palavra EVENTO"). Quatro tempos:

  1. NÚMERO (number_seconds): o cartaz de virada que já existe
     (scripts/ui/match_beat_flight.gd) fica PARADO no meio da tela — só
     "TURNO NN", como em qualquer virada.
  2. VOO (fly_seconds): o número voa pro compartimento dele no dock e a
     faixa fecha. A tela fica limpa.
  3. PALAVRA (word_seconds): a faixa reabre no MESMO lugar com a palavra
     EVENTO sozinha, na mesma cor e no mesmo layout do número.
  4. AVISO (modal_seconds): a janela de confirmação dupla de sempre (ver
     MatchUI._begin_dual_confirm), com o título e a única linha daquele
     evento — 20s pra leitura, e os DOIS precisam dar OK.
  5. SAÍDA (out_seconds): o holofote se dissolve e o jogo volta a andar.

O HOLOFOTE. Durante os quatro tempos o mapa inteiro fica em preto-e-branco e
só a célula do evento continua colorida, pulsando (ver MatchUI.
_update_event_dim_and_zoom, que passou a olhar este sistema ANTES do
congelamento dramático). Isso já existia como um flash de 1,5s no
nascimento da relíquia; o que faltava era ele DURAR o tempo da leitura, que
é justamente quando o jogador está procurando "onde é isso?".

SEM ZOOM: a câmera fica parada. O zoom que vinha junto (herdado do flash da
relíquia) foi cortado a pedido do usuário — "tira esse zoom, só tá
atrapalhando... vamos deixar o zoom só pros interromper e feint e torre
neutra". Ele mexia o tabuleiro por baixo do cartaz e da janela, e o P&B
sozinho já responde a pergunta "onde é o evento?".

POR QUE UM SISTEMA SÓ, E NÃO UM AVISO POR EVENTO. Foi pedido assim ("seja
ele qual for, pq aí já aproveitamos e aplicamos em todos") e é o que faz o
jogo ENSINAR: a segunda vez que a coisa acontece, o jogador já sabe a
gramática — para tudo, aparece EVENTO, aparece a janela, o bicho está
piscando ALI. Quem chama é quem faz o evento nascer:
MapEventSystem._announce_prize (relíquia, wave e células) e
TowerSystem._tick_blackout (o gerador do apagão).

ONLINE. É estado do HOST que viaja pronto no retrato (NetMatch.
build_snapshot -> "event_stage"): o cliente só espelha kind/cell/fase e
conta o tempo no relógio LOCAL dele a partir da fase que chegou — mesma
técnica do congelamento dramático e do próprio dual_confirm. O cliente
nunca avança fase sozinho.
```

<a id="texts"></a>
## `TEXTS`

```
O texto de cada evento, por id de prêmio (ver MapEventSystem.PRIZES /
ATTRIBUTE_PRIZES e BlackoutShield.PRIZE). Curto de propósito — o pedido foi
explícito: "tem q explicar direito mas sem muito texto!!", e nada de
explicar a REGRA (quem leva, o que acontece se ninguém for). A regra o
jogador aprende jogando; a janela só diz o que é e manda ir.
```

<a id="call-to-action"></a>
## `CALL_TO_ACTION`

```
A ÚNICA linha de regra que sobrou, igual pros três: o que o jogador tem que
FAZER. Era isso que estava faltando ("o que realmente falta é sinalizar
onde é o evento... isso está nebuloso demais") — e ela casa com o holofote,
que está piscando exatamente na célula de que a linha fala.

2026-09-09: encurtada de "MANDE SEU HERÓI ATÉ A CÉLULA EM DESTAQUE!" pra
"CORRA PRO BRILHO!" — a janela passou a usar a Press Start 2P (monoespaçada,
uma "em" por letra) e, além de a frase antiga não caber grande, a fonte não
tem vogal acentuada MAIÚSCULA: "HERÓI" saía "HERóI". Mesma razão dos títulos
de TEXTS terem perdido os acentos em caixa alta ("BAÚ DE OURO" -> "TESOURO!",
"CÉLULA DE VELOCIDADE" -> "MAIS VELOCIDADE").
```

<a id="begin"></a>
## `begin`

```
HOST: começa a chegada. `prize` é o dicionário do prêmio (só o "id"
interessa aqui). Devolve false quando o evento não tem texto cadastrado —
nesse caso quem chamou segue com o comportamento antigo em vez de abrir uma
janela vazia.
```

<a id="bloco-5"></a>
## `bloco-5`

```
COMO O MUNDO PARA DURANTE O CARTAZ. Exatamente como a janela de aviso
faz (ver MatchUI._begin_dual_confirm) — e NÃO pelo congelamento dramático
de 1,5s que este trecho usava antes. Motivo: o congelamento tem prazo
próprio e, ao vencer, o _thaw devolve Engine.time_scale sozinho; como a
janela abre no mesmo instante e zera o time_scale de novo, os dois
brigariam pelo relógio e o mundo voltaria a andar POR BAIXO do aviso.
Um dono só do tempo, do cartaz até o OK.

Online não usa time_scale (isso mata a Fusion, ver o CLAUDE.md do projeto):
a simulação para pelo portão manual do MatchLoop, que agora também olha
holding_time() — e a rede segue viva nos dois sentidos, que é o que faz o
OK do outro jogador chegar. Nada de begin_net_freeze_grace aqui: a
carência existe pra um congelamento por Engine.time_scale, e este caminho
não tem nenhum.
```

<a id="bloco-6"></a>
## `bloco-6`

```
FECHA TODO MENU/MIRA ABERTO (2026-09-08, pedido do usuário: "feche todos os
menus que estão abertos, clicados, etc... para não ter esse problema"). O
congelamento acima para o mundo mas não desmonta um menu de contexto de
torre / fantasma / mira por toque que o jogador deixou no ar — e os botões
desse menu não passam por can_act(). Ver OrderPlanning.
abort_planning_ui_for_event.
```

<a id="apply-net"></a>
## `apply_net`

```
CLIENTE: espelha o que veio no retrato. A fase MUDANDO é o que reancora o
relógio local — o mesmo padrão do congelamento dramático (ver
NetMatch._apply_freeze_window): mandar o instante do host seria mandar um
relógio de outra máquina.
```
