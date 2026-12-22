# Notas de `scripts/rituals/ai_brain.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
ai_brain.gd — a IA da dificuldade DIFÍCIL (2026-08-30).

A IA FÁCIL continua sendo a cadeia de prioridades de
ritual_system._choose_enemy_order: abertura fixa de 3 lances + uma fila de
"se der, faz isso; senão, aquilo". Ela é previsível de propósito — depois de
3 partidas dá pra recitar o que ela vai fazer.

Esta aqui NÃO tem cadeia de prioridade e NÃO tem abertura fixa. Toda virada
ela:
  1. LÊ o tabuleiro (ver _read_board): ouro, torres dos dois lados, quem está
     empurrando o campo, quanto núcleo cada um ainda tem, o que o herói azul
     está canalizando, o que está aceso no meio do mapa.
  2. LISTA todos os lances legais que ela poderia fazer agora — construir cada
     arquétipo em cada zona, evoluir cada torre, capturar o Altar, profanar
     cada torre azul, interromper, mandar wave, correr pra relíquia,
     e blefar cada um deles.
  3. DÁ NOTA a cada lance com a mesma unidade (utilidade), soma um ruído
     pequeno e escolhe a maior nota.
  4. Se a melhor jogada de VERDADE ainda não cabe no ouro dela e falta pouco,
     ela GUARDA a virada (devolve {}) em vez de torrar o cofre em qualquer
     coisa barata.

Por isso ela usa "as mecânicas todas" sem seguir roteiro: nenhuma ação está
ligada a um turno, todas competem pela mesma nota, e o que muda a nota é o
estado do jogo. Profanar só ganha quando ela tem exército no campo pra
aproveitar a torre calada; a célula de força ganha de quase tudo porque ela
vale mais que uma torre.

── SEM "APRENDIZADO" DE CONTADOR (removido 2026-08-30) ────────────────────
Uma versão anterior desta IA acumulava crenças estatísticas a partida
inteira (o quanto o azul blefa, o quanto ele usa INTERROMPER) e ajustava o
comportamento em cima disso. Pedido do usuário pra tirar: "ela começou boa
e foi piorando com o tempo" — um contador que só cresce (nunca esquece)
deixa a IA cada vez mais deformada pela AMOSTRA PEQUENA e RUIDOSA das
primeiras viradas, e não existe jeito de "desaprender" um mau começo no
meio da partida. Toda decisão hoje usa só o ESTADO ATUAL do tabuleiro
(_read_board) e memória CURTA que expira sozinha em poucas viradas (ver
last_feint_beat/last_interrupted_target abaixo) — nada que se acumule por
100 viradas e vá empurrando a IA pra um canto cada vez mais estranho.

── REGRA DE JOGO LIMPO ────────────────────────────────────────────────────
Ela lê APENAS o que o jogador também vê na tela: ouro dos dois lados (está no
HUD), torres, tropas, núcleos, e o RÓTULO PÚBLICO do ritual azul. O tipo cru
de game.blue_project entrega o blefe ("feint_capture" em vez de "capture") —
por isso ninguém aqui lê project.type direto: tudo passa por
_blue_public_project(), que mascara o blefe exatamente como o jogo mascara
pro jogador.

Nasce em arcane_feint_match._ready (game.ai_brain) e vive a partida inteira —
o temperamento sorteado e a memória curta precisam sobreviver entre viradas.
```

<a id="aggression"></a>
## `aggression`

```
─── TEMPERAMENTO ──────────────────────────────────────────────────────────
Sorteado UMA vez por partida: duas partidas seguidas contra a mesma IA não
jogam igual. `aggression` pesa nos lances de ataque (profanar, wave,
blefe), `patience` no quanto ela topa guardar ouro esperando uma jogada
maior, `noise` no ruído somado a toda nota (é o que impede a leitura
"ele sempre faz X nessa situação").
```

<a id="last-interrupted-target"></a>
## `last_interrupted_target`

```
O alvo (e a virada) do último ritual REAL dela que foi cancelado. Evita ela
insistir na CÉLULA EXATA que acabou de custar 30-45 de ouro por nada — o
padrão mais fácil de um jogador explorar (plantar o herói do lado e nunca
sair) — sem precisar de nenhuma estatística de longo prazo: passadas
`INTERRUPTED_MEMORY_BEATS` viradas ela esquece e volta a tentar ali
normalmente. Ver note_own_ritual_interrupted/_recently_interrupted_here.
```

<a id="commitment-base"></a>
## `COMMITMENT_BASE`

```
Prioridade mínima pra ela LARGAR um ritual já em andamento e sair pra fazer
outra coisa (ver _commitment). O jogador tem esse direito (largar o cast e
clicar outra ação); a IA fácil não usa, esta usa — mas só quando a nota do
novo lance passa com folga do que ela já tem meio construído.
```

<a id="feint-min-score"></a>
## `FEINT_MIN_SCORE`

```
Nota mínima pra um blefe entrar na lista (ver _add_feint_options). Existe pra
impedir o vício mais fácil de uma IA de utilidade: sem ouro pra nada que
presta, o blefe de 10 vira a única coisa "acessível" e ela passa a partida
blefando por falta de opção — que é exatamente o comportamento que o usuário
já tinha rejeitado na IA antiga ("ela só fica fazendo feint").
```

<a id="wave-min-score"></a>
## `WAVE_MIN_SCORE`

```
Nota mínima pra uma WAVE entrar na lista. Mesmo espírito do piso do blefe,
por um motivo específico: WAVE é a única ação que sobra quando ela está
canalizando um ritual (ver _allowed_while_casting), então sem um piso ela
encheria toda virada de obra com uma leva de 3 corpos só porque era a única
coisa disponível. Com o piso, a leva só sai quando o campo pede mesmo.
```

<a id="bloco-7"></a>
## `bloco-7`

```
WAVE saiu do repertório da IA (pedido do usuário 2026-08-30): não é uma
ação que o jogador enxerga como opção, então a IA anunciando "WAVE" só
confundia. _add_wave_options fica como código morto inofensivo.
_add_wave_options(options, board)
```

<a id="toll"></a>
## `toll`

```
WAVE não tira o herói do lugar (ver ritual_system._begin_order: ela
resolve na hora e o ritual continua canalizando), então não paga o
pedágio de largar o que já começou — mas ainda precisa ter nota
positiva, como todo lance (ver WAVE_MIN_SCORE).
```

<a id="worth-saving"></a>
## `_worth_saving`

```
Vale mais esperar? Só quando falta POUCO (a conta é em viradas de renda) e o
lance esperado é bem melhor que o que cabe agora. `patience` mexe na margem;
um núcleo apanhando corta a espera na hora — quem está levando dano não
economiza.
```

<a id="allowed-while-casting"></a>
## `_allowed_while_casting`

```
Que tipo de lance pode tirar o herói de um ritual JÁ EM ANDAMENTO.

Só os REATIVOS — aquilo que só existe agora e não vai esperar: cancelar um
ritual do jogador, correr pro evento que
acendeu no meio do mapa. (WAVE entra na lista por outro motivo: ela nem mexe
no herói.)

Começar OUTRO ritual nunca entra. Sem esta regra a IA entra num laço fácil
de reproduzir e visto no teste de 2026-08-30: com o cofre cheio, a nota de
"construir torre" (~66) passava o pedágio de largar o ritual (58) e ela
trocava de obra TODA virada — 33 viradas, 33 ordens de torre, ZERO torre no
chão. Construir não é uma emergência: se valia a pena, vai continuar valendo
daqui a duas viradas, com a torre anterior já de pé.
```

<a id="bloco-11"></a>
## `bloco-11`

```
═══════════════════════════════════════════════════════════════════════════
 CRENÇAS FIXAS + MEMÓRIA CURTA
═══════════════════════════════════════════════════════════════════════════
Removido 2026-08-30 (pedido do usuário): não existe mais nenhum contador
que acumula a partida inteira e desvia o comportamento com o tempo — ver o
comentário grande no topo do arquivo ("SEM APRENDIZADO DE CONTADOR"). As
duas "crenças" abaixo são valores FIXOS, iguais em toda virada da partida.
```

<a id="note-own-ritual-interrupted"></a>
## `note_own_ritual_interrupted`

```
Chamada pelo ritual_system quando é ELA (não o azul) quem acaba de ser
interrompida — ver o gêmeo em ritual_system._mark_cancelled_ritual (o
`if team == "red"` logo depois do gancho do blefe azul). Só guarda ONDE e
QUANDO, pra _recently_interrupted_here — nenhuma estatística acumulada.
```

<a id="recently-interrupted-here"></a>
## `_recently_interrupted_here`

```
O alvo já levou um INTERROMPER dela há pouco? Memória CURTA (6 viradas) —
não é uma taxa que cresce com a partida, é só "isso aconteceu bem agora,
tenta outra célula" (o jogador só tem UM herói de guarda por vez, então
voltar pro mesmo lugar 6+ viradas depois pode até valer — o problema é
insistir na hora).
```

<a id="blue-public-project"></a>
## `_blue_public_project`

```
O ritual azul COMO O JOGO MOSTRA — ver a "regra de jogo limpo" no topo.
"feint_capture" vira "capture", "feint" (blefe de construção) vira "tower":
exatamente o que a FASE DE REVELAÇÃO escreve na tela pro jogador quando é a
IA que blefa.
```

<a id="add-build-options"></a>
## `_add_build_options`

```
CONSTRUIR. Uma opção por (arquétipo x zona) que couber. A nota pesa três
coisas: quantas torres ela já tem (fundação vale muito, a sexta torre vale
pouco), se a zona alimenta o lado quente do campo, e se o núcleo dela está
apanhando (torre é a única defesa permanente do jogo).
```

<a id="slot-counts"></a>
## `slot_counts`

```
Quantas torres ela JÁ TEM de cada arquétipo — diferente de `owned`
(o total, qualquer tipo). Existe pra punir DIRETAMENTE a cópia repetida
do mesmo arquétipo (2026-08-30, pedido do usuário: "ela tá criando
várias torres nv1 melee base no topo, sem sentido"). Sem isto, uma zona
larga o bastante pra caber 4-5 melee_base (a mais barata, sempre com o
menor desconto de custo) enchia inteira de nível 1 antes de qualquer
upgrade competir de verdade — a penalidade genérica por TOTAL de torres
(`owned`, logo abaixo) não distingue "5 torres variadas" de "5 melee_base
iguais", e a 6ª cópia idêntica continuava pontuando quase igual à 1ª.
```

<a id="bloco-17"></a>
## `bloco-17`

```
Cada CÓPIA a mais do mesmo arquétipo rende cada vez menos —
a 2ª melee_base ainda vale a pena (cobre a outra zona), a
3ª/4ª já competem mal contra evoluir as que existem ou
tentar outro arquétipo.
```

<a id="score"></a>
## `score`

```
Base subiu de 46 pra 58 e o corte por tabuleiro ainda vazio (`owned < 3`)
ficou mais leve — pedido do usuário 2026-09-04: "ela tá dando muito
profanar em seguida", ou seja EVOLUIR precisa competir de verdade com
PROFANAR (ver _add_profane_options) em vez de perder quase sempre
enquanto o tabuleiro dela não tem 5+ torres.
```

<a id="add-profane-options"></a>
## `_add_profane_options`

```
PROFANAR. Calar uma torre azul por PROFANAR_BEATS turnos só compensa quando
ela tem exército no campo pra aproveitar a lane aberta — por isso a nota
crua é baixa e quase tudo vem de `push` e do nível da torre alvo. É
exatamente o "não sempre, só quando ela achar que deve".
```

<a id="score-2"></a>
## `score`

```
Nota base e multiplicadores cortados (pedido do usuário 2026-09-04: "ela
tá dando muito profanar em seguida") — PROFANAR virou uma opção mais
rara e mais cara de justificar, pra EVOLUIR (_add_upgrade_options,
subiu junto) e CONSTRUIR competirem de verdade pelo ouro dela em vez de
ela encadear profanar toda vez que push está alto.
```

<a id="bloco-21"></a>
## `bloco-21`

```
Profanar seguido é o exato padrão reclamado: ela não larga o alvo (ou
troca de torre) turno sim, turno não. Mesmo freio de "last_action_type"
que TORRE e EVOLUIR já tinham, só que mais pesado — profanar de novo
precisa vir de um lance bem melhor, não só o de sempre.
```

<a id="add-interrupt-options"></a>
## `_add_interrupt_options`

```
INTERROMPER. A conta é de aposta, não de prioridade: ela estima o que o
ritual azul custou, desconta os 30 que vai pagar, soma o estrago de negar
aquela jogada específica — e multiplica tudo pela chance de NÃO ser blefe
(ver bluff_belief). Se o jogador sai de um ritual vivo para o baú, a IA zera
a chance de blefe: FeintLock não permite que um blefe de pé vá ao baú. Esse
sinal público torna o INTERROMPER seguro enquanto o projeto continua visível.
```

<a id="bloco-23"></a>
## `bloco-23`

```
SEM CARGA, SEM CANCELAMENTO (2026-09-06). Antes deste gate a IA montava a
opção inteira e só era barrada lá na frente pelo ouro; hoje o ouro quase
sempre passa (cancelar custa 0 com carga na mão), então o gate tem que
ser este. Ver scripts/match/interrupt_charges.gd.
```

<a id="spend"></a>
## `spend`

```
O QUE CANCELAR CUSTA PRA ELA (2026-09-06): desde as CARGAS DE INTERROMPER
(ver scripts/match/interrupt_charges.gd) o preço quase nunca é ouro — é
uma carga. A conta continua em escala de ouro porque é assim que ela
compara com construir/evoluir, então a carga entra convertida por
InterruptChargeTuning.ai_charge_value_gold. Sem carga na mão ela nem
chega aqui (o gate está no topo desta função).
```

<a id="ct"></a>
## `ct`

```
Morder um blefe hoje custa MAIS do que a carga gasta: o blefador ganha uma
carga em cima (InterruptChargeTuning.feint_bite_reward), e essa carga vai
ser usada contra ela. É o loop que faz o blefe existir, e a IA tem que
senti-lo na conta ou vai morder tudo.
```

<a id="bloco-26"></a>
## `bloco-26`

```
`expected` cru viaja junto desde 2026-09-06: o INTERROMPER REATIVO
(ver reactive_interrupt_option) precisa de um piso em ESPERANÇA DE
GANHO, não em nota — a nota já vem somada de 28 pra poder competir
com construir/evoluir numa lista, e esse 28 não quer dizer nada
quando a única pergunta é "vale correr atrás disto agora?".
```

<a id="charge-tuning"></a>
## `_charge_tuning`

```
─── AS TRÊS PERGUNTAS SOBRE CARGA QUE A IA FAZ (2026-09-06) ───
Ficam juntas aqui em vez de espalhadas porque a de cima (`_add_interrupt_
options`) e a de baixo (`_add_feint_options`) TÊM que concordar: uma decide
morder, a outra decide oferecer a isca, e se as duas avaliarem a carga por
números diferentes a IA blefa contra si mesma.
```

<a id="reactive-interrupt-option"></a>
## `reactive_interrupt_option`

```
─────────── INTERROMPER REATIVO: A DECISÃO DENTRO DO COMBATE ───────────
(2026-09-06) `choose_order` roda no FECHAMENTO da janela de decisão, junto
com a ordem do jogador (ver arcane_feint_match._commit_orders) — e é
exatamente por isso que a IA tinha PARADO de cancelar. Com o ritual de 1
virada (EconomyTuning.project_ticks), no instante em que ela escolhe o
ritual do jogador ainda não existe: ele nasce em `game.blue_project` alguns
segundos DEPOIS, quando o herói azul chega no alvo, já dentro do combate.
`_add_interrupt_options` lia um `blue_view` sempre vazio e nunca sequer
entrava na lista. Não quebrou nada — ela só ficou ausente.

A correção não é adiantar informação pra ela (isso seria trapaça: ver a
ordem do jogador antes de comprometer a dela), é dar à IA o MESMO verbo que
o jogador tem no combate — ver TurnPhase.can_interrupt. Os dois olham o
mesmo tabuleiro, no mesmo tempo correndo, com a mesma dúvida de blefe.

Quem chama é AIInterruptWatch (scripts/rituals/ai_interrupt_watch.gd), uma
vez por virada, depois de um tempo de reação. Aqui só respondemos "vale?" —
quando e como executar é lá.

Devolve a opção completa (score/expected/cost/order) ou {} pra deixar passar.
```

<a id="bloco-29"></a>
## `bloco-29`

```
O MESMO PEDÁGIO de largar um ritual em andamento que a lista normal cobra
(ver _commitment/_allowed_while_casting). Sem ele a IA abandonaria a
própria obra toda virada pra correr atrás de qualquer ritual aceso — o
laço de 2026-08-30, só que na fase de combate.
```

<a id="add-wave-options"></a>
## `_add_wave_options`

```
WAVE. Três corpos entram na hora, sem ritual e sem o herói sair do lugar.
Serve pra duas coisas: estancar uma investida que já está perto do núcleo
dela, e fechar a partida quando o núcleo azul está baixo. Fora disso é ouro
caro por tropa, e a nota reflete isso.
```

<a id="lane"></a>
## `lane`

```
NÃO manda pela FAIXA DE VIRADA (ver comeback_lane_system.gd): lá a leva
não é wave, é o ritual do PORTAL, e a presença da IA na faixa vem sozinha
pelo reforço por batida (ComebackLaneSystem.on_beat_reinforcements, que
alimenta os DOIS times). Esta função, aliás, está desligada — ver a
chamada comentada em choose_order().
```

<a id="bloco-32"></a>
## `bloco-32`

```
WAVE é a única ação que ela pode disparar sem tirar o herói do ritual
(ver _allowed_while_casting), então sem freio ela encheria TODA virada de
canalização com uma leva — o que o usuário já tinha rejeitado em
2026-08-21 ("ficava difícil de ler de onde vinha a pressão"). Duas viradas
de intervalo devolvem a leitura: cada leva volta a ser um evento.
```

<a id="add-event-options"></a>
## `_add_event_options`

```
RELÍQUIA / CÉLULA DE ATRIBUTO. Ordem de MOVER, custo zero — e mesmo assim
costuma ser a jogada mais valiosa do turno quando o prêmio é uma célula.

O gate de `born_beat` que morava aqui era REGRA DE JUSTIÇA e saiu em
2026-09-06 junto com o gêmeo dele em MapEventSystem.on_orders_committed.
Ele existia porque a relíquia acendia DEPOIS de a ordem do jogador daquela
virada já estar selada: a IA podia reagir ao aviso, o jogador não. Esperar
uma virada igualava os dois.

A desigualdade acabou na raiz. A relíquia nasce no topo da virada (_start_beat
-> on_beat_start), a JANELA DE DECISÃO abre logo depois com o aviso já na
tela, e os dois lados comprometem no mesmo instante, no fechamento dela (ver
arcane_feint_match._commit_orders). Manter o gate agora inverteria a
injustiça: como a relíquia passou a ser decidida na virada do nascimento, a
IA simplesmente nunca disputaria nenhuma.
```

<a id="bloco-34"></a>
## `bloco-34`

```
GERADOR (ver blackout_shield.gd): não é prêmio, é DEFESA — vale o
tanto de torre que ela tem pra perder por um turno. Com fortaleza de
pé é a jogada mais valiosa da virada; com duas torres no mapa, quase
nada. Por isso a nota sai da contagem, não de um número fixo.
```

<a id="add-feint-options"></a>
## `_add_feint_options`

```
BLEFE. Custa 10 e não constrói nada — o que ele compra é a chance de o
jogador queimar 30 e uma virada de herói cancelando uma mentira.

O alvo do blefe NÃO é sorteado: ela espelha o melhor lance REAL que ela
teria feito agora (ver o laço abaixo). É o que faz a isca convencer — o
rótulo que aparece na tela do jogador é exatamente o que ela vinha fazendo.

Freios embutidos, pra não virar tique: blefe seguido penaliza pesado, e
blefar contra um jogador sem os 30 do INTERROMPER na mão não engana
ninguém — ele não teria como morder.
```

<a id="ct-2"></a>
## `ct`

```
O QUE ELA GANHA SE ELE MORDER (reescrito em 2026-09-06 com as CARGAS DE
INTERROMPER): a carga que ele torrou à toa, a carga que ELA ganha em cima
(feint_bite_reward — o prêmio que faz blefar virar munição, ver
interrupt_charge_tuning.gd) e a virada de herói que ele gastou correndo
atrás de nada. O que ela perde sempre: os 10 do blefe.
```

<a id="bloco-37"></a>
## `bloco-37`

```
Blefe repetido é blefe morto: quem blefou na virada retrasada não engana
ninguém agora, e blefar DUAS VEZES NA MESMA CÉLULA é entregar o jogo de
graça. Cinco viradas de janela, e o alvo repetido leva penalidade em cima
da penalidade.
```

<a id="bloco-38"></a>
## `bloco-38`

```
Freio de desenvolvimento: com o tabuleiro dela ainda vazio, os 10 do
blefe são uma virada de herói e meia torre que ela não vai ter. Blefar é
jogada de quem já tem o que proteger — antes disso é só ouro queimado
numa mentira sobre nada.
```

<a id="real-options"></a>
## `real_options`

```
CÓPIA da lista antes de mexer nela: o laço abaixo APPENDA em `options`, e
iterar o mesmo array que está crescendo é pedir laço infinito. Ordenada
por nota pra ela blefar a jogada mais forte que tinha em mãos, não a
primeira que apareceu na montagem da lista.
```

<a id="target"></a>
## `target`

```
A APOSTA (2026-09-07, ver scripts/match/feint_stake.gd): o blefe custa o
preço da ação que ele imita, então o número sai do MESMO lugar que o do
jogador — nada de FEINT_COST fixo aqui, senão a IA blefaria de graça
aquilo que o jogador paga caro.
```

<a id="contest-bid"></a>
## `contest_bid`

```
Lance no leilão de TORRE (dois rituais na mesma célula, ver
ritual_system._start_capture_contest_if_needed).

Regra do leilão de torre: o vencedor paga o próprio lance AO PERDEDOR e o
perdedor paga o dele ao banco — ou seja, os dois pagam. Então o lance é
literalmente "quanto isto vale pra mim", e não "quanto eu arrisco".
A faixa aleatória existe pra o jogador não conseguir decorar o número: ele
nunca sabe se ela veio com 40% ou com 90% do valor que ela enxerga.
```

<a id="event-bid"></a>
## `event_bid`

```
Lance no leilão de RELÍQUIA/CÉLULA (ver map_event_system._open_contest).

Unificado com o leilão de torre em 2026-08-30 (pedido do usuário: "o leilão
tem que ser um só"): aqui também o vencedor paga o próprio lance e o lance
inteiro vai pro PERDEDOR, nunca pro banco — perder sai sempre no lucro. Por
isso participar de QUALQUER disputa de relíquia é sempre racional pra ela,
mesmo com pouco ouro (ver AIBrain._add_event_options): o pior caso deixa de
ser "nada acontece" e vira "recebo o lance do vencedor de graça".
```
