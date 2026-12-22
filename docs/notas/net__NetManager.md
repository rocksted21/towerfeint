# Notas de `scripts/net/NetManager.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
NetManager — camada de rede pública. Por baixo usa o RELAY próprio via
WebSocket (ver scripts/net_relay/relay_connection.gd e relay/ na raiz do
repositório); pro resto do jogo continua sendo a mesma API de sempre
(host/join/peer_joined/send_order/send_snapshot...), então
arcane_feint_match.gd e net_match.gd não precisaram mudar nada.

HISTÓRICO DO TRANSPORTE: relay Godot próprio (até 2026-09-02) -> Photon
Fusion (2026-09-02 a 2026-09-22) -> relay WebSocket no Cloudflare
(2026-09-22). A Fusion saiu porque a extensão nunca carregou no Android
(binários arm64 vazios no pacote preview) — jogo de celular com online só
em desktop. O WebSocketPeer é do próprio Godot e roda em toda plataforma.
Requisito agora: só o endereço do relay em tuning/net_relay_tuning.tres.

Client-host: quem aperta "Hospedar" cria a sala (vira master no relay,
roda a simulação); quem aperta "Entrar" com o código da sala vira
cliente. Sala = código de texto, não IP — ver join()/host().

Camadas:
  1. Conexao      — host()/join()/stop() + sinais de peer.
  2. Inicio       — start_match(): o host manda heroi/mapa/dificuldade e os
                    dois trocam pra cena da partida juntos.
  3. Durante o jogo — send_order() (cliente -> host) e send_snapshot()
                    (host -> cliente, ~15x/s). Ver arcane_feint_match.gd.
```

<a id="snapshot-ack-received"></a>
## `snapshot_ack_received`

```
HOST recebeu a confirmação de que o cliente APLICOU o retrato de número
`seq` (ver scripts/net/net_stream_pacer.gd). É o que impede o host de correr
na frente do cliente e o que dá ao diferencial uma base que o outro lado
comprovadamente tem.
```

<a id="peer-pause-changed"></a>
## `peer_pause_changed`

```
QUALQUER UM DOS DOIS lados abriu ou fechou o menu de opções durante a
partida (ver options_screen.gd) — o OUTRO lado precisa saber, senão a tela
dele simplesmente para de responder sem explicação (relatado pelo usuário
2026-09-02: "achei que tinha travado/perdido conexão").
```

<a id="music-received"></a>
## `music_received`

```
HOST escolheu a música que está tocando agora. `track_name` é o nó
MusicTrack (contexto: "Partida_Calma", "Hino_Zarak", "Herois/Zarak/
Ultimate"...) e `index` é a posição dentro da playlist DAQUELE contexto.
Ver MusicManager — a trilha era sorteada localmente em CADA máquina, então
os dois jogadores ouviam músicas diferentes (relatado pelo usuário), e
tudo que só o host dispara (hino de herói, grito do ultimate, virada pra
fase agressiva) nunca chegava ao cliente porque quem chama play() é
simulação host-only.
```

<a id="client-hero-received"></a>
## `client_hero_received`

```
CLIENTE avisou o host qual herói ELE escolheu (na tela de seleção, antes do
lobby). Sem isto o herói vermelho era sorteado pelo host
(MatchConfig.pick_random_ai_hero) e a escolha do convidado era jogada fora —
ver lobby_screen.
`ultimate_index` viaja junto (2026-09-03, feature de ultimate pro
vermelho): o golpe que o cliente escolheu no loadout dele, mesmo campo que
`player_ultimate_index` já é pro azul — sem isto o host não teria como
saber QUAL dos golpes do herói vermelho rodar quando o cliente usar o
próprio ultimate.
```

<a id="client-profile-received"></a>
## `client_profile_received`

```
CLIENTE avisou o host se JÁ DESTRAVOU o evento da abertura (turno zero).
Numa sala vale o menor dos dois lados — basta um iniciante pra a partida
rodar sem evento (ver lobby_screen e Progression.events_unlocked). Canal
próprio, e não mais um argumento em client_hero_received: os dois viajam
juntos hoje, mas são coisas diferentes, e o herói pode mudar sem o perfil
mudar (troca de personagem com a sala aberta).
```

<a id="room-note-received"></a>
## `room_note_received`

```
HOST contou ao cliente em que pé a SALA está: se a partida vai ter evento e,
quando o COMEÇAR está travado, por quê. Só o host sabe juntar as duas
metades (ele tem o próprio save e o perfil do convidado), então o convidado
depende desta linha pra entender por que a partida não sai — sem ela, o
veterano que entrou numa sala de iniciante ficaria olhando uma tela parada.
```

<a id="post-match-peer-ready"></a>
## `post_match_peer_ready`

```
O outro lado já apertou JOGAR na tela de personagens pós-partida? Trinco,
não sinal — ver _fusion_endgame pro porquê (o recado pode chegar antes de
a tela que o escuta existir). Zerado ao começar uma partida e ao derrubar a
sala.
```

<a id="last-snapshot-bytes"></a>
## `last_snapshot_bytes`

```
DIAGNÓSTICO: tamanho (em bytes, já com gzip+base64) do último retrato que
saiu daqui. Quem lê é o log de net_match.gd (ver NetStreamDebug) — medir
dentro do _send é o único lugar que sabe o número REAL que foi pra rede,
sem pagar um segundo encode só pra medir.
```

<a id="bloco-10"></a>
## `bloco-10`

```
A rede não pode parar quando a ÁRVORE para (menu de opções). Este autoload
fica em PROCESS_MODE_ALWAYS e o RelayConnection (filho dele) herda — o
socket é pesquisado no _process do filho. Na época da Fusion havia um
NetPauseGuard que caçava o nó interno dela pra promover; saiu junto com
ela (2026-09-22). `Engine.time_scale = 0` também não para o socket: o
_process continua sendo chamado (com delta 0) e o poll não depende de delta.
```

<a id="has-remote-peer"></a>
## `has_remote_peer`

```
Estou numa sala COM o outro jogador dentro?

─── POR QUE NÃO BASTA `remote_peer_id != 0` (achado 2026-09-05) ───
`remote_peer_id` só é preenchido por `Fusion.player_joined`, e a Fusion
avisa quem JÁ ESTAVA na sala sobre o recém-chegado — nunca o contrário (é
a mesma assimetria que obrigou `send_to_master` a existir, ver
fusion_connection.gd). Ou seja: no CLIENTE esse id é ZERO a partida
inteira, e `has_remote_peer()` respondia SEMPRE false lá.

Isso quebrava, em silêncio, tudo que pergunta "ainda tem sessão viva?" no
lado do convidado: ele nunca entrava no aperto de mão da tela de
personagens (`hero_select_online_sync.in_active_session`) e a tela de fim
de partida dele já nascia achando que a sala estava vazia
(`NetEndgame._peer_gone`) — daí o sintoma relatado pelo usuário: qualquer
um dos dois pedindo pra trocar de personagem levava SÓ o host pra tela de
seleção, com o cliente preso na partida com "O outro jogador desconectou".

Do lado do CLIENTE a resposta certa é "estou dentro de uma sala": a sala
tem no máximo 2 jogadores e ele só entra numa que já existe, então se ele
está dentro, o host está do outro lado.

─── E AS DUAS PASSAM ANTES PELA FUSION (2026-09-09) ───
`_fusion.in_room()` é a verdade; os dois campos acima são só trinco. Uma
sessão que morreu sem passar por stop() (partida abandonada, queda, app
que voltou do fundo) deixava os trincos ligados, e aí o lobby chamava
_restore_open_room_ui() no _ready: nascia em "NA SALA" e DESABILITAVA
HOSPEDAR e ENTRAR. Clicar não fazia absolutamente nada — nem som saía,
porque botão desabilitado não dispara `pressed`.
```

<a id="send-order"></a>
## `send_order`

```
CLIENTE: manda uma ordem do "red" pro host resolver. Vai direto pro master
da sala (TARGET_MASTER) — o cliente nunca aprende o id do host por sinal
nenhum (só o host aprende o do cliente, via Fusion.player_joined), então
não dá pra mirar por id aqui como send_snapshot/start_match fazem.
```

<a id="send-pause-state"></a>
## `send_pause_state`

```
Avisa o OUTRO lado que o menu de opções abriu/fechou aqui (ver
options_screen.gd). Qualquer um dos dois pode chamar — HOST manda por
broadcast (só tem um cliente na sala, igual send_snapshot), CLIENTE manda
pro master (igual send_order). É "reliable": ao contrário do retrato, esta
mensagem é rara e não pode se perder — sem ela o outro lado nunca aprende
que a pausa acabou e o aviso "O OUTRO JOGADOR PAUSOU" ficaria preso na tela.
```

<a id="bloco-14"></a>
## `bloco-14`

```
Log do lado de QUEM RECEBE — é a peça que faltava pra fechar o caso "o
cliente pausa e o host não para" com prova em vez de leitura de código
(ver bloco-10). Se esta linha aparecer no console do host no
instante em que o cliente aperta ESC, a mensagem chegou e o problema é
do gate; se ela só aparecer (duas vezes seguidas, true e false) quando o
cliente FECHA o menu, é a rede do cliente que estava congelada junto
com a árvore.
```

<a id="send-music"></a>
## `send_music`

```
HOST: avisa o cliente qual música está tocando agora (contexto + posição na
playlist). Reliable: é raro (uma vez por música, alguns minutos) e perder
uma deixaria os dois lados em trilhas diferentes até a próxima troca.
No-op no cliente e fora de partida online.
```

<a id="send-endgame"></a>
## `send_endgame`

```
Manda a escolha de fim de partida pro OUTRO lado. Vale nos dois sentidos
(host por broadcast, cliente pro master — mesmo par de caminhos de
send_pause_state). Reliable: é uma decisão única e perdê-la deixaria o
outro jogador esperando pra sempre numa tela que não responde.
```

<a id="bloco-17"></a>
## `bloco-17`

```
TRINCO do "ready" pós-partida (2026-09-05). O aviso de que o outro lado
já escolheu o personagem chega por RPC a qualquer instante — inclusive
no punhado de frames em que ESTE lado ainda está trocando da partida pra
tela de personagens, com o ouvinte (hero_select_online_sync) ainda não
criado. Um sinal sem ouvinte se perde em silêncio, e aí os DOIS ficam
esperando pra sempre: cada um achando que o outro não escolheu. Como o
NetManager é autoload e sobrevive à troca de cena, ele guarda o recado
aqui e a tela lê ao nascer (ver in_active_session/_peer_ready lá).
```

<a id="send-client-hero"></a>
## `send_client_hero`

```
CLIENTE: diz ao host qual herói (e qual golpe de ultimate dele) escolheu.
Reliable e mandado assim que a conexão fecha — o host precisa disso ANTES
de apertar COMEÇAR, porque é ele quem monta o payload da partida (ver
MatchConfig.net_payload).
```

<a id="bloco-19"></a>
## `bloco-19`

```
Mesmo trinco do "ready" logo acima, e pelo mesmo motivo: no recomeço
pós-partida o convidado manda o herói junto com o "escolhi", e isso pode
chegar enquanto o host ainda está trocando de cena. Perder este recado
não trava nada, mas faz o host montar a partida contra um herói
SORTEADO em vez do que o convidado escolheu (ver
hero_select_online_sync._start_if_both_ready).
```

<a id="send-client-profile"></a>
## `send_client_profile`

```
CLIENTE: diz ao host em que pé está a metaprogressão dele. Hoje é só uma
pergunta (o evento da abertura já destravou deste lado?); se um dia forem
mais, entram aqui em vez de virar RPCs novas.

Reliable e mandado junto com o herói, assim que a conexão fecha: o host
precisa da resposta ANTES de apertar COMEÇAR, porque ela decide o payload da
partida. Cliente de build antiga simplesmente não manda nada, e o host cai
no padrão otimista (ver lobby_screen.guest_events_unlocked).
```

<a id="encode"></a>
## `_send` / `_on_frame` (quadros do jogo)

```
Formato do quadro (2026-09-22, relay WebSocket):

  sai:   [alvo][flag][var_to_bytes([tipo, args])]
  chega: [remetente][flag][var_to_bytes([tipo, args])]

`alvo` e `remetente` são do RelayConnection (byte 0; o relay troca um pelo
outro). `flag` 1 = corpo em gzip. `tipo` é uma das MSG_* do NetManager, e
`args` é a lista de argumentos que antes viajava como argumentos do RPC.

var_to_bytes (não JSON) porque o retrato tem Vector2/Vector2i/Color
(blue_cell, posição de tropa...) — JSON não sabe desses tipos e virava
String errada. Binário direto, sem base64: o WebSocket aceita quadro
binário, então o ~33% de gordura do base64 da época da Fusion sumiu.

GZIP só acima de `compress_over_bytes` (tuning): retrato e payload de
partida comprimem bem (muita chave repetida, muito número parecido); o ack
de retrato é um int e sai cru.

O canal é TCP: tudo chega, em ordem. Escrever mais rápido do que a linha
drena não perde nada — ATRASA (ver item 8 do checklist do online no
CLAUDE.md). Quem segura o host é o net_stream_pacer, como já era.

HISTÓRICO (Fusion, 2026-09-02): o RPC dela recusava Dictionary com mais de
4 níveis e serializava mal, por isso o retrato virava var_to_str + gzip +
base64 numa String. Nada disso é mais necessário.
```

<a id="was-remote"></a>
## `was_remote`

```
No CLIENTE, `remote_peer_id` é sempre 0 (ver has_remote_peer()), então a
comparação por id respondia false e o convidado NUNCA recebia
`disconnected` — o host podia sumir da sala que ele não ficava sabendo.
A sala tem no máximo 2 jogadores: pro convidado, qualquer um que sai É o
host.
```

<a id="host-hero-received"></a>
<a id="send-host-hero"></a>
## `send_host_hero` / `host_hero_received`

```
HOST -> CLIENTE (MSG_HOST_HERO = 18), 2026-09-24. Espelho do
send_client_hero, mas SÓ COSMÉTICO: alimenta o retrato do oponente na sala
de amigo (ver ui__lobby__lobby_layout.md#retratos-da-sala). A partida em si
continua usando o herói do host que vai no payload do COMEÇAR.

Quando sai: como RESPOSTA a todo client_hero que chega (o convidado anuncia
o dele ao conectar e ao trocar — a resposta chega sempre depois, então não
depende de ordem de tela), toda vez que o host troca de herói com alguém na
sala, e na volta pro lobby com a sala aberta (_restore_open_room_ui).
Build antiga do outro lado ignora o tipo desconhecido — o pior caso é o
retrato ficar em "?".
```

<a id="remote-hero-skin"></a>
## `remote-hero-skin` (2026-09-25)

Queixa: "as skins não aparecem um pro outro" (retratos da sala e tela VS). A
skin de herói era só local. Agora o id da skin equipada viaja como 3º campo de
MSG_CLIENT_HERO / MSG_HOST_HERO (build antiga manda 2 e cai na padrão) e em
`payload["host_skin"] = [herói, skin]` no COMEÇAR (cobre a ranqueada, onde o
host não manda MSG_HOST_HERO). Quem usa: retratos da sala
(`LobbyLayout.set_hero_portraits`) e `HeroSkinCatalog.apply_for_match`.
Espelho (mesmo herói dos dois lados): a arte é por herói, então vale a MINHA.
Skin de torre/núcleo/ultimate continua local.
