# lobby/room_ready.gd

## cabecalho
Pedido de 2026-09-25 (sala de amigo):
- **PRONTO dos dois.** O botão da direita da sala é PRONTO nos dois aparelhos
  (antes era COMEÇAR só no host). Quando os dois estão prontos e o portão da
  sala está aberto (novato/handicap aceito), o host dispara a partida sozinho —
  o último clique sela, sem clique extra. Apertar de novo (DESMARCAR) desfaz.
- **Mudou a partida, o pronto cai.** Trocar herói (qualquer lado) ou evento
  (host) chama `invalidate()`: zera os dois e manda `MSG_READY_CLEAR`.
- **EXPULSAR** (só host) ocupa o lugar do COPIAR CÓDIGO enquanto tem convidado.
  `NetManager.kick_remote_peer()` manda o motivo (o convidado sai sozinho) e
  pede `{"t":"kick"}` ao relay, que derruba o socket de quem travou. O kick do
  relay só vale depois do deploy (`relay/`, `npm run deploy`).
- Rede: `MSG_READY` [bool] e `MSG_READY_CLEAR` [] no NetManager (`_send_lobby`).

## sala-nao-fecha
Quando o convidado saía, o NetManager emite `peer_left` **e** `disconnected`;
o `_on_disconnected` do lobby jogava a sala do host pra "livre". Agora ele
ignora quando `NetManager.is_host and NetManager.in_room()`.

## tick
2026-09-25: saiu o "VOCÊ: / OUTRO:" do meio da sala e o "Aperte PRONTO.";
o nome de cada jogador foi pra baixo do herói dele e o PRONTO virou um tick
verde no canto do retrato (`ready_tick.gd`, desenhado com linha porque a fonte
pixel não tem ✓). `paint()` acende os dois ticks (P1 = host).
