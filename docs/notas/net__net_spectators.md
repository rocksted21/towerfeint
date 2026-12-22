# net/net_spectators.gd

<a id="cabecalho"></a>
## `cabecalho`
PLATEIA da sala de amigo (pedido de 2026-09-25: "quando a sala estiver cheia,
poder entrar de espectador, mostrar os nomes na sala, assistir a partida com
atraso; e se a partida já estiver rolando, a sala continua na lista pra alguém
entrar no meio e assistir"). Escolha do usuário: **visão neutra**: quem assiste não
vê segredo de nenhum dos dois (ver `net__net_spectator_redact.md`).

Peças:
- **relay** (`relay/src/index.js`): hello `mode:"watch"`, plateia fora da conta
  de sala cheia e de master, `spectator_joined/left` só pros jogadores, alvos
  2 (só plateia) e 3 (só jogadores), quadro de espectador sempre só pro master,
  último jogador saindo fecha a plateia (`closed`), vitrine `?watch=1` com
  `playing/spectators/watchable`. Teto: `MAX_SPECTATORS = 6`.
- **NetManager**: `watch()`, `is_spectator`, `MSG_WATCH_HELLO/ROSTER/
  WATCH_SNAPSHOT/WATCH_KEYFRAME`, trava no `_send`, triagem no `_on_frame`.
- **este módulo**: a lista da sala (dono monta e espalha), os nomes aceitos,
  e a fila de atraso de quem assiste.
- **net_spectator_stream.gd** (quem simula) e **spectate_match.gd** (a tela
  da plateia na partida). Sala: `ui/lobby/room_watch.gd`.

Custo pros jogadores: o relay é quem copia o pacote pra cada espectador, então
1 ou 6 assistindo custa o MESMO upload pro celular de quem simula. O retrato da
plateia é à parte (5/s, sem segredo) e só existe com alguém assistindo.

<a id="relay"></a>
## `relay`
`spectator_joined/left` chegam aos DOIS jogadores (quem simula na aula é o
convidado e precisa saber que tem plateia). `peer_joined/left` continuam sendo
só de jogador — espectador nunca vira "o outro jogador" (`remote_peer_id`).

<a id="is-spectator"></a>
## `is_spectator`
Liga em `watch()`, desliga só em `stop()`. Quando a sessão acaba sozinha
(`_end_watch`: expulso, sala fechou, caiu, senha errada) o socket fecha mas o
papel fica, pra nada de jogo escapar pelo `_send` no meio da volta; quem chama
`stop()` é a tela (sala ou partida).

A partida da plateia usa outra trava, `SpectateMatch.watching()` (estática,
liga em `enter`, desliga quando a tela da sala nasce): assim a partida continua
"de plateia" até sair da cena mesmo que a conexão caia no meio.

<a id="watch"></a>
## `watch`
1. relay `watch` → `joined` com `spectator:true`;
2. `_on_connected_as_client` manda `MSG_WATCH_HELLO [senha_fp, nome]` ao master;
3. o dono confere a senha (mesmo resumo SHA-256 do convidado). Errada =
   `relay.kick(id, "Senha errada.")` (o motivo chega no espectador);
4. certa = nome entra em `names` e a lista sai pra sala toda
   (`MSG_ROSTER`, alvo 0). O espectador se acha na lista (`accepted`) e
   dispara `watch_started`.
Dono de build antiga ignora o hello: a sala desiste em 8 s
(`RoomWatch.ACCEPT_TIMEOUT`) com "Dono da sala precisa atualizar o jogo."

<a id="whitelist"></a>
## `whitelist`
Quem assiste só processa `MSG_ROSTER`, `MSG_WATCH_SNAPSHOT` e `MSG_MATCH_START`
(os dois últimos só depois de aceito). Todo o resto que o host manda com alvo 0
(pronto, cutucar, cristais do GM, resultado de senha, EXPULSAR do convidado...)
chega na plateia e é jogado fora aqui — sem isto um "Você foi expulso" pro
convidado derrubaria a plateia inteira.

Do lado de quem joga, quadro vindo de um id da plateia (`relay.spectator_ids`)
só pode ser hello ou pedido de tabuleiro (`_on_frame_from_spectator`).

<a id="note-match-over"></a>
## `note_match_over`
A lista leva o payload da partida no ar (`m`): é por ela que quem chega no meio
cai direto na partida. Limpa no fim de jogo (o retrato da plateia vê
`game_over`) e na saída da cena (`net_match.teardown`), e a vitrine volta a
`playing:false`. A sala também nunca reabre a partida que acabou de assistir
(`SpectateMatch.watched_seed`, pelo `map_seed`).

<a id="atraso"></a>
## `atraso`
`push_snapshot` segura cada pacote `watch_delay_seconds` (3 s) e entrega em
ordem via `NetManager.snapshot_received` — o `net_match` do espectador é o
mesmo caminho do convidado, sem saber do atraso. O atraso é só no aparelho de
quem assiste; a partida dos dois não espera ninguém. Partida nova esvazia a
fila (`clear_feed`) pra sobra da anterior não cair no tabuleiro novo.

<a id="torcida"></a>
## `torcida`
Pedido de 2026-09-25 (mesmo dia, olhando os vãos vazios no alto da tela da
partida): nomes da plateia nos vãos, com reação pequena do lado do nome nos
lances, "sem spam, no máx 2 por turno".
- **Lado:** na sala, quem assiste toca num herói pra torcer por ele
  (`MSG_WATCH_CHEER`, "p1" = dono da sala, "p2" = convidado; tocar de novo
  larga). Quem não escolhe vai pro lado mais vazio (`fans()`, mesma conta em
  todo aparelho). Na partida: esquerda = torcida do AZUL, direita = do
  VERMELHO (o tabuleiro não espelha; azul é sempre a esquerda). Na aula o dono
  joga de vermelho — por isso o lado é guardado como p1/p2 e não como cor.
- **Reação:** `MSG_WATCH_REACT` (plateia -> dono) com um id de `REACTIONS`
  (KKKK / UAU! / BOA!). O dono confere o teto (`watch_reacts_per_beat` por
  virada, contado com a virada da partida dele via `beat_source`) e espalha
  `MSG_WATCH_REACT_SHOW [id, reação]` pra sala toda. Quem desenha é
  `ui/watch_crowd.gd`; quem oferece os botões é `spectate_match.gd`.

