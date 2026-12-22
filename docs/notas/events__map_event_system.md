# Notas de `scripts/events/map_event_system.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
map_event_system.gd — RELÍQUIA (evento aleatório de mapa), 2026-08-26.
Ver GAME_DESIGN.md seção 9.1.

O que é: uma célula fixa no centro-SUL do mapa — espelho exato da torre
neutra, que fica no centro-NORTE. De tempos em tempos brota ali um prêmio.
Quem estiver com o herói ao lado quando a contagem zerar leva. Se os DOIS
estiverem, abre o leilão secreto (o mesmo da torre neutra).

Três decisões de design que explicam quase todo o código deste arquivo:

1. NÃO TEM AÇÃO NENHUMA. Sem cast, sem Feint, sem Interromper. Feint só
   existe pra imitar uma ação real; Interromper só existe pra empurrar uma
   barra de ritual pra trás. A relíquia não tem nem uma coisa nem outra —
   ela não abre menu de contexto, não entra em game.towers e não vira
   projeto. O jogador só ANDA até lá (ordem de movimento normal) e, se
   houver disputa, ESCOLHE UM NÚMERO. Por isso este sistema não toca em
   ritual_system._begin_order nem em tower_system._open_tower_menu.

2. SEM CONTADOR PRA ADIVINHAR, e SEM VIRADA DE CAMINHADA (reescrito
   2026-09-05, pedido do usuário: "eu não quero esse turno adicional do
   herói parado ali" — a versão anterior esperava o herói CHEGAR de fato
   na célula pra decidir, e isso empilhava uma virada inteira de "andando/
   castando" por cima da virada em que a ordem já tinha sido dada; a
   decisão de quem foi já estava tomada no CLIQUE, então esperar o desenho
   da caminhada terminar só adiava um resultado que já era certo). A regra
   agora é binária, por virada, mas resolve pela INTENÇÃO, não pela
   chegada:
   - Na virada em que ela NASCE, é só o aviso — ninguém deu ordem NENHUMA
     pra cá ainda (toda ordem do jogo leva 1 virada pra sair da fila e
     virar ordem ativa), então nada resolve aqui.
   - Na virada SEGUINTE, assim que as ordens dos dois lados desta virada
     ficam prontas (ver on_orders_committed, chamado em game._start_beat
     LOGO depois de blue_active/red_active serem decididos — ANTES de o
     herói dar o primeiro passo visual): quem mandou o herói pra lá (ordem
     "move" mirando a célula) já leva, mesmo que ele ainda esteja andando
     até lá na tela; se os dois mandaram, abre o leilão de sempre; se
     nenhum, perdida. Sem 3ª chance, sem virada extra de graça — o freio
     contra "ir lá é de graça" continua sendo o custo de oportunidade da
     ORDEM (não do tempo de tela): mandar o herói pra cá é não ter mandado
     ele empurrar o ritual do outro lado do mapa nesta mesma virada.

3. O PRÊMIO É ABERTO; O QUE ESCONDE É O *QUANDO*. O leilão já tem uma
   camada secreta (o lance do rival), e essa é a boa — é sobre o
   adversário. Esconder também o valor do prêmio empilharia uma segunda
   incógnita e mataria a leitura: com o prêmio aberto dá pra pensar "vale
   40, ele vem com tudo"; escondido só dá pra chutar. Então o sorteio de
   QUAL prêmio saiu e de EM QUE BATIDA ele aparece é secreto, mas assim
   que o marcador acende o nome do prêmio é dito uma vez — no aviso
   flutuante "RELÍQUIA!" e na linha de status (ver _announce_prize).
   (2026-09-03, "polimento": a CAIXA de texto fixa que ficava pendurada
   acima da célula a partida inteira saiu — poluição visual. O ícone
   pulsa/pisca pra dizer "dá pra pegar"; o nome fica no aviso + status.)
   (O 50/50 escondido "bom ou ruim" do doc é das 4 células marcadas, que
   não têm leilão nenhum — regra geral: tem lance, informação aberta.)
```

<a id="prizes"></a>
## `PRIZES`

```
Todo prêmio é DE GRAÇA (price = 0 pra todo mundo, decisão 2026-08-26).
Antes cada prêmio tinha um preço-desconto (piso do leilão = price, e quem
pegava sozinho pagava price). O usuário notou que isso encolhia o leilão
demais: com a Torre Nível 1 saindo por 15, ninguém sentia sentido em
apostar 40 quando por 30 (TOWER_COST) já dava pra comprar uma pronta na
loja normal — o preço da relíquia virava teto psicológico do lance.
Zerando o custo, o piso do leilão cai pra 0 (igual ao da torre neutra) e o
lance vira livre pra subir sem parecer desperdício. O freio contra "ir lá
sempre é lucro puro" continua existindo — é o custo de oportunidade das
batidas de herói gastas andando até a relíquia em vez de tocando o ritual
do outro lado do mapa (ver decisão 2 no topo do arquivo), só que agora é o
ÚNICO freio, não dois freios empilhados.
O valor do prêmio não aparece mais no tabuleiro (2026-09-03, "polimento":
a caixa de rótulo que mostrava nome + moeda + "+30" saiu inteira — ver
draw_marker). O que o jogador ganha fica só na linha de status ao acender
o evento (ver _announce_prize) e no aviso flutuante "RELÍQUIA!".
```

<a id="bloco-3"></a>
## `bloco-3`

```
2026-08-30 (pedido do usuário): as DUAS torres saíram e a WAVE DUPLA
voltou. Motivo — a torre do prêmio nascia NA PRÓPRIA CÉLULA DA RELÍQUIA
(ver _grant_tower), que é a única célula de evento do mapa; a partir do
primeiro prêmio de torre a célula ficava ocupada PRA SEMPRE e todo evento
seguinte (relíquia E célula de atributo) morria no guard "sem espaço" de
_spawn_event/_spawn_attribute_event, adiando +1 virada pro resto da
partida. Era isso o "os eventos param de acontecer".
_grant_tower e o ramo "tower_level" de _grant ficam no arquivo, prontos
pra voltar — mas só depois de a torre passar a nascer FORA da célula do
evento, senão o mesmo travamento volta junto.
{"id": "tower_1", "label": "TORRE NÍVEL 1", "price": 0, "tower_level": 1},
{"id": "tower_2", "label": "TORRE NÍVEL 2", "price": 0, "tower_level": 2},
WAVE GRÁTIS: duas levas de 3 tropas, uma de cada arquétipo do herói,
separadas por WAVE_STAGGER_DELAY. Nunca esteve quebrada — ficou desligada
aqui desde 2026-08-29 (era o "sem funcionar"); toda a entrega já existia
em _grant e o ícone dela já está montado em EventMarker.tscn (IconWave).
Nome trocado de "WAVE DUPLA" pra "WAVE GRÁTIS" em 2026-08-30 (pedido do
usuário) — lê melhor contra o ENVIAR WAVE de 50 de ouro.
```

<a id="attribute-prizes"></a>
## `ATTRIBUTE_PRIZES`

```
Célula de atributo (GAME_DESIGN.md §9.2.1, implementada 2026-08-28,
redesenhada duas vezes no mesmo dia depois de testar jogando): buff que o
herói carrega pra própria zona — sem cast pra pegar (mesma regra "sem
ação nenhuma" das relíquias comuns), sem objeto plantado (o buff gruda
direto no herói, ver game.hero_buff e _grant_attribute_buff abaixo).

SEPARADA de PRIZES (2026-08-28): antes as 3 células dividiam a mesma
agenda de sorteio do ouro/torre/wave; agora têm agenda PRÓPRIA, em 3
janelas cada vez mais tarde (ver ATTRIBUTE_WINDOWS abaixo) — pedido do
usuário depois de ver que 3 tipos de célula na mesma agenda genérica
deixava fácil empilhar as 3 rápido demais.

Até 3 SIMULTÂNEAS (uma por atributo — decisão do usuário 2026-08-28):
pegar uma célula nova só ADICIONA à coleção; pegar de novo o MESMO
atributo apenas renova aquela entrada (não soma, não pode ter duas forças
ao mesmo tempo).

A célula é DEFINITIVA de quem chegar primeiro: o ROUBAR que existiu entre
2026-08-28 e 2026-08-30 foi removido (ver GAME_DESIGN.md §9.2.1) — a
disputa acontece na corrida até ela, e acaba ali.

"value" de força/defesa é bônus FIXO somado direto no ataque/redução de
dano de toda tropa do time (ver troop_combat._hero_buff_value). Subiu de
2/2 pra 6/4 em 2026-08-28 (pedido do usuário: "a célula é pra ser um game
changer, não pode ser mais fraca que uma torre simples do Orc") — o Orc
nível 3 (o teto de UMA torre, só pra quem tá perto dela) dá +4 dano/+2
defesa; a célula agora passa isso pro EXÉRCITO INTEIRO. "value" de
velocidade é o MULTIPLICADOR direto da marcha das tropas (ver
troop_combat._hero_velocity_scale/TROOP_SPEED) — 1.6 = tropas 60% mais
rápidas (subiu de 1.25 em 2026-08-28: sutil demais pra notar).
```

<a id="attribute-windows"></a>
## `ATTRIBUTE_WINDOWS`

```
As 3 janelas da agenda própria da célula (ver ATTRIBUTE_PRIZES acima) —
cada uma É uma faixa de batidas pra sortear DENTRO, não um turno fixo:
pedido do usuário 2026-08-28, "não usaria turno fixo, isso quebra o
princípio de que O QUE é secreto é o QUANDO" (§9.1, decisão 3) — turno
fixo faria os dois jogadores decorarem o calendário. As janelas ficam
cada vez mais tarde e mais largas — dá tempo de a economia/exército
engrenar antes de cada uma. Depois da 3ª, acabou: nenhuma célula nova
aparece pelo resto da partida (ver _schedule_next_attribute_window).
2026-09-07: as três janelas cabiam numa partida de 40+ viradas que não
existe — com ~15 viradas na prática, só a PRIMEIRA chegava a acontecer, e o
usuário pediu as três ("random, porém 1 early game, mid e outra late
game"). Agora elas cobrem começo, meio e fim de uma partida de verdade, e
continuam sendo FAIXAS pra sortear dentro (nunca turno fixo — ver o
parágrafo acima e §9.1, decisão 3: o que é segredo é o QUANDO).
```

<a id="late-game-stage"></a>
## `LATE_GAME_STAGE`

```
A 3ª janela (índice 2, "late game") NÃO usa mais ATTRIBUTE_WINDOWS[2]
(2026-09-08, pedido do usuário: "o terceiro evento tem que ocorrer durante
a fase da lane adicional, uns 3 turnos após ela aparecer — calcule isso").
O late game do jogo não é um número de virada fixo — é a FAIXA DE VIRADA
abrindo (ver ComebackLaneSystem, gatilho em ~240s de relógio de parede, que
sobe e desce com a partida em vez de ser sempre a mesma virada). A 3ª
célula ancora NELA: nasce open_beat + 2 a open_beat + 4 (a aleatoriedade
continua existindo, só que em cima de um relógio de verdade em vez de um
chute). Ver _schedule_late_game_cell.
```

<a id="attribute-cell-max-spawns"></a>
## `ATTRIBUTE_CELL_MAX_SPAWNS`

```
As células de atributo aparecem no máximo três vezes por partida: uma vez
para cada posição da ordem embaralhada força/defesa/velocidade. Depois da
terceira, a agenda termina e nenhuma célula nova é criada.
```

<a id="attribute-spawn-fx-scene"></a>
## `ATTRIBUTE_SPAWN_FX_SCENE`

```
Rajada de atenção tocada quando uma célula de atributo aparece (ver
_announce_prize) — pedido do usuário 2026-08-28: "faça o efeito do evento
pra chamar a atenção". Cor default (roxo neutro) já bate com o resto dos
eventos de mapa; ver attribute_cell_spawn_fx.gd.
```

<a id="first-beat-min"></a>
## `FIRST_BEAT_MIN`

```
Janela de sorteio da batida em que a relíquia aparece. A primeira aparição
agora só pode acontecer a partir da virada 6, para não atropelar a abertura
da partida.
As aparições seguintes seguem a agenda própria das células; a terceira fica
reservada para a fase da faixa de virada.
```

<a id="repeat-beat-min"></a>
## `REPEAT_BEAT_MIN`

```
Janela de reaparição depois da primeira relíquia (2026-08-26, pedido do
usuário: "tá muito devagar"). Antes disso NUNCA existia uma segunda
relíquia na mesma partida (_spawn_event zerava map_event_next_beat de vez);
agora toda vez que uma se resolve (alguém levou, ninguém foi, leilão deu
empate) a próxima já é sorteada, ver _schedule_next_relic. Janela mais
curta que a de abertura (5-12): a primeira dá tempo de a economia
engrenar antes do primeiro susto; as seguintes podem vir mais em cima uma
da outra porque os dois já têm ouro/torres o bastante pra reagir rápido.
```

<a id="event-freeze-seconds"></a>
## `EVENT_FREEZE_SECONDS`

```
Quanto tempo o mundo congela quando a relíquia acende (ver
_announce_prize). Ainda mais curto que o congelamento do INTERROMPER
(2.0s), mas cresceu de 1.1s pra 1.5s em 2026-08-26 (pedido do usuário) pra
caber as 3 fases do zoom+P&B em cima do marcador (ver
arcane_feint_match._update_event_dim_and_zoom): 0-0.5s zoom entrando,
0.5-1.0s câmera parada com a piscadinha, 1.0-1.5s zoom saindo. As frações
de fase lá são 1/3 cada — se este valor mudar de novo, os 0.5s viram outra
coisa, mas as 3 fases continuam do mesmo tamanho entre si.
```

<a id="wave-stagger-delay"></a>
## `WAVE_STAGGER_DELAY`

```
Espera entre a 1ª e a 2ª sub-wave da WAVE DUPLA (ver _grant). 1.6s é entre os
dois patamares de TOWER_REINFORCEMENT_LEVEL_DELAY (0.8/2.6, tower_system.gd)
— dá pra separar dois grupos de tipos diferentes sem o segundo demorar tanto
a sair que pareça uma wave normal seguida de outra por acaso.
```

<a id="result-alert-y-shift"></a>
## `RESULT_ALERT_Y_SHIFT`

```
Deslocamento em Y do aviso flutuante de RESULTADO do leilão de relíquia
(pedido do usuário 2026-09-05: "posicione a caixa acima do ícone de
relíquia"). Negativo = pra cima (ver _show_floating_alert / world_alert_
overlay._draw_alerts). O ícone do prêmio nasce centrado na célula; o aviso
já sai a -48 dali, este empurrão extra tira ele de cima da arte do ícone.
```

<a id="event-marker-scene"></a>
## `EVENT_MARKER_SCENE`

```
Cena do marcador dos prêmios comuns (2026-08-26, pedido do usuário: antes
era um quadrado amarelo desenhado na mão, draw_rect, ver histórico deste
arquivo). Tem 4 Sprite2D filhos, um por prêmio (ver EVENT_ICON_NODE
abaixo), todos vazios — arraste o tile certo em cada um no editor;
_show_marker liga só o nó do prêmio sorteado e deixa os outros escondidos
(2026-08-28, pedido do usuário: "quero poder alterar o tile pra cada tipo
de evento" — antes os 4 prêmios dividiam o mesmo ícone "Icon" único). O
pulso (ver draw_marker) continua existindo, anima escala/opacidade do nó
inteiro, não muda com a separação.
```

<a id="attribute-cell-scene"></a>
## `ATTRIBUTE_CELL_SCENE`

```
Cena da célula de atributo (GAME_DESIGN.md §9.2.1, 2026-08-28) — pedido do
usuário: diferenciar visualmente do marcador genérico da relíquia. Tem 3
Sprite2D filhos, um por atributo ("IconDefesa"/"IconForca"/
"IconVelocidade" — ver ATTRIBUTE_ICON_NODE abaixo), todos vazios (arraste
o tile certo em cada um no editor). _show_marker liga só o nó do atributo
sorteado e deixa os outros dois escondidos.
```

<a id="marker-node"></a>
## `marker_node`

```
Nó vivo do marcador enquanto uma relíquia está no mapa; null quando não há
nenhuma. Nasce em _show_marker (chamado por _spawn_event) e morre em
_hide_marker (chamado em todo caminho que zera game.map_event). Pode ser
uma instância de EVENT_MARKER_SCENE (prêmio comum) ou de
ATTRIBUTE_CELL_SCENE (célula de atributo) — a escolha é feita em
_show_marker, olhando o prêmio já sorteado (game.map_event.prize).
```

<a id="cell-ring-should-show"></a>
## `_cell_ring_should_show`

```
Círculo dourado (mesma cena do ritual de torre, ver game.CAST_RING_SCENE e
game.event_cell_ring_node) marcando ONDE é a célula do evento vivo.
Instanciado/posicionado/liberado por _sync_cell_ring, chamado no topo de
draw_marker todo frame (host + cliente, estado já viaja no retrato via
game.map_event/event_stage/beat — zero campo novo de rede).
```

<a id="bloco-18"></a>
## `bloco-18`

```
add_child PRIMEIRO: set_particles_active só acha o @onready
_particles depois que _ready() já rodou (roda no add_child). Chamar
antes é chamar num nó ainda sem _particles resolvido — silenciosamente
não fazia nada, e o _ready() (que desliga por padrão) rodava DEPOIS e
apagava a intenção.
```

<a id="grant-flash-team"></a>
## `_grant_flash_team`

```
ESTOURO DE VITÓRIA (2026-09-05, pedido do usuário: "não quero texto quero
algo visual" — sem isto o marcador só sumia (_hide_marker) no instante
exato do grant, e o jogador só via o herói chegar, pegar e voltar pra base
sem nenhum sinal concreto de QUEM levou. Mesma ideia da bandeirinha de
captura (ver match_renderer._draw_relic_banner/game.capture_flag_flashes,
que já substituiu um "TORRE CAPTURADA!" por exatamente este tipo de
estouro sem palavra nenhuma): o ícone do prêmio CRESCE e tinge da cor de
quem ganhou, encolhendo/clareando de volta ao normal — só o movimento e a
cor dizem quem levou. Guardado À PARTE de game.map_event (que _grant já
zerou a esta altura) pra sobreviver ao clear; _hide_marker de verdade só
roda quando o estouro termina (ver _start_grant_flash/draw_marker).
```

<a id="conexao-evento-scene"></a>
## `CONEXAO_EVENTO_SCENE`

```
Arco elétrico marcador<->herói enquanto um herói está parado ao lado do
evento (pedido do usuário 2026-08-30). team -> instância viva de
CONEXAO_EVENTO_SCENE. Mantido por _update_links (chamado todo frame por
draw_marker) e zerado em _clear_links / _hide_marker. Os DOIS podem
existir ao mesmo tempo — é o quadro do leilão, dois arcos puxando o mesmo
prêmio.
```

<a id="wave-spawn-count"></a>
## `_wave_spawn_count`

```
UPGRADE DA WAVE GRÁTIS (2026-09-08, pedido do usuário): conta quantas vezes
a WAVE já NASCEU nesta partida (não quantas vezes foi ganha — o nível é
decidido na hora em que ela aparece no mapa, igual todo o resto deste
sistema resolve por INTENÇÃO/nascimento, nunca por resultado). 1ª = tropa
nível 1, 2ª = nível 2, 3ª em diante = nível 3 (teto — WAVE_LEVEL_MAX). Só
conta em HOST (_spawn_event só roda lá); o nível fica gravado dentro do
próprio prize (ver WAVE_LEVEL_MAX abaixo e _spawn_event), então o cliente
não precisa saber deste contador — só do resultado, que já viaja no
retrato dentro de game.map_event.prize.
```

<a id="event-grab"></a>
## `event_grab`

```
COMEMORAÇÃO DE CONQUISTA (2026-09-05, ver scripts/events/event_grab.gd): o
herói vencedor para em cima da célula, o marcador some em alfa, a arte da
conquista sobe na cabeça dele e ele faz a pose de vitória — com o mundo
congelado (time stop). A entrega do prêmio de verdade (_grant_apply) só sai
quando esse congelamento vence.
```

<a id="event-cell"></a>
## `event_cell`

```
A célula da relíquia: coluna do meio, fileira de cima da zona de
construção do SUL. Espelho exato da torre neutra (que nasce na fileira de
cima da zona NORTE, ver game._move_starting_towers_to_zone).

Lido de game.tower_rows, nunca escrito à mão: o mapa clássico usa
TOWER_ROWS [1,2,5,6] e o de lanes largas WIDE_TOWER_ROWS [0,1,6,7], então
um Vector2i fixo aqui cairia no lugar errado num dos dois. tower_rows[2] é
sempre a primeira fileira da zona de baixo, nos dois tabuleiros.

A coluna do meio (COLS/2 = 5) é terra de ninguém de verdade: o azul só
constrói até a coluna 4 (ver tower_system, `cell.x <= 4`), então nenhum
dos dois pode plantar torre ali por conta própria — e os dois heróis
nascem à mesma distância dela (blue_cell (0,4) e red_cell (10,4)).
```

<a id="stand-cell"></a>
## `stand_cell`

```
Onde cada herói PARA pra buscar a relíquia — um de cada lado da célula, pra
os dois nunca disputarem o MESMO quadrado (2026-08-29: no multiplayer P1 e
P2 clicavam a mesma célula do evento e os heróis se empilhavam / um levava
"sem espaço"). O azul mora no SUL do tabuleiro, então para na face sul da
relíquia (y+1); o vermelho mora no NORTE, para na face norte (y-1). Os dois
spots ficam a distância Manhattan 1 da relíquia, então _hero_adjacent
continua valendo pros dois e o leilão (_open_contest) ainda abre quando
ambos chegam. A coluna do meio (COLS/2) nunca é construível por nenhum lado,
então essas duas células estão sempre livres de torre — o fallback pra
própria célula da relíquia só existe como rede de segurança.
```

<a id="setup"></a>
## `setup`

```
Sorteia a batida da primeira relíquia (e da 1ª janela de célula, agenda
própria — ver ATTRIBUTE_WINDOWS). Chamado uma vez, no _ready.
UM EVENTO POR RUN (2026-09-03, pedido do usuário: "tem MUITA INFORMAÇÃO pra
um jogo de celular de até 10 minutos"). As duas agendas deste arquivo —
a RELÍQUIA (map_event_next_beat) e a CÉLULA DE ATRIBUTO
(attribute_cell_next_beat) — passaram a depender do que o caça-níquel do
turno zero sorteou (game.turn_zero_event_id, ver turn_zero_system.gd):

  "wave"    -> só a relíquia é agendada
  "celulas" -> só a célula de atributo é agendada
  "apagao"  -> nenhuma das duas (o apagão é o clima daquela run)
  "all"     -> as duas, como era antes do turno zero (tutorial / .tres off)

Desligar é zerar a agenda: on_beat_start só olha as duas quando o respectivo
`*_next_beat > 0`. Nenhuma outra linha deste arquivo mudou — o evento que
não foi sorteado simplesmente nunca é marcado pra nascer.
```

<a id="run-allows"></a>
## `_run_allows`

```
Este evento roda na run sorteada? "all" (modo legado — tutorial, turno zero
desligado) responde sim pra todos, que é como o jogo se comportava antes.

2026-09-07 isto tinha virado "toda run tem os 3" — LEITURA ERRADA de um
pedido que era só sobre a CÉLULA ("as 3 células precisam aparecer no
jogo... 1 early game, mid e outra late game" = os 3 ATRIBUTOS da célula,
dentro da run de célula — não as 3 FAMÍLIAS de evento juntas). Revertido em
2026-09-08 (usuário: "eu falei do evento de célula de energia... não falei
pra liberar todos os eventos"). Volta a ser UM evento por run, sorteado no
Turno Zero, como era desde 2026-09-03: "wave" só relíquia, "celulas" só
célula (e as 3 janelas dela — ATTRIBUTE_WINDOWS — continuam sendo dentro
DESSA run), "apagao" nenhuma das duas, "all"/NO_EVENT como sempre.
```

<a id="on-beat-start"></a>
## `on_beat_start`

```
Chamado no COMEÇO de game._start_beat, antes de qualquer ordem ser
revelada. A ordem aqui importa: o marcador tem que acender (e o mundo
congelar) antes de o jogador ver as ordens desta virada, senão a pausa
dramática cairia no meio de heróis já andando.

SÓ cuida de nascer a relíquia. A resolução mora em on_orders_committed
(ver mais abaixo) — bug visto 2026-08-27: se as duas acontecessem aqui, a
resolução rodava ANTES de a ordem desta virada (o clique do jogador
indo pegar a relíquia) sequer ter sido consumida (2026-09-05: hoje
on_orders_committed já roda LOGO depois dela ser consumida, não mais no
fim da virada — ver a decisão 2 no topo do arquivo). Na prática o jogador
tinha só UMA virada de verdade pra reagir, não as duas que o texto "em 2
turnos" prometia: a
ordem dada na 2ª virada chegava tarde demais, o herói andava até uma
célula que já tinha se resolvido (sumido) sem ele.
Duas agendas competindo pelo MESMO slot (game.map_event/marcador) — a
comum (ouro/torre/wave) e a da célula, cada uma com seu próprio relógio
(map_event_next_beat / attribute_cell_next_beat, ver a var no match e
ATTRIBUTE_WINDOWS acima). A comum tem prioridade se as duas vencerem na
MESMA virada (raro); a da célula não perde a vez por isso — como seu
relógio só zera quando ela de fato nasce (ver _spawn_attribute_event),
ela tenta de novo na virada seguinte.
```

<a id="bloco-28"></a>
## `bloco-28`

```
A 3ª célula está esperando a FAIXA DE VIRADA abrir (ver
_schedule_late_game_cell) — testa TODA virada, independente de haver
outro evento no palco agora: isto só decide QUANDO ela vai nascer, não a
faz nascer nesta linha.
```

<a id="bloco-29"></a>
## `bloco-29`

```
PALCO OCUPADO (2026-08-30, pedido do usuário: "esses eventos não podem
coincidir no mesmo turno de evolução automática da torre neutra"): a Forja
subindo de nível e o APAGÃO TOTAL rodam ANTES desta função (ver
game._start_beat -> TowerSystem._tick_arcane_events) e marcam a virada em
game.event_stage_beat. Empurra as duas agendas uma virada pra frente.

Por que aqui e não só no sorteio: _shift_clear_of_reserved já afasta o
SORTEIO dos turnos da Forja, mas a batida podia escorregar depois dele
(relíquia anterior ainda acesa no turno marcado, célula ocupada adiando
+1, Forja esperando o palco). Este guard é o que fecha todos esses
caminhos de uma vez, porque olha a virada REAL do nascimento.

CÉLULA OCUPADA PELO APAGÃO (2026-08-30, 2ª passada): o marcador do apagão
mora na MESMA célula da relíquia (game.blackout_cell == event_cell()), e a
foto do usuário mostrava "APAGÃO" e "WAVE DUPLA" na tela juntos — o guard
de event_stage_beat só cobria a virada em que o apagão FALA, não as
viradas mudas da contagem em que ele já está desenhado no tabuleiro.
Enquanto ele estiver lá (janela de aviso ou apagão em vigor), nenhuma
relíquia nasce.
```

<a id="on-orders-committed"></a>
## `on_orders_committed`

```
Chamado em game._start_beat LOGO depois de blue_active/red_active ficarem
prontos pra esta virada (ordem selada consumida + IA/host escolhida) — e
ANTES de o herói dar o primeiro passo visual (2026-09-05, ver decisão 2 no
topo do arquivo: resolver por INTENÇÃO, não por chegada, foi o que tirou a
virada extra de "herói parado castando").

Regra: quem mandou o herói pra cá (ordem "move" mirando a célula, ATIVA
nesta virada — não importa se ele ainda vai levar o resto da virada pra
chegar de fato) já leva; se os dois mandaram, abre o leilão de sempre; se
nenhum, perdida.

─── O GUARD DE born_beat FOI EMBORA (2026-09-06, bug relatado no playtest:
"eu pego o evento porém não ganho o bônus dele, e o P2/pc pega") ───
Ele existia com a justificativa de que, na virada em que a relíquia NASCE,
ninguém poderia ter mandado ninguém ainda — "toda ordem leva 1 virada pra
sair da fila". Essa frase era verdade na ESTEIRA e deixou de ser no mesmo
dia: com o compromisso movido pro fechamento da janela de decisão (ver
arcane_feint_match._commit_orders), a ordem do jogador é consumida na MESMA
virada em que ele a dá — e a relíquia nasce no topo dessa virada, a tempo de
ele ver o aviso e mandar o herói dentro da janela.

Com o guard de pé, o resultado era o pior possível: a intenção do jogador
(a única que existia na virada do nascimento) era jogada fora, e a decisão
caía na virada SEGUINTE — quando `blue_active` já tinha sido limpo na
chegada do herói (ver ritual_system._clear_active_order) e só a ordem nova
da IA contava. O jogador mandava buscar, o herói ia, ficava plantado lá, e o
prêmio saía pro outro lado.

O par desta correção está em AIBrain._add_event_options: ela também estava
proibida de mirar a relíquia na virada do nascimento, pela mesma justiça que
deixou de valer. Os dois lados decidem agora no mesmo instante.
```

<a id="bloco-31"></a>
## `bloco-31`

```
LEILÃO PENDENTE (ver _resolve): os dois já foram, os heróis estão andando
até as faces da célula. Sem este guard a virada SEGUINTE re-resolveria a
mesma relíquia — e como as ordens daquela virada já foram consumidas,
ninguém estaria "indo" e ela seria dada como perdida com os dois heróis
parados em cima dela.
```

<a id="tick"></a>
## `tick`

```
Chamada TODO frame no HOST (arcane_feint_match._process, logo depois de
_move_heroes) — detecta o herói vencedor chegando na célula e dispara a
comemoração com time stop (ver scripts/events/event_grab.gd). Também sincroniza
o nó da arte acima da cabeça (EventGrab.sync_visuals), que roda nos dois lados.
```

<a id="bloco-33"></a>
## `bloco-33`

```
DESISTE DO DESFILE: o herói vencedor foi mandado pra outro canto (o
jogador clicou outra ordem) e não vai chegar. Depois de algumas viradas
entrega o prêmio sem comemoração em vez de deixar a relíquia presa em
"won_by" pra sempre — o guard de game.map_event não-vazio em on_beat_start
estaria segurando toda relíquia nova enquanto isso.
```

<a id="contest-walk-max-beats"></a>
## `CONTEST_WALK_MAX_BEATS`

```
Quantas viradas o leilão pendente espera os heróis antes de abrir de
qualquer jeito. Rede de segurança pro caso de um dos dois nunca chegar (ordem
trocada no meio do caminho, herói preso atrás de torre): sem ela a disputa
ficaria pendurada pra sempre e nenhum evento novo nasceria, porque
game.map_event continua ocupado.
```

<a id="hero-going"></a>
## `_hero_going`

```
A ORDEM deste time, nesta virada, é ir buscar o evento? Ver
on_orders_committed: é a intenção que decide, não a posição do herói no
tabuleiro (esse critério antigo é quem obrigava a esperar a caminhada
terminar — ver _hero_adjacent, que continua existindo só pro efeito visual
do arco elétrico em _update_links).
```

<a id="is-target-window-open"></a>
## `_is_target_window_open`

```
A janela pra MANDAR (pela 1ª vez) um herói buscar o evento — só a virada em
que ele NASCE. Da seguinte em diante on_orders_committed já resolveu tudo
(ganhou, perdeu ou entrou em leilão), então não há mais "tarde demais para
reagir" que valha a pena reafirmar: ou já era, ou já foi.
```

<a id="blackout-holds-cell"></a>
## `_blackout_holds_cell`

```
O apagão está com a célula do evento na mão? Verdadeiro da virada em que o
marcador dele acende até o fim do turno apagado — é exatamente a janela em
que ele está desenhado no tabuleiro (ver MatchRenderer._draw_blackout_marker,
que usa a MESMA condição pra decidir se o nó fica visível).
```

<a id="bloco-38"></a>
## `bloco-38`

```
A wave carrega o próprio nível: PRIZES é um Array[Dictionary] de CONSTANTES
compartilhadas por toda a partida — duplicar antes de escrever é
obrigatório, senão a 2ª wave reescreveria o mesmo dicionário que a 1ª já
usou (e qualquer relíquia futura junto).
```

<a id="bloco-39"></a>
## `bloco-39`

```
Zerado enquanto ELA está viva no mapa — não marca "nunca mais" (ver
_schedule_next_relic, chamado em todo caminho de resolução): o guard em
on_beat_start já impede um segundo _spawn_event no meio da atual, então
isto só existe pra deixar map_event_next_beat num estado "neutro"
enquanto a contagem desta relíquia roda.
```

<a id="next-common-prize"></a>
## `_next_common_prize`

```
Revezamento dos prêmios comuns (2026-08-30, pedido do usuário: "deve
alternar entre ele e a wave"): pega PRIZES[_common_prize_index] e avança o
índice, sem sorteio. Com dois prêmios (wave/gold) o resultado é
wave, gold, wave, gold... a partida inteira. Robusto a PRIZES mudar de
tamanho (módulo).

2026-09-03: o BAÚ DE OURO saiu do revezamento quando a run sorteada é
"wave". Motivo de design (conversa com o usuário sobre simplificar): prêmio
de leilão nunca pode ser OURO — apostar 25 pra ganhar 30 é troca seca, e
era por isso que o leilão da relíquia nunca subia. A face "wave" entrega
TEMPO (tropa que chega agora), que é a única coisa por que vale a pena
apostar ouro. O baú continua no PRIZES inteirinho porque ele volta como
FACE PRÓPRIA do caça-níquel (o RELICÁRIO de 6 baús, com escolha de carta em
vez de moeda) — quando essa face existir, ela filtra por "bau" aqui do
mesmo jeito.
No modo legado ("all": tutorial / turno zero desligado) nada muda — os dois
prêmios continuam se revezando como antes.
```

<a id="bloco-41"></a>
## `bloco-41`

```
Revertido em 2026-09-08 junto com _run_allows (ver lá o porquê — a
leitura de "libera os 3" estava errada). Run "wave": só WAVE nasce, nunca
baú — prêmio de leilão não pode ser ouro (ver o comentário de 2026-09-03
logo acima, no cabeçalho de PRIZES). BÔNUS: com só wave nascendo, TODA
aparição conta pro nível dela (ver _wave_spawn_count/WAVE_LEVEL_MAX) —
1ª/2ª/3ª vez vira nível 1/2/3 sem pular batida nenhuma. Outras runs
("all"/legado) continuam revezando wave/baú.
```

<a id="order-index"></a>
## `order_index`

```
O atributo desta janela vem da ordem embaralhada de game.
attribute_cell_order (ver setup/comentário na var), não de um sorteio
solto — garante as 3 uma vez cada na partida, nunca repete (bug
corrigido 2026-08-28). attribute_cell_stage já foi incrementado quando
esta janela foi AGENDADA (ver _schedule_next_attribute_window), então
"stage - 1" é o índice desta janela que está nascendo agora.
As três janelas consomem cada atributo uma única vez; depois da terceira o
índice não volta ao início e nenhuma nova célula é agendada.
```

<a id="begin-map-event"></a>
## `_begin_map_event`

```
Preenche game.map_event e liga marcador+aviso — compartilhado por
_spawn_event (agenda comum) e _spawn_attribute_event (agenda da célula,
2026-08-28): as duas escrevem no MESMO slot (só um evento vivo por vez no
tabuleiro), a única diferença é DE ONDE o prêmio foi sorteado.
```

<a id="schedule-next-relic"></a>
## `_schedule_next_relic`

```
Sorteia QUANDO o próximo evento da AGENDA COMUM aparece depois que o atual
se resolveu (2026-08-26: antes disso era uma por partida — ver histórico
deste arquivo). Chamado em todo caminho que zera game.map_event: ninguém
alcançou, ouro insuficiente (hoje nunca acontece, price=0), prêmio
entregue, empate no leilão.

Recebe o prêmio que acabou de se resolver (2026-08-28) pra saber pra QUAL
agenda devolver a bola: célula (ver ATTRIBUTE_PRIZES) tem agenda própria
(_schedule_next_attribute_window), o resto continua na agenda comum daqui.
```

<a id="bloco-45"></a>
## `bloco-45`

```
GERADOR (ver blackout_shield.gd): quem marca a próxima aparição dele é o
ciclo do apagão (game.blackout_turns_left), não este sorteio — devolver a
bola pra agenda da relíquia aqui faria nascer uma relíquia no meio de uma
run em que só o apagão foi sorteado.
```

<a id="shift-clear-of-reserved"></a>
## `_shift_clear_of_reserved`

```
Turnos "reservados" por outro evento de palco: a auto-evolução da Forja
central (game.NEUTRAL_TOWER_EVOLVE_BEATS) e o próximo APAGÃO TOTAL (a virada
em que o contador zera, ver game.blackout_turns_left). O sorteio de
relíquia/célula empurra pra frente enquanto cair perto demais de um deles,
pra não abrir dois eventos em turnos quase colados (queixa do usuário
2026-08-29: relíquia no 15, Forja evoluindo logo em seguida).

Este é o filtro do SORTEIO; o do NASCIMENTO é o guard de game.event_stage_beat
em on_beat_start — os dois são necessários, porque a batida sorteada aqui
pode escorregar depois (relíquia anterior ainda acesa, célula ocupada).
```

<a id="schedule-next-attribute-window"></a>
## `_schedule_next_attribute_window`

```
Avança pra próxima janela de ATTRIBUTE_WINDOWS e sorteia dentro dela (ver
a const acima — 2026-08-28). Depois da 3ª janela (2026-08-30, pedido do
usuário) a agenda termina definitivamente após a 3ª janela. O contador é
avançado para além do limite e `attribute_cell_next_beat` fica zerado, sem
repetir Força, Defesa ou Velocidade.
```

<a id="cell-waiting-for-lane"></a>
## `_cell_waiting_for_lane`

```
HOST: agenda a 3ª célula (ver LATE_GAME_STAGE acima). Se a FAIXA DE VIRADA
já abriu, ancora nela na hora. Se ainda não abriu — o normal, já que a
janela antiga (13-14) tende a chegar ANTES do gatilho da faixa (~240s de
relógio de parede, ver ComebackLaneTuning.trigger_seconds) — fica PENDENTE
(`_cell_waiting_for_lane`) e on_beat_start tenta de novo toda virada até a
faixa abrir. Mapa clássico (sem faixa, game.wide_central_lane == false):
nunca espera — cai direto na janela estática de sempre, senão a 3ª célula
nunca nasceria.
```

<a id="show-marker"></a>
## `_show_marker`

```
Nasce/reposiciona o marcador do evento vivo. Chamado uma vez por evento,
em _spawn_event — a posição não muda depois disso, a célula é fixa a
partida inteira (ver event_cell). marker_node sempre nasce null aqui: todo
caminho que resolve um evento passa por _hide_marker antes do próximo
_spawn_event, então nunca há um marcador "sobrando" de tipo errado pra
reaproveitar — instancia sempre a cena certa pro prêmio desta vez.

Prêmio comum (ouro/torre/wave) usa EVENT_MARKER_SCENE — liga só o
Sprite2D do prêmio sorteado (ver EVENT_ICON_NODE, 2026-08-28: antes os 4
dividiam um único nó "Icon", agora cada um tem o seu) e deixa os outros
escondidos. Célula de atributo (ver PRIZES) usa ATTRIBUTE_CELL_SCENE
(2026-08-28, pedido do usuário: diferenciar visualmente do resto) — mesma
lógica, com ATTRIBUTE_ICON_NODE.
```

<a id="bloco-50"></a>
## `bloco-50`

```
GERADOR do apagão (ver blackout_shield.gd): a célula já está desenhada —
é o próprio marcador do apagão, com a contagem regressiva em cima (ver
MatchRenderer._draw_blackout_marker). Um segundo sprite aqui empilharia
duas artes na mesma célula. O arco elétrico continua saindo, ancorado
naquele nó (ver _update_links).
```

<a id="hide-marker"></a>
## `_hide_marker`

```
Remove o marcador do mundo. Chamado em todo caminho que zera
game.map_event (ninguém pegou, ouro insuficiente, prêmio entregue, empate
no leilão) — nunca fica um sprite órfão preso na célula depois que a
relíquia sai de cena.
```

<a id="start-grant-flash"></a>
## `_start_grant_flash`

```
Começa o estouro de vitória (ver a var _grant_flash_team acima). Não
esconde o marcador agora — draw_marker() anima cima dele por
GRANT_FLASH_SECONDS e só ENTÃO chama _hide_marker de verdade. Time sem
marker_node próprio (o GERADOR do apagão, ver blackout_shield.gd — quem
desenha a célula é game.blackout_node) simplesmente não tem nada pra
animar aqui; o aviso dele continua sendo só o floating alert de sempre.
```

<a id="announce-prize"></a>
## `_announce_prize`

```
O congelamento pedido: o mundo para no instante em que a relíquia acende,
logo no início da virada. Reusa o MESMO mecanismo do cancelamento
(Engine.time_scale descendo em rampa, contado em tempo real) porque ele já
resolve o problema difícil: parar TUDO de uma vez, inclusive tweens de
projétil e animação de sprite, que não passam pelo game._process e
continuariam deslizando sozinhos por cima do quadro parado.
Passa kind="event" pra pular as deixas de áudio do cancelamento (zumbido,
estalo, moedas) — o script de som daquela cena não descreve esta.
```

<a id="bloco-54"></a>
## `bloco-54`

```
Som PRÓPRIO da relíquia (2026-08-26, pedido do usuário: "quero chamar
mais atenção ainda"). Antes reusava "Sucesso", o mesmo de TORRE
CONSTRUÍDA/CAPTURADA/etc — o ouvido não distinguia "relíquia acendeu" de
qualquer outra confirmação do jogo. Nó "UI/Reliquia" em AudioManager.tscn
(mesmo formato dos irmãos Sucesso/Erro/Clique). Célula de atributo ganhou
o PRÓPRIO som (2026-08-28, pedido do usuário: "diferenciar do evento") —
"UI/CelulaEnergia", mesma família de sino, timbre diferente.
```

<a id="bloco-55"></a>
## `bloco-55`

```
SEM AVISO FLUTUANTE (2026-09-07, 3ª passada — "remova esse quadro preto com
borda amarela escrito relíquia, não quero texto"). A célula é sinalizada
SEM PALAVRA NENHUMA: o mapa inteiro em preto-e-branco menos ela (o
holofote do EventStage) e o FEIXE DE LUZ caindo em cima dela (ver
MatchRenderer._draw_event_flash, que agora dura a chegada inteira). Quem
escreve o nome do evento é a janela de aviso, uma vez só.
```

<a id="bloco-56"></a>
## `bloco-56`

```
map_event_system só roda no HOST (ver o cabeçalho do arquivo) e este
estouro é instanciado direto, sem nenhum net_match.record_* — mesma
classe de bug do sopro do Diabrete antes de corrigido (ver CLAUDE.md
"padrão 2/4"). Sem isto o cliente nunca via a explosão da célula de
atributo (relatado pelo usuário 2026-09-03: "no P1 vejo a explosão,
no P2 não vejo nada"). Reusa o mesmo evento genérico "ufx" que as
receitas de ultimate de herói já usam (ver
NetMatch.record_ultimate_fx/hero_ultimate_fx.gd) — não é exclusivo
delas, só nasceu ali.
```

<a id="bloco-57"></a>
## `bloco-57`

```
CHEGADA DE EVENTO (2026-09-07, ver scripts/events/event_stage.gd): cartaz
"TURNO NN / EVENTO", janela de 20s com OK dos dois lados, e o mapa em P&B
com só esta célula pulsando. TODA vez que um evento nasce, e igual pros
três — relato do usuário jogando com amigos: "ninguém entendeu nada".

Substitui os avisos-de-uma-vez-só que existiam por evento
(AttributeCellIntroModal, BlackoutIntroModal): quem entrasse no jogo pela
segunda partida nunca mais via explicação nenhuma.

O congelamento de 1,5s continua sendo o caminho de quem NÃO tem texto
cadastrado (ver EventStage.TEXTS) — hoje é só o prêmio de torre, que está
desligado, mas o ramo existe pra nenhum evento futuro nascer mudo.
```

<a id="bloco-58"></a>
## `bloco-58`

```
OS DOIS FORAM: o leilão não abre mais NA HORA (2026-09-07, queixa do
usuário: "o leilão está ocorrendo em velocidade instantânea... se eu
clico e a outra pessoa clica, o menu já abre com o leilão; faça os
bonecos andarem até o local de disputa"). A disputa fica PENDENTE e
quem a abre é tick(), quando os dois heróis chegarem nas faces da
célula (ver stand_cell: o azul para na de baixo, o vermelho na de
cima). O jogador vê a corrida acontecer e só então lhe pedem o lance.
```

<a id="hero-adjacent"></a>
## `_hero_adjacent`

```
Adjacência igual à do INTERROMPER: o herói precisa estar numa das quatro
células vizinhas OU em cima da própria (distância Manhattan <= 1). Não
reusa ritual_system._hero_near porque aquele mede footprint de TORRE
(uma torre grande ocupa várias células) e a relíquia é sempre 1 célula.
```

<a id="update-links"></a>
## `_update_links`

```
Liga/desliga o arco elétrico de cada time conforme o herói entra/sai da
adjacência do evento. Chamado todo frame por draw_marker — barato: só
instancia/queue_free na transição, o resto é o próprio arco se
posicionando (ver conexao_evento.gd).

draw_marker roda dentro do game._draw(), então o add_child do arco vai por
call_deferred pra não mexer na árvore no meio do desenho.
```

<a id="host"></a>
## `host`

```
GERADOR do apagão: não tem marker_node próprio (ver _show_marker) — o arco
nasce do nó do apagão mesmo, que é quem está desenhado naquela célula. Sem
esta ponte o único evento em que o herói fica plantado esperando o
contador zerar seria justamente o que não mostra que ele está ligado ali.
```

<a id="open-contest"></a>
## `_open_contest`

```
Disputa: reusa a estrutura do leilão da torre neutra (game.capture_contest
+ o ContestPanel da HUD + o bloqueio de clique que ele já provoca). A
chave "map_event" é o que faz game._start_beat mandar a resolução pra cá
em vez de pra ritual_system._resolve_capture_contest, que mexe em
blue_project/red_project — e aqui não existe projeto nenhum pra mexer.

O piso: os dois lances COMEÇAM no preço do prêmio, então ninguém leva por
menos do que ele vale, nem no leilão.
```

<a id="bloco-63"></a>
## `bloco-63`

```
Descarta também o fantasma de construção que ficou parado no tabuleiro
(ver tower_system._confirm_tower_ghost): sem isto a cena da torre ficava
presa no mapa depois que o leilão engolia a ordem selada, e o jogador
tinha de recriar a torre do zero (bug 2026-08-30).
```

<a id="choose-enemy-bid"></a>
## `_choose_enemy_bid`

```
A IA aposta o piso mais um tanto proporcional ao valor do prêmio — torre
nível 2 merece briga, baú de ouro não. Nunca acima do que ela tem.

DIFÍCIL (2026-08-30): o lance passa a sair do valor que ELA dá ao prêmio
naquele momento da partida — uma célula de força com o núcleo dela caindo
vale muito mais que a mesma célula na virada 6 — com uma faixa aleatória por
cima, pra o jogador nunca conseguir decorar o número. Ver AIBrain.event_bid.
```

<a id="resolve-contest"></a>
## `resolve_contest`

```
Resolve o leilão da relíquia. UNIFICADO com o leilão de torre em
2026-08-30 (pedido do usuário: "o leilão tem que ser um só pra tudo") —
esta função tinha uma regra própria (vencedor paga o BANCO, perdedor não
paga nem recebe nada) até essa data; agora é a mesma conta de
ritual_system._resolve_capture_contest: o vencedor paga o próprio lance, e
esse lance vai inteiro pro PERDEDOR (não pro banco). Perder sai sempre no
lucro (recebe mais do que apostou), então entrar na disputa é sempre
racional — inclusive pra quem tem pouco ouro, ver AIBrain._add_event_options.

Nota (histórico, não é mais a regra): a versão antiga existia porque um
prêmio BARATO (o baú de ouro, hoje desligado — ver PRIZES) permitia
aparecer, apostar 1 de propósito, perder e sair com quase todo o lance do
vencedor de lucro — mas essa é uma decisão de BALANCEAMENTO DOS PRÊMIOS
(ninguém disputa um baú de 18 por medo de alimentar o rival), não do
leilão em si; regra unificada.
```

<a id="bid-score"></a>
## `bid_score`

```
Placar completo (forma longa) só na linha de status. O aviso flutuante do
RESULTADO ficou curto e SEM CAIXA (pedido do usuário 2026-09-05 — "quanto
texto!"), e ERGUIDO acima do ícone da relíquia (RESULT_ALERT_Y_SHIFT,
negativo = pra cima) pra não cair em cima dele.
```

<a id="bloco-67"></a>
## `bloco-67`

```
Lance 0 x 0 = alguém DESISTIU (mesma regra do leilão de torre, ver
ritual_system._resolve_capture_contest) — bug visto 2026-09-01: o
jogador apostava 0 porque o P2 tinha saído da disputa, o lance
secreto da IA também zerava, e isto caía no "EMPATE" abaixo mesmo
sem ninguém ter empatado de verdade, perdendo a relíquia à toa.
Quem ainda tinha ouro pra disputar (o rival) leva; só quando
NINGUÉM tem ouro (0 x 0 forçado) é que ela se perde, no `else`.
```

<a id="grant"></a>
## `_grant`

```
Concede o prêmio a `team`. Chamado depois do pagamento (ou do leilão) — nunca
cobra nada por conta própria.

2026-09-05: NÃO entrega mais o conteúdo na hora. Marca o dono
(game.map_event["won_by"]). O TUTORIAL pula tudo isso: o passo roteirizado
espera a resolução imediata, e um time stop de 2s no meio da lição atrapalha.

2026-09-05 (pedido do usuário: "mesmo o herói conquistando a relíquia, ela
ainda continua no campo — é pra ela sair do campo e então aparecer acima da
cabeça"): o ícone do CHÃO some AGORA, no instante em que a vitória é
decidida, não mais só quando o herói chega. Enquanto ele caminha até a
célula pra comemorar, a arte da conquista já fica pairando acima da cabeça
dele (fase "carry" em EventGrab.sync_visuals); a comemoração com time stop
continua disparando quando ele chega (tick -> event_grab.begin), e a
entrega de verdade é _grant_apply, no fim dela.
```

<a id="bloco-69"></a>
## `bloco-69`

```
GERADOR: a imunidade ao apagão é decidida por INTENÇÃO/leilão, AQUI —
não na comemoração. O herói pode nem chegar a andar até a célula (o
jogador manda ele pra outro canto, ver tick() e o fallback de 3
viradas), e mesmo quando chega o _grant_apply só roda no fim do time
stop. Sem fixar já: TowerSystem._deploy_blackout_if_due destrava
assim que game.map_event esvazia e podia soltar o apagão com
blackout_immune_team ainda vazio — apagão em cima dos DOIS, ou nos
nenhum, mesmo tendo havido um vencedor no leilão. blackout_shield.
grant() (som + letreiro + status) continua no _grant_apply; aqui só
trava o fato de jogo.
```

<a id="bloco-70"></a>
## `bloco-70`

```
Relíquia FORA do tabuleiro na hora (some o ícone + o arco elétrico).
game.map_event segue não-vazio (com "won_by"), então draw_marker e o
guard de on_beat_start continuam sabendo que há um evento pendente —
só não há mais nada desenhado no chão. A arte sobe na cabeça do herói
vencedor por EventGrab.sync_visuals (fase "carry").
```

<a id="bloco-71"></a>
## `bloco-71`

```
Sem o estouro de 0,7s do marcador aqui (_start_grant_flash): a comemoração
já leu quem levou (pose de vitória tingida + arte na cabeça) e o próprio
marcador já sumiu em alfa durante ela. Só o handshake de rede continua — o
cliente precisa do "evgrant" pra esconder o marcador dele (ver NetMatch.
record_event_grant / _sync_map_event_marker_hide).
```

<a id="wave-level"></a>
## `wave_level`

```
NÍVEL DA WAVE (2026-09-08): decidido no NASCIMENTO (ver _spawn_event),
não aqui — quem chega no fim de uma corrida por uma wave nível 3 leva
nível 3, mesmo que o "prize" só seja aplicado viradas depois (leilão,
comemoração). 1 se por algum motivo o campo não veio (relíquia
desenhada por uma versão antiga do retrato, no meio de uma partida
online que já estava rolando).
```

<a id="bloco-73"></a>
## `bloco-73`

```
`wave_count` waves de 3 tropas cada. Cada chamada alterna
melee_base/alcance pelo MESMO contador que a wave comprada usa (ver
ritual_system._begin_order), então a "dupla" da relíquia não sai de
um tipo só — vem uma leva de cada arquétipo do herói.

Bug visto 2026-08-26: as duas sub-waves nasciam na MESMA célula/lane
sem atraso entre si. Uma wave só (3 tropas do mesmo tipo) esconde a
sobreposição porque elas se fundem num grupo só quase na hora (ver
TroopCombat._can_join_groups); aqui os tipos são diferentes, então
elas NÃO se fundem e ficavam visualmente uma pilha de 6 sprites em
cima do outro. WAVE_STAGGER_DELAY espaça a 2ª sub-wave, mesma ideia
do TOWER_REINFORCEMENT_LEVEL_DELAY (tower_system.gd) pros pelotões
de reforço.
```

<a id="grant-attribute-buff"></a>
## `_grant_attribute_buff`

```
Aplica a célula de atributo carregada (ver PRIZES/ATTRIBUTE_SPAWN_FX_SCENE
acima e GAME_DESIGN.md §9.2.1). Grava direto em game.hero_buff, mesclando
por ATRIBUTO — nada de nó novo no mundo pra representar "carregando"
(decisão do usuário 2026-08-28: célula plantada gastava espaço de grid,
ver GAME_DESIGN.md §9.5); o badge acima do herói (match_renderer.
_draw_hero_buff_badge) já basta pra deixar visível quem tá com o quê.
Até 3 simultâneas (uma por atributo, 2026-08-28): esta função só SOBRESCREVE
a entrada daquele atributo específico — pegar força de novo enquanto já
carrega força apenas renova o valor, nunca soma; força+defesa+velocidade
coexistem sem problema, cada uma na própria chave.

Reciclagem da célula (2026-08-30): quando uma célula reaparece pra um
atributo que o RIVAL já carrega, quem vence a corrida por ela TOMA o buff —
a entrada some do rival e passa pra este time. Só este atributo troca de
mão; os outros que o rival tenha continuam com ele. O dono antigo nunca
perde no instante em que a célula nasce, só aqui, ao perder a corrida.
```

<a id="grant-tower"></a>
## `_grant_tower`

```
Planta a torre do prêmio. Escreve exatamente os mesmos registros que
ritual_system._complete_project escreve ao terminar uma construção — se um
deles faltar, a torre existe pra metade do jogo e não pra outra (não
atira, ou não solta tropa, ou desenha na fileira errada).

Arquétipo melee_base fixo: é o alicerce de todo herói (mesma escolha das 3
torres de abertura, ver game.tower_archetypes) e o único que cabe em 1
célula em qualquer nível — a coluna do meio é estreita e a relíquia não
pode empurrar footprint pra cima de lane.
```

<a id="bloco-76"></a>
## `bloco-76`

```
A relíquia é alcançada por um "move" comum (sem o desvio de célula
adjacente que ritual_system usa pra torre/captura/etc — ver
_order_requires_adjacent_cell), então o herói pode legitimamente estar
EM CIMA da célula quando ela vira torre. Empurra pra fora, do mesmo
jeito que qualquer ritual de torre faria.
```

<a id="draw-marker"></a>
## `draw_marker`

```
Desenha o marcador. Chamado do match_renderer, junto com o resto do mundo.
Fica no CHÃO (antes de torre/tropa/herói) por escolha: o prêmio é um lugar
do tabuleiro, não um popup — se ele passasse por cima do herói parado ao
lado, esconderia justamente a informação que decide o leilão.
```

<a id="bloco-78"></a>
## `bloco-78`

```
ESTOURO DE VITÓRIA em andamento (ver _start_grant_flash): roda mesmo com
game.map_event já vazio (_grant zera antes de chamar isto) e some
sozinho quando o tempo acaba, chamando _hide_marker() de verdade só
então. Sem marker_node (gerador do apagão) não tem nada pra animar —
só zera o estado e sai.
```

<a id="flash-ratio"></a>
## `flash_ratio`

```
1.0 -> 0.0 ao longo do estouro: nasce grande e na cor cheia de
quem ganhou, encolhe e desbota de volta pro branco normal do
ícone — mesma curva da bandeirinha de captura (ver
match_renderer._draw_relic_banner/game.capture_flag_flashes).
```

<a id="bloco-80"></a>
## `bloco-80`

```
O quadrado amarelo desenhado à mão (draw_rect) virou o Sprite2D de
EVENT_MARKER_SCENE (ver _show_marker) — aqui só anima o pulso de escala,
em cima de uma arte de verdade em vez de uma forma geométrica.

2026-09-03 (pedido do usuário, "polimento"): a CAIXA de texto com o nome
do prêmio ("CÉLULA DE ENERGIA", "WAVE GRÁTIS"…) que ficava pendurada
acima da célula saiu — era poluição visual parada no tabuleiro a partida
inteira. O que sinaliza "dá pra pegar!" agora é só o ícone: pulso de
escala (era 0.08, subiu pra 0.16). O nome do prêmio continua dito uma vez
no aviso flutuante "RELÍQUIA!" e na linha de status (ver _announce_prize)
— informação de leilão sem caixa fixa no mundo.

2026-09-04 (pedido do usuário): o PISCA de opacidade (0.3..1.0) saiu — "o
tile fica sem alpha e voltando o alpha, tira esse efeito, deixe o tile
sólido". O tile fica sempre 100% opaco; só a escala continua pulsando
pra sinalizar "dá pra pegar". Vale pra TODOS os eventos de mapa (ver
também MatchRenderer._draw_blackout_marker, mesmo pedido).
```
