# Notas de `scripts/events/event_grab.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
event_grab.gd — A COMEMORAÇÃO DE CONQUISTA DE EVENTO (2026-09-05).

─────────────────────────── O PEDIDO ───────────────────────────
"Do jeito que está agora o player passa no evento, pega e imediatamente já
volta pra base. Quando o player conseguir pegar o evento (relíquia, blackout,
células) ele vai PARAR ali no meio onde o evento fica, o ícone do tile no
mapa vai sumir em alpha, e o herói vai fazer a animação de vitória. Pode usar
o nosso efeito de time stop pra parar o jogo. Isso pode durar 2 segundos."

──────────── 2ª PASSADA (2026-09-07): DANÇA ATÉ O FIM DO TURNO ────────────
"Ao pegar o EVENTO, faça com que o herói fique ali parado com o evento na
cabeça com animação de dança. Ele só volta pra base no fim do turno,
comportamento igual de construir ou upgrade de torre."

Ou seja: a comemoração deixou de ser uma CENA de 2 segundos com time stop e
virou um ESTADO do herói, que dura o resto da virada — exatamente como o
herói que acabou de construir fica plantado na torre dele. Três consequências
no código, todas aqui e nos dois pontos que este arquivo já tocava:
  * não abre mais congelamento nenhum (o zoom sumiu junto — ver
    EventStage: zoom só pro INTERROMPER/feint e torre neutra);
  * o prêmio é entregue NA HORA (`_grant_apply` direto no begin) em vez de
    esperar o fim de um congelamento que não existe mais;
  * o fim da festa é a VIRADA (`grab["beat"]`), não um cronômetro — mesma
    regra da comemoração do blefe (ver HeroStun.celebrating), e é ela que
    segura o herói fora da volta pra base (HeroHomecoming.tick).

─────────────────────── COMO ISSO SE ENCAIXA ───────────────────────
A recompensa continua sendo RESOLVIDA POR INTENÇÃO no início da virada (ver
map_event_system.gd, decisão 2: "não quero esse turno adicional do herói
parado ali"). O que muda é só o DESENHO: map_event_system._grant() não
entrega mais o prêmio na hora — ele marca `game.map_event["won_by"]` e
espera. Quando o herói vencedor CHEGA na célula (map_event_system.tick),
isto aqui dispara:

  herói chega  ──▶  freeze "event_grab" (time stop, ~2s)  ──▶  _grant_apply
                    marcador some em alfa                       (o prêmio de
                    arte sobe na cabeça (EventGrabCelebration)   verdade sai
                    herói: pose de vitória + pulinho             agora)

Reusa o congelamento dramático (ritual_system._begin_dramatic_freeze,
kind "event_grab") — mesmo Engine.time_scale = 0 do INTERROMPER, sem custar
turno nenhum (é relógio de parede). Quando ele vence, ritual_system.
_update_freeze chama finish() aqui, que entrega o prêmio pelo caminho normal.

POR QUE NÃO TEM RELÓGIO PRÓPRIO: o mundo está parado, então o progresso 0→1
sai da própria janela de congelamento (game.freeze_started_ms/freeze_until_ms).
NetMatch._apply_freeze_window já ancora essa janela no relógio local do
cliente com a MESMA duração do host, então o cliente desenha a mesma
comemoração sem campo de tempo novo no protocolo — só `game.event_grab`
(team/cell/prize_key) viaja no retrato.

O ESTADO VIVO mora em game.event_grab (vazio = ninguém comemorando) porque
ele é lido pelo desenho (match_renderer, HeroMotion) e pelo retrato de rede,
não só por aqui. Números todos em res://tuning/event_grab_tuning.tres.
```

<a id="bloco-2"></a>
## `bloco-2`

```
O PRÊMIO SAI PRIMEIRO, e a ordem importa: _grant_apply zera
game.event_grab (ele era chamado no FIM da comemoração antiga, quando esse
estado já não valia mais). Escrever o estado depois é o que faz a festa
sobreviver — na 1ª versão desta passada ela nascia e morria no mesmo
frame, e a bancada (tools/EventShot.gd) mostrou `grab={}` em todas as
fotos.
```

<a id="bloco-3"></a>
## `bloco-3`

```
A VIRADA em que a festa começou. É o único relógio dela: acaba quando
game.beat mudar (ver is_celebrating) — nada de cronômetro, nada de
congelamento. Viaja no retrato junto com o resto do dicionário, e é um
número de JOGO (não de parede), então vale igual nas duas máquinas.
```

<a id="step-out-of-the-lane"></a>
## `_step_out_of_the_lane`

```
O P2 DESCE PRA COMEMORAR (2026-09-08, pedido do usuário: "quando o P2 ganhar
o evento, ele desce 2 grids para comemorar, no lugar do P1 — pois o P1 já foi
pra base — assim ele não ocupa espaço na lane de combate").

A célula do evento fica na zona de construção sul (event_cell = fileira
tower_rows[2]); os dois heróis param em faces OPOSTAS dela (ver
MapEventSystem.stand_cell): o azul embaixo (y+1, fileira decorativa) e o
VERMELHO em cima (y-1) — que é fileira de LANE. Dançar a virada inteira ali
é um corpo plantado no meio do campo de batalha. Descer duas fileiras o
coloca exatamente na face do azul, que a esta altura já voltou pra base.

É uma CAMINHADA, não um teleporte: só enfileira o caminho em game.red_path,
e _advance_hero cuida dos dois passos no ritmo normal (ele já dança enquanto
anda — a pose de vitória tem prioridade no desenho, ver match_renderer).
Sem ordem ativa nenhuma envolvida, então _finish_order sai na primeira linha
e nada é "concluído" por engano. No online nada de campo novo: red_cell e
red_path já viajam no retrato.
```

<a id="is-celebrating"></a>
## `is_celebrating`

```
─────────────────────────── DESENHO / VISUAL ───────────────────────────
Estático de propósito: match_renderer e HeroMotion leem game.event_grab
direto. Tudo aqui conta a janela de congelamento (relógio de parede) — o do
jogo está parado.
```

<a id="is-claiming"></a>
## `is_claiming`

```
O herói deste time está A CAMINHO de um evento que ele JÁ VENCEU (a decisão
sai por intenção, no começo da virada — ver MapEventSystem._grant). Enquanto
isso for verdade ele não pode ser recolhido pra base: era assim que ele
"voltava pra base" em vez de ficar dançando na célula (queixa do usuário
2026-09-07) — a volta pra casa da janela de decisão o puxava de lá antes de
ele chegar, e a festa nunca começava.
```

<a id="victory-animation"></a>
## `victory_animation`

```
A animação da dança: o sheet de VITÓRIA do herói quando ele tem um (é a
mesma escolha da comemoração do blefe, ver HeroStun.victory_pose), com
"attack" de tapa-buraco pra quem ainda não tem — um herói repetindo o golpe
em cima do prêmio ainda lê como festa.
```

<a id="sync-visuals"></a>
## `sync_visuals`

```
A ARTE DO PRÊMIO ACIMA DA CABEÇA SAIU (2026-09-07, 3ª passada): "abandona a
ideia de fazer a relíquia ir pra cabeça dele, pode remover isso — vamos só
fazer ele dançando". O que sobrou desta função é o RELÓGIO da festa: ela
expira o estado quando a virada passa, nos dois lados. A cena
scenes/events/EventGrabCelebration.tscn fica no projeto, sem uso, pro caso de
a arte voltar um dia.

Continua sendo chamada TODO frame nos dois lados: host em
arcane_feint_match._process (via map_event_system.tick), cliente em
net_match.client_process.
```

<a id="bloco-9"></a>
## `bloco-9`

```
O ANEL DE CHOQUE saiu em 2026-09-07 junto com o resto dos círculos do
tabuleiro (o do apagão foi na mesma passada): "poluição visual, colorect
circular remove". Ele também dependia da janela de congelamento, que a
comemoração não abre mais.
```
