# Notas de `scripts/match/turn_phase.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
turn_phase.gd — quem responde "o jogador pode agir AGORA?" (2026-09-06).

─── O PROBLEMA ───
Playtest com 3 amigos: 2 acharam o jogo "corrido, atropelado, sem entender
direito". O diagnóstico do usuário estava certo, mas a causa não é falta de
tempo — é SOBREPOSIÇÃO. Até aqui, DECIDIR a próxima ação e ASSISTIR o
combate moravam na mesma janela (os 7s de BEAT_LENGTH). Duas tarefas de
atenção competindo, nenhuma feita direito. E como o jogador PODIA agir a
qualquer instante, ele ficava em alerta o turno inteiro — nunca relaxava pra
ver o próprio show que o jogo estava dando. Palavras dele: "eu mesmo às
vezes quero ficar vendo o que tá acontecendo mas tô preocupado nas ações".

Esticar a janela sem separar não resolveria: só daria mais tempo pro jogador
ficar dividido.

─── A SEPARAÇÃO ───
O turno passa a ter duas fases explícitas, e é isto que este arquivo sabe:

  DECISÃO — o mundo está PARADO. É a antiga FASE DE REVELAÇÃO
  (reveal_phase.gd) esticada (TurnPhaseTuning.decision_seconds) e agora
  aberta em TODA virada, não só nas que tinham algo a revelar. O jogador lê
  as duas intenções e escolhe a dele com calma.

  COMBATE — o mundo roda e o dock inteiro está TRAVADO. Não dá pra fazer
  nada, então o cérebro para de vigiar e assiste.

Dentro da DECISÃO ainda há uma sub-fase de LEITURA (read_seconds): os
primeiros instantes são só pras placas de revelação subirem, com o dock
ainda apagado. Sem ela, "ver o resultado da escolha passada" e "escolher a
próxima" voltariam a competir — o mesmo problema, num espaço menor.

─── O QUE ESTE ARQUIVO NÃO FAZ ───
Não cria a pausa (quem faz isso é reveal_phase._begin_order_reveal, que
chama ritual_system._begin_dramatic_freeze), não desenha nada (ver
scripts/ui/turn_phase_banner.gd) e não guarda estado de partida. Ele só LÊ
o estado que já existe (game.reveal_until_ms, game.reveal_started_ms,
game.beat) e responde perguntas. Os números moram todos no .tres.

─── ONLINE ───
Não precisou de campo novo no retrato (padrão 1 do CLAUDE.md). A janela de
decisão do cliente é a mesma janela de revelação que o host já mandava —
`reveal_seconds_left` + `reveal_total_seconds`, reancoradas no relógio local
por net_match._apply_reveal_window, que reconstrói `reveal_started_ms`
justamente pra encenação bater. Como TUDO aqui é derivado desses dois
campos, host e cliente respondem igual sem nenhum trabalho extra.

Nasce em arcane_feint_match.gd (turn_phase := TurnPhase.new(self), ver
_ready()) — mesmo padrão dos outros delegates.
```

<a id="last-decision-beat"></a>
## `_last_decision_beat`

```
Última virada em que uma fase de decisão esteve aberta de verdade. É a
válvula de segurança (ver TUNING.unlock_after_beats_without_decision):
se a janela sumir por muitas viradas, a trava do combate se solta sozinha
em vez de trancar o jogador fora do próprio jogo. -1 = nenhuma ainda.
```

<a id="local-commit-beat"></a>
## `_local_commit_beat`

```
ESTA MÁQUINA já entregou a jogada desta virada? (ordem selada, ESPAÇO ou
auto-avanço). É o lado LOCAL do par com NetMatch.client_committed_this_beat,
que responde a mesma pergunta sobre o OUTRO lado. Sem este carimbo o host
não tinha como fechar a janela quando o cliente decidia DEPOIS dele: o
commit_now() dele já tinha ido embora com "aguardando o oponente" e ninguém
reavaliava (ver peer_committed). -1 = nenhuma ainda.
```

<a id="note-window-skipped"></a>
## `note_window_skipped`

```
A JANELA DESTA VIRADA FOI PULADA DE PROPÓSITO — conta como se ela tivesse
acontecido (2026-09-06, bug relatado pelo usuário: "no turno 2 as docks
estão destravadas, dá pra agir com o fight acontecendo").

Quem pula é reveal_phase._begin_order_reveal, no caso do
game.skip_next_decision_window: a PREPARAÇÃO do Turno Zero já foi a janela
daquela virada, então abrir outra cobraria a mesma pausa duas vezes. Só que
a válvula de segurança de can_act() ("só trava quem JÁ TEVE a janela desta
virada") não sabia diferenciar "pulada de propósito" de "nunca chegou" — e
destravava o dock a virada inteira, bem no primeiro combate da partida, que
é justamente onde o jogador está aprendendo que combate é hora de assistir.

Carimbar a virada aqui é o suficiente: a válvula continua valendo pro caso
que ela existe pra cobrir (o retrato do cliente online que se perde no
caminho, ver can_act).

OUTROS motivos de a janela não abrir (leilão aberto, relíquia congelando a
virada, modal de confirmação dupla — ver reveal_phase._begin_order_reveal)
continuam caindo na válvula, ou seja, destravam o dock naquela virada. Foi
decisão consciente e não medida em jogo: naqueles casos o jogador teve OUTRA
pausa no lugar da janela, e travar por cima poderia deixá-lo sem nada a
fazer numa virada inteira. Se aparecer relato de "consegui agir durante a
luta" depois de um leilão ou de uma relíquia, é aqui que se carimba também.
```

<a id="tick"></a>
## `tick`

```
Chamada UMA vez por quadro, do topo de MatchUI._update_ui(). Aquele é o
único ponto por onde host e cliente passam sempre: o _process do host tem
meia dúzia de `return` antecipados (pausa de menu, congelamento, turno zero)
e o cliente nem chega no _process de simulação — mas todos eles chamam
_update_ui antes de sair.
```

<a id="bloco-6"></a>
## `bloco-6`

```
BORDA COMBATE -> PLANEJAMENTO: é aqui que o clique que o jogador deu no
meio da luta finalmente vira ação. Antes do bloco de fechamento porque um
quadro nunca é as duas coisas.
BORDA COMBATE -> JANELA: uma mira de INTERROMPER armada e não apontada não
atravessa (o inverso de _on_decision_closed, que cuida do caminho oposto).
Ela não vale nada aqui dentro — o cancelamento é verbo de batalha, ver
can_interrupt — e deixar o botão aceso na janela seria mentir.
```

<a id="bloco-7"></a>
## `bloco-7`

```
REENTRÂNCIA: _on_decision_closed chama _cancel_targeting, que chama
_update_ui, que chama tick() de novo. Hoje a recursão morre sozinha
(na segunda passada selected_action já está vazio), mas depender
disso é frágil — a trava deixa a regra explícita.
```

<a id="auto-advance-scheduled"></a>
## `_auto_advance_scheduled`

```
AUTO-AVANÇO QUANDO NÃO HÁ O QUE DECIDIR (2026-09-06, pedido do usuário:
"quando falta mais de 1 turno pra ação ficar pronta, eu NÃO tenho que ficar
apertando ESPAÇO pra passar o turno — a ação que eu quero já está setada lá,
deve passar direto". 2ª passada, com print: "não funcionou... ação agendada,
herói parado na base ocioso").

O erro da 1ª passada foi mirar SÓ a ordem que espera ouro ("AGENDADA: N
Turnos"). O jogador quer o mesmo alívio nas OUTRAS janelas mortas: enquanto
o herói já está cumprindo uma ordem (andando/castando por N turnos) ou já
tem a PRÓXIMA selada e só esperando a vez, cada janela de decisão é um
ESPAÇO obrigatório sobre uma tela onde ele não pode/não quer fazer nada — o
herói nem fica livre pra aceitar ordem nova enquanto está ocupado (ver
beat_cycle.consume_blue_queued_order, guard `blue_free_for_new_order`).

Então a janela fecha sozinha, depois de um respiro curto de leitura, SEMPRE
que o jogador chega nela SEM nada em curso de decisão (não clicou ação, não
há clique guardado) E o herói dele já está comprometido — ordem selada,
ordem em execução ou ritual em andamento. Uma janela de mãos vazias (herói
ocioso, nada na fila) NÃO é pulada: aí sim há uma escolha a fazer.

Se o jogador ENCOSTAR no dock durante o respiro, `selected_action` deixa de
estar vazio e o auto-avanço para naquela janela — dá pra usar o tempo pra
enfileirar a ordem seguinte, é só começar a mirar.

commit_now() é EXATAMENTE o mesmo caminho do ESPAÇO manual: respeita o
cliente online (não fecha nada lá), ignora o piso de leitura de propósito e
deixa ritual_system._update_freeze devolver o Engine.time_scale no quadro
seguinte.
```

<a id="bloco-9"></a>
## `bloco-9`

```
CLIENTE online ENTRA AQUI desde 2026-09-06 (2ª passada): antes ele saía
na primeira linha porque commit_now() não sabia falar com o host, e o
resultado era o lado dele pagando a janela inteira em TODA virada morta.
Agora commit_now() manda um "PASSEI" pelo mesmo canal das ordens, então o
auto-avanço vale pros dois — só quem FECHA a janela continua sendo o host.
Já entregou a jogada desta virada? Então não há o que avançar (e, no
cliente, mandar o aviso duas vezes).
```

<a id="nothing-to-spend"></a>
## `_nothing_to_spend`

```
SEM OURO PRA NADA (2026-09-06, pedido do usuário: "quando ele tiver zero de
gold tem que passar automaticamente também").

É a irmã de _local_commitment_in_flight: aquela cobre "o herói já tem o que
fazer", esta cobre "não há o que MANDAR ele fazer". As duas descrevem a
mesma coisa — uma janela que não muda nada pra este jogador — e no ritmo
atual (renda de 10, ação mais barata de 10) a segunda acontece bastante,
principalmente logo depois de uma torre cara.

As ações de custo ZERO seguram a janela: enquanto houver RELÍQUIA no mapa
(ir buscar é de graça e é a decisão mais importante da virada) o auto-avanço
não age. O ritual PAUSADO não precisa de ressalva — ele já entra por
_local_commitment_in_flight.
```

<a id="bloco-11"></a>
## `bloco-11`

```
ATORDOADO não tem o que mandar o herói fazer nem que o ouro sobre — e a
relíquia no mapa também não segura a janela, porque ele não pode ir
buscar. Sem esta linha o jogador punido ficaria os 10 segundos de decisão
inteiros olhando um dock apagado; com ela a virada dele passa sozinha e o
castigo é rápido de assistir. Ver scripts/match/hero_stun.gd.
```

<a id="enforce-window-deadline"></a>
## `_enforce_window_deadline`

```
JANELA ÓRFÃ: `reveal_until_ms` marcado com NENHUM congelamento por trás.

A janela e o congelamento nascem juntos (ver reveal_phase._begin_order_reveal)
e morrem juntos (ritual_system._thaw apaga os dois quando freeze_kind é
"reveal"). Quando esse par se desfaz — o congelamento acaba por um caminho
que não é o _thaw da revelação, ou outra cena toma o slot no meio —, sobra um
`reveal_until_ms` no futuro sem nada segurando o mundo. O efeito na tela é o
que o usuário relatou em 2026-09-06: "a tela travada nisso o turno todo", as
placas de revelação penduradas e o véu por cima enquanto o relógio corre e a
partida anda por baixo. Pior, `deciding()` fica true, então a fase mente pro
dock inteiro — o jogo se comporta como se ainda fosse a sua vez.

Isso sempre foi possível; ficava escondido porque o bloco de
arcane_feint_match._process que fecha a janela reentrava A CADA QUADRO (por
`beat_resolve_pending` preso em true) e reescrevia `reveal_until_ms = 0` de
graça, quadro após quadro. Ao consertar aquela reentrância a máscara caiu.

A varredura fica AQUI porque tick() é o único ponto por onde host e cliente
passam todo quadro (ver o comentário dele), e é barata: duas leituras de
inteiro. Não tenta adivinhar QUEM deixou a janela órfã — só garante que ela
não sobreviva ao congelamento que a sustentava.

EXCEÇÃO `_coach_holding()` (2026-09-09): a GUIA DA PRIMEIRA PARTIDA segura o
mundo pelo match_loop (FirstMatchCoach.holding_time) nas etapas obrigatórias,
NÃO por freeze_until_ms — e o mesmo gate empurra `reveal_until_ms` /
`reveal_started_ms` junto, todo quadro. Então a janela continua legítima
(prazo de pé, mundo de fato parado), só sem freeze. Sem este guard, a etapa
MENTIR matava a própria janela e `can_act()` travava o clique no botão (ver
#bloco-23). Quando a etapa acaba (holding_time falso), o prazo real alcança
`reveal_until_ms` e a janela fecha normal.
```

<a id="bloco-13"></a>
## `bloco-13`

```
─────────────── PRAZO VENCIDO: FECHA, E FECHA DE VERDADE ───────────────
Até aqui o fim da janela dependia INTEIRAMENTE de ritual_system.
_update_freeze bater no prazo do congelamento — e ele só roda se
arcane_feint_match._process chegar naquele bloco. Qualquer caminho que
devolva `_process` antes (e existem meia dúzia deles: turno zero, menu,
pausa do outro lado, fim de partida) deixava a janela ABERTA PRA SEMPRE:
tela escura, placas de revelação penduradas e o dock achando que ainda é
a sua vez, até o jogador selar uma ordem na mão e o commit_now fechar.
Foi exatamente o que o usuário relatou em 2026-09-06 ("a tela travada, só
sai quando eu clico numa ação").

A janela agora tem prazo PRÓPRIO, medido no relógio de parede que ela
mesma carrega (reveal_until_ms), e o descongelamento é consequência —
não a causa. _thaw direto, e não `freeze_until_ms = now`: pôr o prazo no
passado só adianta o mesmo _update_freeze que pode nunca rodar.
```

<a id="buffer"></a>
## `buffer`

```
───────────────── AÇÃO GUARDADA (clique no meio do combate) ─────────────────
O jogador clica no dock durante a luta o tempo todo — é o reflexo mais
natural do mundo, e o próprio usuário continuou fazendo isso depois de
conhecer a regra ("eu tô sempre tentando fazer ação programada no meio do
fight"). Um buzzer ensina a regra na marra e irrita; guardar o clique
transforma o reflexo em atalho.

O que fica guardado é só a INTENÇÃO sem alvo (qual ação, qual arquétipo) —
nunca uma ordem selada. Quando a janela abre e a leitura vence, ela é
aplicada como se o jogador tivesse acabado de clicar, e ele continua livre
pra trocar de ideia com o tempo parado (clicar outro botão simplesmente
sobrescreve, que é como _select_action sempre funcionou). Ou seja: guardar
NÃO é agir no combate. É chegar na sua vez com o dedo já no lugar.
```

<a id="on-planning-opened"></a>
## `_on_planning_opened`

```
Chamada UMA vez, no quadro em que o dock acende. Consome o que estava
guardado — sempre, mesmo se a ação for recusada lá dentro por falta de ouro
ou de espaço: um clique guardado vale por UMA janela, senão ele voltaria
sozinho na virada seguinte sem o jogador ter pedido.
```

<a id="bloco-16"></a>
## `bloco-16`

```
MatchConfig.player_variant, a MESMA fonte do clique normal (ver
MatchUI._on_tower_slot_pressed) — sem isto a torre guardada
nasceria na variante padrão e o atalho viraria armadilha pra quem
equipou outra coisa no loadout.
```

<a id="on-decision-closed"></a>
## `_on_decision_closed`

```
A janela fechou. Uma AÇÃO ESCOLHIDA MAS NÃO MIRADA (o jogador clicou em
CAPTURAR e o tempo acabou antes de ele clicar no alvo) não pode atravessar
pro combate: o dock está travado lá, então a mira ficaria pendurada até a
próxima janela, com o fantasma de torre grudado no mouse e o jogador sem
entender por que o clique dele não faz nada. Some com ela — é a mesma
regra honesta de um jogo de turno: não selou, não vale.

`_cancel_targeting` limpa só `selected_action`/`pending_tower_slot` (e com
isso o fantasma, ver tower_ghost._update_tower_ghost). A ordem SELADA
(game.queued_order/order_sealed) não é tocada — essa o jogador terminou de
dar, e é justamente ela que a próxima virada vai consumir.
```

<a id="bloco-18"></a>
## `bloco-18`

```
order_planning direto, e não game._cancel_targeting(): o repasse de 1
linha que o comentário de arcane_feint_match.gd:1350 promete nunca
chegou a existir pra esta função (só _select_action/_plan_at ganharam o
deles). Todo mundo que cancela mira mora DENTRO de order_planning, então
a falta nunca tinha aparecido.
```

<a id="decision-fraction-left"></a>
## `decision_fraction_left`

```
Fração da janela de decisão que AINDA resta (1 -> 0). É o que a TurnBar
desenha durante a pausa: sem isto ela ficaria congelada (beat_left não anda
com o tempo parado) e o jogador não teria como saber quanto ainda tem pra
pensar. Cronômetro escondido é pior que cronômetro curto.
```

<a id="can-act"></a>
## `can_act`

```
─────────────────────────── A TRAVA ───────────────────────────
`can_act()` é a pergunta única que o input inteiro faz. Tudo que NÃO é a
trava do combate continua sendo decidido onde sempre foi (game_over, leilão,
cliente sem ordem, etc.) — aqui só respondemos pela fase.
```

<a id="bloco-21"></a>
## `bloco-21`

```
ATORDOADO NÃO JOGA (2026-09-07, ver scripts/match/hero_stun.gd). Vem
ANTES de tudo — inclusive da saída antecipada do tuning desligado e das
exceções de tutorial/turno zero/leilão logo abaixo — porque o
atordoamento não é a trava de FASE, é uma punição de partida: ela vale
mesmo com lock_actions_in_combat desligado, e o herói de estrelinha na
cabeça não pode continuar comprando torre porque um leilão abriu.
```

<a id="bloco-22"></a>
## `bloco-22`

```
CHEGADA DE EVENTO (2026-09-08, pedido do usuário: "quando um evento for
anunciado trave as docks e menus de torres... pra não ter esse problema").
Enquanto o cartaz EVENTO / o holofote P&B / a janela de aviso seguram o
mundo (ver EventStage.holding_time), o dock inteiro e os menus de torre
ficam TRAVADOS — o evento é o primeiro de tudo, ninguém arma ordem por cima
dele. Vem ANTES do atalho de tuning desligado (igual ao stun) e ANTES da
exceção de dual_confirm_kind logo abaixo: a janela do evento É um
dual_confirm, e sem esta linha ela liberava o dock durante a leitura.
```

<a id="bloco-23"></a>
## `bloco-23`

```
TUTORIAL: a lição segura o mundo no tempo dela e a revelação nem chega a
abrir (ver reveal_phase._begin_order_reveal), então a trava trancaria a
aula inteira. A faixa de instrução já é o gate de input dali (ver
TutorialSystem.apply_gate).

GUIA DA PRIMEIRA PARTIDA (2026-09-09, bug do MENTIR): mesmo raciocínio. As
etapas obrigatórias (evoluir / interromper / MENTIR) param o mundo pelo
match_loop (FirstMatchCoach.holding_time), NÃO por freeze_until_ms. MENTIR
é o único verbo do tutorial que passa por _select_action -> `can_act()`
(INTERROMPER é special-case em _select_action, EVOLUIR sai pelo menu da
torre). Sem este passe, `can_act()` caía em `planning_open()` -> a janela
tinha sido morta como órfã por _enforce_window_deadline (freeze_until_ms
== 0), `can_act()` virava false e o clique no MENTIR ia pro buffer — "é
como se não tivesse clicado". Por isso _enforce_window_deadline também
ganhou o guard `_coach_holding()` (ver #enforce-window-deadline).
```

<a id="bloco-24"></a>
## `bloco-24`

```
VÁLVULA DE SEGURANÇA: só trava quem JÁ TEVE a janela desta virada.

A janela tem uma lista comprida de motivos legítimos pra não abrir num
turno (reveal_enabled desligado nos testes, congelamento de evento por
cima adiando ela — ver game.reveal_pending_pause) e, no CLIENTE online,
ela só existe porque o retrato do host a trouxe: o canal é
unreliable_ordered, e o anúncio da pausa pode simplesmente se perder (ver
net_match._apply_reveal_window). Sem esta linha, um pacote perdido custava
ao cliente a virada INTEIRA — dock morto, clique morto, sem explicação.
Travar de verdade é um bug muito pior do que o conforto que a trava dá.

Comparar com a VIRADA (e não contar quadros ou segundos) é o que faz isso
funcionar dos dois lados sem estado novo: `beat` já viaja no retrato.
```

<a id="can-interrupt"></a>
## `can_interrupt`

```
─────────────── INTERROMPER: O VERBO DA BATALHA ───────────────
O único que roda AO CONTRÁRIO de todo o resto — aceso no combate, apagado na
janela de decisão. Isso não é preferência, é o que a matemática do turno de
1 tick obriga (ver EconomyTuning.project_ticks):

  • NA JANELA seria inútil OU quebrado. Inútil se virasse ordem agendada: o
    que se escolhe na janela N executa em N+1, e o ritual dele fecha no fim
    da N — sempre tarde demais. Quebrado se resolvesse na hora: com o mundo
    parado, a intenção dele revelada na sua frente e o herói atravessando o
    mapa por investida, você chamaria TODA vez sem risco nenhum. O blefe
    perde a graça quando calar é de graça.

  • NO COMBATE é exatamente o que o jogo quer: o relógio correndo, o ritual
    dele subindo na tela, e você decidindo se aquilo é verdade ou blefe.

Daí a forma do turno: janela parada = você COMPROMETE, batalha = você CHAMA.
Um verbo por fase. E é isto que faz a fase de combate valer a pena assistir
em vez de ser só espetáculo — o olho vai pro TABULEIRO procurando uma coisa
só, em vez de vigiar o dock com dez.
```

<a id="bloco-26"></a>
## `bloco-26`

```
É AQUI que o atordoamento paga a conta que o usuário pediu — "não quero
player dando interromper em cima de interromper no outro". Quem morde o
blefe fica sem o verbo da batalha justamente na virada em que o blefador
vai construir de verdade.
```

<a id="can-use-ultimate"></a>
## `can_use_ultimate`

```
O ULTIMATE só fica disponível durante o combate e inicia no clique. Esta
checagem também bloqueia fim de partida, introdução do combate, leilão,
confirmação dupla, preparação, chegada de evento, atordoamento e os últimos
instantes da virada. Recebe o time atuante para o host validar corretamente o
lado vermelho do cliente online.
```

<a id="stunned-here"></a>
## `_stunned_here`

```
O herói DESTA máquina está atordoado? "Desta máquina" e não "azul": no
cliente online quem segura este dock é o vermelho (ver
arcane_feint_match._local_build_team) — a mesma leitura que o chip do botão
INTERROMPER faz (MatchUI._dress_interrupt_button).
```

<a id="locked-by-phase"></a>
## `locked_by_phase`

```
Está travado POR CAUSA DA FASE (e não por game_over/leilão/etc.)? É o que
decide se a UI mostra o dock "apagado esperando a vez" em vez de
simplesmente desabilitado.

O ATORDOAMENTO conta como trava de fase de propósito: os dois apagam o dock
inteiro esperando uma virada passar, e é esse o desenho que o jogador já
aprendeu a ler. O que diferencia os dois na tela é o herói — atordoado tem
estrela na cabeça (ver o ramo de stun em match_renderer._draw_hero).
```

<a id="commit-now"></a>
## `commit_now`

```
DECIDIU, ACABOU (2026-09-06, pedido do usuário: "não acho que precisemos
apertar ESPAÇO pra passar o turno... eu decidi o que eu quero, ENTÃO PRONTO,
FOI DECIDIDO, PASSA LOGO o turno").

Chamada no instante em que uma ordem é SELADA (ver order_planning._plan_at e
os atalhos de um clique: wave, hino). A janela fecha e o combate começa — o
decision_seconds vira um TETO, não uma duração fixa.

A distinção que faz isso conviver com "poder mudar de ideia": escolher a
AÇÃO no dock não sela nada (dá pra trocar à vontade com o tempo parado); o
que sela é apontar o ALVO. Selou, foi.

Ignora o piso de leitura (early_end_min_seconds) de propósito: aquele piso
existe pra que um ESPAÇO reflexivo não apague a revelação antes de ela
aparecer. Aqui não houve reflexo nenhum — o jogador escolheu uma ação E
apontou um alvo. Se fez isso em meio segundo, é porque já sabia.

CLIENTE ONLINE não fecha nada: quem manda no relógio da janela é o host, e
fechar só a janela local trancaria o dock do cliente sem adiantar a partida
(o host nem fica sabendo — durante a pausa ele não recebe, ver
arcane_feint_match.begin_net_freeze_grace). Ele passa a esperar, que é o
comportamento certo — "fiz a minha ação, aguardo o oponente".
```

<a id="bloco-31"></a>
## `bloco-31`

```
CLIENTE ONLINE: ele não fecha a janela — ela é do host —, mas AVISA.
Antes daqui (2026-09-06, bug relatado no playtest: "o cliente aperta
ESPAÇO e não passa de turno") o aviso não existia: o lado dele só
escrevia "aguardando o oponente" na tela e o host esperava o teto de
decision_seconds em TODA virada, mesmo com os dois já decididos. O
"PASSEI" vai pelo mesmo canal confiável das ordens (ver
NetMatch.client_send_pass -> _on_order_received -> peer_committed).
```

<a id="bloco-32"></a>
## `bloco-32`

```
HOST ONLINE espera o outro lado (2026-09-06, junto com os 20s de
decision_seconds). A janela é UMA só pros dois; fechá-la assim que o
host sela a própria ordem tirava do cliente até vinte segundos de
decisão por virada. Ver NetMatch.client_committed_this_beat pro caso
inteiro. Ninguém trava esperando: decision_seconds continua sendo o
teto e fecha a janela sozinho.
```

<a id="peer-committed"></a>
## `peer_committed`

```
HOST: o outro lado acabou de entregar a jogada (ordem ou "PASSEI" — ver
NetMatch._on_order_received). Se este lado já tinha decidido e estava
esperando, a janela fecha AGORA.

É a metade que faltava da barreira "os dois decidiram -> passa": commit_now()
resolve o caso "o cliente decidiu primeiro", e esta função o caso oposto. Sem
ela, quem decidisse primeiro condenava os dois ao teto de decision_seconds.
```

<a id="end-window-now"></a>
## `end_window_now`

```
ESPAÇO/ENTER (ver reveal_phase._end_reveal_early). Mesma porta do
commit_now — o "decidi, passa" do teclado e o "selei a ordem" são o mesmo
pedido, e no online precisam se comportar igual. Com o sistema DESLIGADO a
janela é só demonstrativa e fecha direto, como antes de 2026-09-06.
```

<a id="bloco-35"></a>
## `bloco-35`

```
─────────── O TEXTO DA FASE MORREU AQUI (2026-09-06, 2ª passada) ───────────
`phase_title()` e `phase_hint()` viviam neste ponto e alimentavam a placa
TurnPhaseBanner, no meio do topo do tabuleiro. A placa foi removida: ela
dividia aquela faixa com as placas de revelação e o playtest mostrou as duas
desenhadas uma por cima da outra. Quem conta a fase agora é o próprio dock —
botão apagado no combate, moldura esvaziando na decisão (ver
scripts/ui/turn_phase_dock.gd). Nenhum texto substituiu os dois: a fase
deixou de ser legenda e virou estado do que o jogador toca.
```

## janela-sem-pausa
2026-09-17, pedido do usuário: a janela de decisão NÃO zera mais o
`Engine.time_scale`. A pausa existia porque o spawn era por tempo; hoje a leva
nasce no `commit_orders` e o combate só fecha quando a última tropa cai.
O congelamento `"reveal"` continua existindo, mas só como PRAZO da janela
(tudo que checa `freeze_until_ms` segue valendo). Durante a janela o
`MatchLoop` roda normal, só que: `beat_left` não desconta, a fila de spawn não
anda, e as deixas de som da revelação tocam no ramo vivo. O recuo do herói
(`HeroHomecoming`) só manda o caminho — o passo é do `move_heroes`.
Cliente online: `_client_world_frozen` devolve false pra `"reveal"`. O pulso
de rede (`NetFreezePulse`) deixou de ser usado na janela.


## removido-2026-09-22

O **botão 1x/3x** (`MatchHUD.tscn#SpeedToggle`, o atalho de gamedev no rodapé) e
a **barra de tempo da virada** (`TurnBarBg`/`TurnBarFill`, os 720px no rodapé)
foram REMOVIDOS a pedido do usuário ("não usamos mais isso"). Saiu junto tudo
que só existia por causa deles:

- `game.GAME_SPEED_FAST`, `game.REVEAL_FAST_SCALE`, `game.TURN_BAR_WIDTH`
- `MatchUI._toggle_debug_speed()` e o fio do botão em `_make_ui`
- `CombatPhase.turn_bar_fraction()` (`beat_progress()` FICOU — é a barra de
  cast do ritual, ver RitualLabels._project_progress_ratio)
- `TurnPhase.window_scale()` e `TurnPhaseTuning.fast_scale`
- `DecisionBank._scale` e a chave de rede `db_sc`; `on_window_opened()` não
  recebe mais escala. O banco já contava em segundos de 1x, e a janela nunca
  acelerou — o SPEED2X só vale dentro do combate.

O que FICOU: o botão **SPEED2X** (`MatchHUD.tscn#Speed2x`, ao lado da
RightDock), `game.speed_multiplier`, `GAME_SPEED_2X` e `Speed2xVote`. E
`beat_left`/`BEAT_LENGTH`, que continuam sendo regra (combate, guarda do
INTERROMPER, Turno Zero) — só o desenho da barra saiu.

<a id="reta-final"></a>
## `can_interrupt` — RETA FINAL (2026-09-23)

```
Mais uma trava no can_interrupt: InterruptFinalStretch.closed(). Quando todas
as tropas que seguram a virada ficam a até 2 grids da chegada, o INTERROMPER
fecha pros dois até a virada seguinte (docs/notas/match__interrupt_final_stretch.md).

Fica ANTES do `lock_actions_in_combat` e do atalho do ULTIMATE de propósito:
nem o modo antigo sem trava de fase, nem a fila de interromper durante o
golpe, podem abrir uma brecha pro clique de último instante.

Por estar aqui, tudo que já perguntava pro can_interrupt concorda sozinho:
botão do dock (entra na dock_key via can_interrupt_key), clique, pulso do
botão, aviso do blefe e a aula da 1ª partida. O can_interrupt é do jogador
DESTA máquina; o host validando o cliente e a IA perguntam direto pro
closed() (é regra dos dois times, não do time local).
```
