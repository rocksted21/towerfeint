# Notas de `scripts/net/net_stream_pacer.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
(sem class_name de propósito, mesma regra de net_pause_guard.gd: quem usa
faz preload. class_name depende do cache de classes globais do editor ter
varrido o arquivo, e um arquivo NOVO só entra nesse cache depois de uma
varredura — até lá o parser acusa "Could not find type" em quem o usa como
anotação de tipo, e uma EXPORTAÇÃO feita antes dessa varredura sai quebrada.)
net_stream_pacer.gd — CONTROLE DE FLUXO do retrato (host -> cliente).

─── O BUG QUE ISTO MATA (2026-09-06, 3º playtest) ───
"Do turno 3/4 em diante fica tudo mais lagado, e quanto mais tempo pior; as
tropas teleportam; o ouro do host é um e o do cliente é outro; o host manda
criar torre e demora DOIS TURNOS pra aparecer."

Um atraso que só CRESCE não é perda de pacote nem CPU — é FILA. E a fila só
cresce sem parar quando o canal ENTREGA TUDO (reenviando o que se perdeu) e
quem escreve nele escreve mais rápido do que ele drena. Era exatamente o
caso aqui: a anotação `@rpc(..., "unreliable_ordered")` em
NetManager._fusion_snapshot é decoração — quem transporta não é o
multiplayer do Godot, é o RPC da Fusion, que tem REENVIO próprio (as
strings RPC_ERROR_MAX_ATTEMPTS / sendInFragments estão no binário da
extensão). Ou seja: nenhum retrato era descartado. O host despejava um
retrato a cada 100ms sem nunca perguntar se o anterior tinha chegado, e
qualquer segundo em que a linha ficasse mais estreita que isso virava
atraso PERMANENTE, somado ao que já tinha. Daí "2 turnos": não é lentidão,
é o cliente lendo um retrato de 40 segundos atrás — com o ouro daquela
época e a torre ainda não construída.

E era também a causa do OUTRO sintoma. O diferencial (ver
net_snapshot_delta.gd) montava a diferença contra o ÚLTIMO RETRATO ENVIADO,
fingindo que enviar é o mesmo que chegar. Um pacote atrasado/perdido e o
cliente reconstruía o tabuleiro em cima de uma base que ele nunca teve —
dado errado até o keyframe seguinte. É o "ouro diferente" e o "teleporte"
(a posição só se corrigia de 6 em 6 segundos, quando o keyframe caía).

─── A REGRA ───
O host nunca fica mais de `window` retratos à frente do que o cliente
CONFIRMOU. Cheia a janela, o retrato do frame simplesmente NÃO É MANDADO —
e não vira fila: o próximo envio já carrega o estado novo do mundo, porque
o retrato é sempre montado na hora. É a diferença entre "atrasar" e
"pular", e pra um jogo de tabuleiro parado pular é sempre melhor.

Consequência boa de graça: com ACK, a BASE do diferencial passa a ser o
último retrato que o cliente confirmou ter aplicado — não dá mais pra
divergir, porque a diferença é sempre calculada contra algo que o outro
lado provou ter. O keyframe periódico deixa de ser necessário (ver
NetMatchTuning.keyframe_every_n_snapshots, agora 0).

Ritmo resultante: `window` retratos por RTT. Com 120ms de ida-e-volta e
janela 3 dá ~25/s (mais do que o teto de snapshots_per_second); com uma
linha ruim de 400ms cai sozinho pra ~7/s. Ele se adapta à linha do jogador
em vez de exigir um número certo no Inspector.

Uma instância por partida, só no HOST (o cliente não pauta nada). Nasce em
net_match.setup.
```

<a id="ack-timeout-ms"></a>
## `_ack_timeout_ms`

```
Sem NENHUM ACK por esse tempo, destrava na marra e recomeça por um
keyframe. Cobre o ACK que se perdeu, o cliente que engasgou e o cliente de
build ANTIGA (que não sabe confirmar) — nesse último caso o online degrada
pra um retrato por timeout em vez de morrer.
```

<a id="effective-window"></a>
## `effective_window`

```
Janela DE VERDADE deste instante, medida pela linha em vez de fixa.

Achado no playtest de 2026-09-06 (HUD): o RTT entre as duas máquinas era de
350-400ms. Com janela fixa de 3, o teto de ritmo vira 3/0,4s ≈ 7 retratos
por segundo por mais que se peça 10 — a linha, e não o Inspector, passa a
mandar. A conta certa é a do CANO: pra manter N retratos por segundo numa
linha de RTT ms, precisam caber RTT/intervalo retratos dentro dele.

Isto NÃO é afrouxar o controle de fluxo: os pacotes em voo compartilham a
MESMA base confirmada, e o cliente salta pro mais novo que conseguir aplicar
(ver NetSnapshotDelta._client_history). O atraso continua limitado pelo RTT;
o que cresce é só quanto do cano fica ocupado.
```

<a id="bloco-4"></a>
## `bloco-4`

```
─── SONDA, NÃO RECOMEÇO (corrigido 2026-09-06, 4º playtest) ───
A 1ª versão jogava a base confirmada fora aqui, e o pacote seguinte
saía KEYFRAME. Foi a pior coisa possível justo no pior momento: o
HUD do host mostrou `recup=15` numa partida de meio minuto, ou seja,
quinze tabuleiros inteiros (~6,5 KB cada) enfileirados dentro da
janela de decisão — onde a rede do host só respira nos quadros de
pulso. Cada keyframe demorava mais que o timeout, o timeout mandava
outro, e o cliente ficava 10 segundos sem receber nada (`idade=10866ms`
na tela dele).
Agora a base confirmada FICA e a sonda é um diferencial pequeno em
cima dela. Se o cliente ainda a tem, ele aplica e confirma —
destravado. Se não tem, ele RECUSA e reafirma onde está (ver
NetSnapshotDelta.can_apply); aí sim, quando esse seq não estiver mais
na história, baseline() vem vazia e o keyframe sai — uma vez, com
motivo.
```

<a id="bloco-5"></a>
## `bloco-5`

```
ESCAPE: se as sondas não resolveram e o voo já passou do teto com
folga, o cliente não está mais em lugar nenhum que eu conheça —
recomeça de verdade (baseline vazia = keyframe). É o único caminho
que ainda manda tabuleiro inteiro, e ele custa uma sonda perdida a
cada `ack_timeout` antes de acontecer. O limite é o mesmo fundo da
história do CLIENTE (NetSnapshotDelta._CLIENT_HISTORY_DEPTH): mais do
que isso e a base que eu ainda uso já caiu da memória dele.
```

<a id="bloco-6"></a>
## `bloco-6`

```
ACK REPETIDO: o cliente recusou um pacote e está reafirmando onde
parou. Não conta como confirmação — e de propósito NÃO adia o
timeout: um cliente que só reafirma é um cliente EMPACADO, e é
exatamente aí que o keyframe da recuperação precisa sair. (Adiar
aqui era um travamento possível: a janela cheia nunca abriria porque
o relógio do timeout nunca chegaria ao fim.)
```
