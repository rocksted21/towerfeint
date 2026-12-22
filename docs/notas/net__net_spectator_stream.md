# net/net_spectator_stream.gd

<a id="cabecalho"></a>
## `cabecalho`
O retrato da PLATEIA do lado de quem SIMULA. Pega carona no `full` que
`net_match._stream_once` já montou pro convidado (não monta outro retrato),
tira os segredos (`net_spectator_redact.gd`) e manda em
`watch_snapshots_per_second` (5/s) com alvo 2 (só plateia).

Por que numeração própria e sem ack: o fluxo do convidado é diferencial em cima
do que O CONVIDADO confirmou; quem entra no meio não tem essa base, e reusar
esse fluxo perde pacote sem parar. Aqui cada pacote é o diferencial em cima do
ANTERIOR da plateia; o canal é TCP pelo relay (chega tudo, em ordem), então a
cadeia não quebra. Quem entra no meio (ou perdeu o fio) pede o tabuleiro
inteiro (`MSG_WATCH_KEYFRAME`); o intervalo mínimo entre dois é
`watch_keyframe_min_seconds`.

**Não fura o item 8 do checklist do ONLINE** ("ou é confirmado, ou não
existe"): este retrato só é montado DENTRO do `_stream_once` do convidado. Se o
upload de quem simula engasgar, os acks do convidado atrasam, o pacer para o
fluxo dele — e o da plateia para junto. A plateia nunca empurra lag pra partida.

Efeitos (`vfx`/`sfx`) de todos os retratos do convidado entre dois da plateia
são juntados (teto de 3 retratos, igual ao cliente), senão a plateia perdia 2
de cada 3 tiros.

Sem plateia (`NetManager.has_watchers()` falso) não faz nada e esquece a base:
quem chegar começa por tabuleiro inteiro. No `game_over` avisa o dono
(`note_match_over`) pra plateia nova não cair numa partida acabada.
