# Notas de `scripts/ui/first_match/opponent_coach.gd` e companhia

Comentario longo que nao cabe no `.gd` (2026-09-09). No codigo ficou o resumo
e um ponteiro `## ver ...#ancora`; aqui esta o texto completo.

Cobre os quatro arquivos do LADO DO OPONENTE:
`opponent_coach.gd`, `opponent_call_plaque.gd`, `opponent_coach_tuning.gd`
(+ `res://tuning/opponent_coach_tuning.tres`), `teaching_puppet.gd` e
`scripts/ui/lobby/teaching_room.gd`.

<a id="cabecalho"></a>
## `cabecalho`

```
─── O BURACO ───
A guia da primeira partida (first_match_coach.gd) nasceu SOLO: o botao
PRIMEIRA VEZ ligava first_match_coached e caia no MatchConfig.mode do menu,
que do menu e Mode.AI. Levando ela pro online, o outro lado da mesa e uma
pessoa — e essa pessoa ficava olhando pro teto: nao sabia que estava numa
aula, nao sabia por que o mundo congelava, e nao sabia por que ela "resolveu"
cancelar o ritual do novato (a mordida forcada do blefe).

Pedido do usuario 2026-09-09: desenhar a experiencia DELE.

─── AS TRES DECISOES QUE FIZERAM O RESTO SER FACIL ───

1. A AULA CONGELADA E DE QUEM SIMULA, E QUEM SIMULA E O NOVATO.
   O congelamento das licoes roda no match_loop de quem simula
   (FirstMatchCoach.holding_time); o outro lado e thin-client e nao consegue
   congelar a simulacao de ninguem.

   ATE 2026-09-12 isso era de graca porque o novato ABRIA a sala. Com a sala
   nova o VETERANO e quem abre e espera o novato entrar — e ai a aula quebrava
   de duas maneiras ao mesmo tempo: o veterano nao via placa nenhuma (a
   OpponentCoach so e alimentada pelo retrato que CHEGA, e ele nao recebia
   retrato) e as ordens do novato eram descartadas pelo TeachingPuppet, que
   substitui a ordem do cliente pela IA.

   A SAIDA FOI SEPARAR OS DOIS PAPEIS (NetManager):
     • `is_host`       = dono da sala no Photon (lobby, senha, lista, payload);
     • `sim_is_host()` = quem manda na PARTIDA (ordens, retratos, musica).
   Na sala de aula eles sao pessoas diferentes: o veterano abre a sala, o
   novato simula. A troca e decidida no COMECAR (TeachingRoom.apply_sim_swap),
   viaja no payload na chave "swap", e leva junto o HEROI: `player_hero` e o
   heroi do AZUL nos dois aparelhos, e o azul e sempre o novato.

   As mensagens de partida (ordem e ack) deixaram de usar `send_to_master` e
   passaram a usar `send_rpc`, justamente porque quem simula pode nao ser o
   dono da sala.

2. O BONECO DO VETERANO JOGA SOZINHO (anti-troll).
   Decisao do usuario: "dock trancado, boneco 100% automatico" — nao quer
   gente zoando novato. O host ja sabe jogar de vermelho (e o modo AI
   inteiro), entao durante a aula ele simplesmente NAO LE a ordem que veio do
   cliente e roda a ai_brain no lugar (beat_cycle, ramo TeachingPuppet).
   De graca: force_ai_interrupt continua fechando a licao do blefe, porque a
   mordida mora na ai_brain e nao neste arquivo.
   Do lado do cliente o dock fica apagado pela MESMA CoachGate do novato, com
   a lista de liberados vazia (OpponentCoach.allowed_*).

3. A CAMADA E COSMETICA, igual a do novato.
   A unica coisa que atravessa a rede e uma STRING por retrato: a etapa crua
   da aula ("spawn", "wait_bite", "finale"...), em snap["coach_stage"].
   Nenhuma regra viaja. Se o pacote se perder, a placa do veterano atrasa um
   quadro e mais nada.
```

<a id="boneco"></a>
## `boneco`

```
teaching_puppet.gd — tres perguntas estaticas, sem estado nenhum:

  active(game)              — o boneco esta no comando agora? (host + partida
                              de ensino + a aula ainda nao acabou)
  enemy_order(game)         — a ordem do vermelho: a MESMA cadeia da IA
  host_may_close_alone(game)— o host pode fechar a janela sozinho?

A terceira existe por um bug que so aparece jogando: turn_phase.commit_now()
faz o HOST ONLINE esperar o outro celular entregar a jogada antes de fechar a
janela de decisao. Com o dock do veterano trancado ele NUNCA entrega — e o
novato ficaria olhando "DECIDIDO — aguardando o oponente" ate o prazo estourar,
TODA virada, no meio de um tutorial. O boneco nao tem o que esperar.

DIFICULDADE: MatchConfig.ai_is_hard() passou a devolver true em partida de
ensino. A cadeia FACIL nunca teve INTERROMPER (ver ritual_ai.choose_enemy_order),
e sem cerebro o force_ai_interrupt nao teria em quem mandar — a licao do blefe
ficaria sem desfecho. Os outros leitores de ai_is_hard() ou saem fora no online
(ai_interrupt_watch) ou nao existem na aula (evento de mapa e leilao, ver
MatchConfig.simplified_run, que tambem passou a cobrir teaching_match).
```

<a id="tuning"></a>
## `tuning`

```
opponent_coach_tuning.gd / res://tuning/opponent_coach_tuning.tres —
so os TEXTOS que o veterano le, editaveis no Inspector.

O LAYOUT (tamanhos de fonte, folgas, moldura, cronometro) NAO mora la: a placa
dele herda CombatCallPlaque e continua lendo first_match_coach_tuning. Era o
pedido — "placas no MESMO estilo das do novato". Um Resource so pro layout
garante que as duas telas leiam igual mesmo quando alguem mexer no tamanho.

REGRA DE OURO do projeto: o minimo de texto possivel. Cada linha ali tem tres
palavras.
```

<a id="placa"></a>
## `placa`

```
O VOCABULARIO E OUTRO. O novato tem etapas de ACAO ("erga", "evolua",
"cancele"); o veterano tem etapas de NARRACAO ("ele esta aprendendo", "deixa
acontecer"). Por isso a etapa crua do host vira uma etapa propria em
OpponentCoach._translate, e os `wait_*` — que do lado do novato nao desenham
nada — viram placa aqui:

  spawn                 -> learning   NOVATO NA MESA / ele esta aprendendo
  wait_build            -> build      A 1a TORRE DELE / deixa ele erguer
  watch, wait_gold      -> watch      ELE TE OBSERVA / seu boneco lanca
  gold                  -> gold       AULA: RENDA
  wait_evolve, evolve   -> evolve     AULA: EVOLUIR
  wait_scheduled, ...   -> scheduled  AULA: AGENDAR
  wait_interrupt, ...   -> interrupt  ELE VAI CANCELAR / deixa acontecer
  wait_feint, feint     -> feint      ELE VAI MENTIR / o ritual e falso
  wait_bite             -> bite       VOCE VAI MORDER / e a licao dele
  feint_bitten          -> bitten     MORDEU O BLEFE / foi de proposito
  finale                -> finale     ACABOU A AULA
  done                  -> over       AGORA VALE / o dock e seu

"wait_bite" e a resposta a pergunta do usuario ("quando eu FORCO o oponente a
interromper, o que a gente fala pra ele?"). E o unico momento em que o jogo
faz uma jogada NO NOME dele, e mentir sobre isso seria pior que o silencio de
hoje: a placa diz que o ritual e falso e que morder E a licao. Por isso a
etapa CRUA viaja na rede, e nao a filtrada de combat_stage().

CORES: a mesma regra do lado do novato — azul/vermelho de quem a placa esta
falando. Quase toda etapa aqui fala DO NOVATO, entao sai na cor dele; as duas
que falam do proprio veterano (bite/bitten) e o sinal verde saem na cor dele.

CRONOMETRO: desligado. O relogio e do novato, que e quem tem que agir; do lado
de ca viraria pressao a toa.
```

<a id="fim"></a>
## `fim`

```
O "ACABOU O TUTORIAL" SIMULTANEO.

Um sinal so, o mesmo pros dois: FirstMatchCoach._combat_stage vira "done"
depois do cartao ESSE E O TOWER FEINT.

  • no host (novato): coach_finished() passa a devolver true, e o
    TeachingPuppet desliga no mesmo quadro — a ordem do cliente volta a
    valer;
  • no cliente (veterano): a etapa "done" chega no retrato seguinte,
    OpponentCoach abre o cartao "AGORA VALE / o dock e seu" por
    over_seconds, e quando ele apaga gate_active() cai e o dock acende.

O cartao existe justamente pra a trava nao cair em silencio: o veterano passou
a aula inteira com os botoes apagados e precisa ver o momento em que eles
voltam.
```

<a id="sala"></a>
## `sala`

```
scripts/ui/lobby/teaching_room.gd — a regra da sala, so o lobby usa.

  • quem apertou PRIMEIRA VEZ pode ABRIR OU ENTRAR numa sala: entrando, ele
    continua sendo quem simula a partida (ver o item 1 do cabecalho);
  • `peer_is_learner` (lobby_screen) tambem chama de novato quem ainda esta com
    o progresso trancado, mesmo sem ter apertado PRIMEIRA VEZ — por isso
    match_bootstrap liga a guia no aparelho do aprendiz quando a partida ja
    veio carimbada como aula: sem ela nenhuma etapa viajaria e o dock do
    veterano ficaria trancado a partida inteira;
  • a linha de estado da sala do novato vira "AULA · o veterano joga no
    automatico", e e ela que o convidado le antes de aceitar;
  • o COMECAR carimba MatchConfig.teaching_match, que viaja no net_payload
    (chave "teach") e e a UNICA pista que o aparelho do veterano tem de que a
    partida e uma aula.

O HANDICAP DE OURO ja existia e continua valendo por cima disto: a sala mista
(um veterano + um novato) tira ProgressionTuning.veteran_gold_handicap do
veterano, e o aviso NOVO JOGADOR continua pedindo o "de acordo" dele antes de
o COMECAR acender.

A RECOMPENSA de quem ensinou e outra coisa, e mora em
scripts/progression/hero_unlocks.gd — ver docs/notas/progression__hero_unlocks.md.
```
