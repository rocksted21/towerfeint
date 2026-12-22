# Notas de `scripts/net/net_snapshot_delta.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
net_snapshot_delta.gd — comprime o retrato do tabuleiro (ver
net_match.gd/build_snapshot) num DELTA antes de mandar pela rede.

PROBLEMA que isto resolve (ver memória do projeto / comentário 2026-09-02
em net_match.gd): build_snapshot() manda o tabuleiro INTEIRO a cada envio —
tropas, torres, textos, efeitos, ~460 linhas de campos — e mesmo comprimido
(gzip+base64, ver NetManager._encode) isso é pesado demais pela nuvem de
verdade (Photon Fusion): o cliente fica cada vez mais atrasado porque
decodificar+aplicar cada retrato leva mais tempo do que o intervalo entre
eles.

SOLUÇÃO: a cada envio, o HOST só manda os campos de topo que MUDARAM desde
o último retrato enviado, e só as TROPAS (por net_id) cujos campos
mudaram — e dentro de cada tropa, só os campos que mudaram nela. A maior
parte do tabuleiro (posição de torre, ouro, textos, estado de ritual...)
fica parada na maioria dos ticks, então a maioria dos envios vira um
pacote minúsculo. Tropa em marcha ainda muda posição every tick, mas só
ela — os ~20 outros campos que uma tropa carrega (tipo, time, hp, alvo,
fase visual...) só viajam quando mudam de verdade.

AUTOCORREÇÃO: o canal continua unreliable_ordered (retrato pode se perder).
Um delta sozinho NUNCA se autocorrige de um pacote perdido — ele só
descreve a diferença a partir do retrato anterior, não o estado inteiro.
Por isso, a cada NetMatchTuning.keyframe_every_n_snapshots envios, manda um
KEYFRAME: o tabuleiro inteiro, igual ao comportamento antigo, e reseta a
baseline do diff. Isso limita por quanto tempo um pacote perdido (ou
qualquer divergência de bug) consegue deixar o cliente com dado velho.

Uma instância de cada lado: o HOST usa build_packet() (chamado a cada
host_stream); o CLIENTE usa apply_packet() (chamado a cada snapshot
recebido) pra reconstruir, em cima do último retrato COMPLETO já visto, um
dicionário no mesmo formato de sempre — dali em diante net_match.gd trata
exatamente como tratava o retrato inteiro de antes (_apply_snapshot não
muda nada).
```

<a id="seq-key"></a>
## `_SEQ_KEY`

```
Numeração do pacote: "sq" = este envio, "bs" = em cima de qual retrato
CONFIRMADO ele foi montado (0 = keyframe, não depende de nada). Nomes
curtos porque viajam em TODO pacote (ver NetManager._encode: o retrato é
texto).
```

<a id="always-send-keys"></a>
## `_ALWAYS_SEND_KEYS`

```
"vfx"/"sfx" (ver net_match.gd/record_projectile, record_sfx) NÃO são
estado — são filas de evento "dispare uma vez" que build_snapshot() já
esvazia a cada chamada. Diferente de "towers" ou "blue_gold" (onde
repetir o mesmo valor é sempre correto pular), dois retratos SEGUIDOS
que por acaso tenham o mesmo evento (raro, mas possível: mesmo projétil,
mesma origem/destino) comparariam como "iguais" e o segundo tiro sumiria
sem tocar/aparecer no cliente. Ficam de fora do diff — sempre vão no
pacote, vazios ou não (custam quase nada depois do gzip).

"map_event"/"capture_contest" (achado 2026-09-03, auditoria motivada pelo
bug do hero_ultimate_active — ver o comentário grande dele em net_match.gd
e CLIENT_ULT_WATCHDOG_SECONDS): os dois são pequenos, ficam a MAIOR parte
da partida parados em `{}`, e a cada tanto viram um dicionário populado por
UMA JANELA CURTA (a relíquia aparece/some; o leilão abre/resolve em ~1
batida) antes de voltar a `{}` — e ESSE retorno a `{}` é exatamente o tipo
de transição que o `_last_sent` "esquece" pra sempre se o UM pacote que a
carrega se perder (mesma causa raiz do hero_ultimate: `_last_sent` é
atualizado como se tudo tivesse chegado, sem ACK nenhum). Diferente do
hero_ultimate (acontece 1x na partida inteira), estes dois normalmente se
AUTOCORRIGEM no próximo ciclo (a relíquia volta, um leilão novo abre) — mas
na ÚLTIMA janela da partida não sobra próximo ciclo, e enquanto ela dura o
cliente fica com o marcador da relíquia PRESO na tela (cosmético) ou —
pior, capture_contest — com QUASE TODO O INPUT DO JOGADOR TRAVADO (ver
MatchUI._update_ui: contest_panel, botões de torre/ritual/hero
ultimate/emote todos leem `game.capture_contest.is_empty()` direto do
retrato espelhado). Os dois são pequenos demais (poucos campos) pra
justificar o mecanismo de sub-diff por célula de "tower_fx" — mandar
sempre, mesmo vazio, é mais barato que um watchdog e não depende de
nenhuma janela de segurança arbitrária.

"tz" (TURNO ZERO, 2026-09-03) entrou pelo MESMO motivo dos dois acima, e é
o caso mais puro deles: o campo vive ~15 segundos no começo da partida e
depois congela pra sempre em `{"p": "done", ...}`. A transição que importa é
exatamente a última — "prep" -> "done" —, e é ela que o `_last_sent`
esquece pra sempre se aquele UM pacote se perder. O sintoma seria a faixa de
PREPARAÇÃO grudada na tela do cliente com a partida já rolando por baixo
(o tabuleiro dele continua clicável, então não trava o jogo — só fica
errado). O keyframe periódico corrigiria sozinho, mas só depois de
keyframe_every_n_snapshots (60 retratos = ~6s a 10/s), e 6 segundos de faixa
fantasma logo na abertura é caro demais pra economizar seis campos curtos.
"auction_payout" (2026-09-08) entra pela MESMA razão de "capture_contest": é
um dicionário curto que vive só durante a pausa dramática do leilão (~4s) e
volta a `{}`, e esse retorno a `{}` é a transição que o `_last_sent` esquece
se o pacote se perder — deixaria o rio de moedas preso na tela do cliente.
```

<a id="subdiff-keys"></a>
## `_SUBDIFF_KEYS`

```
Chaves cujo valor é um DICIONÁRIO GRANDE, indexado por célula, em que a
cada envio quase nada muda — mas o diff de topo é tudo-ou-nada: basta UMA
sub-chave diferente e o campo INTEIRO viaja de novo.

Achado 2026-09-03 (investigação do lag que piora conforme a partida
avança): "tower_fx" (ver net_match._capture_tower_fx) é justamente esse
caso e é, de longe, o campo mais gordo do retrato — ele guarda um registro
por CanvasItem DE CADA TORRE do tabuleiro (as cenas de torre têm de 19 a 42
nós cada), então ele CRESCE A CADA TORRE CONSTRUÍDA. Quando o cultista de
UMA torre troca de animação, o diff antigo remandava o estado de TODAS as
torres. Era o mecanismo que faltava pra explicar "cada turno fica pior":
não é o tempo de partida, é o tabuleiro enchendo. (E era invisível pro
benchmark sintético em tests/net_lag_diagnostic.gd, que manda
"tower_fx": {} — vazio.)

Aqui esses campos passam a viajar POR SUB-CHAVE (por célula), igual as
tropas já viajavam por net_id.
```

<a id="bloco-5"></a>
## `bloco-5`

```
─── A BASE DO DIFERENCIAL MUDOU (2026-09-06) ───
Até aqui a diferença era montada contra o ÚLTIMO RETRATO ENVIADO, e o envio
era tratado como se fosse chegada: `_last_sent` era atualizado sem ACK
nenhum. Um pacote que se perdesse ou chegasse tarde deixava o cliente
reconstruindo em cima de uma base que ele NUNCA TEVE — ouro errado, tropa
teleportando, torre que não aparece — até o keyframe seguinte tapar o
buraco. Agora a base é o retrato que o cliente CONFIRMOU (ver
scripts/net/net_stream_pacer.gd): quem guarda a história é o pacer, e ela
entra aqui por parâmetro. Divergência silenciosa deixou de ser possível.
```

<a id="build-packet"></a>
## `build_packet`

```
HOST: `full` é o retrato inteiro de agora (build_snapshot()); `seq` é o
número deste envio e `base` é a entrada de história do último retrato
CONFIRMADO pelo cliente (`{}` = nenhuma, sai keyframe). Devolve o pacote
pronto pra NetManager.send_snapshot.
```

<a id="dirty-sub"></a>
## `dirty_sub`

```
CLIENTE: quais sub-chaves dos _SUBDIFF_KEYS chegaram DIFERENTES desde a
última vez que o desenho leu isto (chave de topo -> {sub-chave: true}).
Acumula entre retratos porque podem chegar dois pacotes no mesmo frame e o
desenho só roda uma vez. Valor `true` no lugar do dicionário = "chegou
keyframe, considere tudo sujo".

Existe pra o cliente não refazer trabalho que ninguém pediu: aplicar
tower_fx é `get_node_or_null()` + escrita de propriedade em CADA nó de
CADA torre (ver net_match._apply_tower_fx) — centenas de buscas por
retrato, 10x por segundo, num tabuleiro cheio, sendo que o normal é UMA
torre ter mexido. Mesmo espírito do diff em si, só que do lado de aplicar
em vez do lado de mandar.
```

<a id="current"></a>
## `current`

```
typeof em vez de `== true`: quando um delta já marcou sub-chaves, o valor
guardado aqui é um DICIONÁRIO, e comparar Dictionary com bool é erro de
execução em GDScript ("Invalid operands"). Era exatamente o que derrubava
o cliente quando um KEYFRAME chegava logo depois de um delta que já tinha
sujado alguma torre — que é o que acontece na saída de um congelamento
(crash relatado pelo usuário 2026-09-03, no zoom ao fechar o modal).
```

<a id="client-seq"></a>
## `client_seq`

```
CLIENTE: aplica `packet` (keyframe ou delta) em cima de `latest` — o
último retrato COMPLETO reconstruído (mesmo formato de build_snapshot(),
mutado in-place e também devolvido por conveniência) — e de
`latest_troops`, a tabela net_id -> tropa que anda junto (mutada
in-place; latest["troops"] é reconstruído a partir dela no final). Chame
isto ANTES de repassar `latest` pro resto do net_match.gd tratar como
retrato inteiro de sempre.
CLIENTE: número do último pacote APLICADO aqui. É ele que viaja de volta no
ACK (ver net_match._on_snapshot_received / NetManager.send_snapshot_ack) e é
contra ele que o host monta o próximo diferencial.
```

<a id="client-history"></a>
## `_client_history`

```
CLIENTE: cópias do tabuleiro reconstruído nos últimos seqs aplicados.

─── POR QUE GUARDAR ISTO (medido em tests/net_flow_test.gd) ───
Enquanto o ACK de um retrato não chega ao host (uma ida-e-volta inteira), o
host monta TODOS os pacotes seguintes em cima da MESMA base — a última que
ele teve confirmada. Sem esta história, o cliente aplicava o primeiro que
chegasse e RECUSAVA os seguintes, que são justamente os mais NOVOS: numa
linha de 250ms o ritmo caía pra ~1 retrato por ida-e-volta mesmo com a
janela aberta. Guardando o estado daquela base, ele reconstrói a partir dela
e SALTA pro pacote mais novo — que é o que se quer ver na tela.
Cada entrada é uma cópia profunda do tabuleiro. O fundo tem que cobrir o
TETO da janela do host (NetMatchTuning.stream_window_max, hoje 8) com folga:
se o cliente andar mais estados do que ele guarda, a base que o host ainda
está usando cai da história e ele passa a recusar tudo até o host descobrir
sozinho — foi o que a bancada mostrou na linha de 30% de perda quando a
janela ficou adaptativa (fundo 5 contra janela 8).
```

2026-09-23: o fundo virou `_history_depth`, passado por net_match como
`stream_window_max + 6` (a janela subiu de 8 pra 20). `_CLIENT_HISTORY_DEPTH`
(12) ficou só como piso/padrão das bancadas.

<a id="can-apply"></a>
## `can_apply`

```
CLIENTE: este pacote pode ser aplicado em cima de algo que eu tenho? Um
diferencial só faz sentido em cima da base exata em que foi montado;
aplicar em cima de outra coisa é o que produzia ouro/posição errados em
silêncio. Recusar é de graça: o host monta o próximo em cima do que eu
confirmei.
```

<a id="bloco-12"></a>
## `bloco-12`

```
CÓPIA PROFUNDA, não referência (bug meu, corrigido 2026-09-06): aplicar o
diferencial em cima do que voltou daqui MUTA o dicionário — o merge por
tropa (`local[field] = ...`) e o de sub-chave de tower_fx escrevem dentro
do valor. Sem copiar, quem estava sendo escrito era A PRÓPRIA HISTÓRIA:
a base guardada ia sendo contaminada com valores mais novos, e uma volta
posterior a ela reconstruía um tabuleiro que nunca existiu. A bancada não
pegou porque ela só compara o retrato RECÉM-aplicado, e a corrupção só
aparece na SEGUNDA volta à mesma base.
```
