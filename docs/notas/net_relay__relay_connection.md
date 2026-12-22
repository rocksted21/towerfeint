# Notas de `scripts/net_relay/relay_connection.gd` e `relay/` (o servidor)

Nasceu em 2026-09-22, no lugar de `scripts/net_fusion/fusion_connection.gd`
(Photon Fusion). No `.gd` ficou uma linha de resumo e um ponteiro
`## ver ...#ancora`; aqui está o texto COMPLETO.

<a id="cabecalho"></a>
## `cabecalho`

```
RelayConnection — a única camada que fala com o RELAY. Não sabe nada de
herói/mapa/partida; só resolve "entrar numa sala com esse código, saber
quem é o master, saber quando o outro entrou/saiu, repassar quadros".

POR QUE EXISTE (2026-09-22): a Photon Fusion pro Godot era um plugin
compilado (GDExtension) e os binários de Android arm64 do pacote preview
vinham VAZIOS — o online só rodava em desktop, num jogo de celular. O
WebSocketPeer é do próprio Godot: roda igual em Android, iOS, web e
desktop, sem plugin. O relay do outro lado é nosso (relay/ na raiz do
repositório): um Worker do Cloudflare com Durable Objects — UMA SALA = UM
OBJETO, então cada partida roda isolada e o número de salas simultâneas
não tem teto prático. Vitrine (lista pública) é um segundo objeto, único.

O QUE O RELAY FAZ E NÃO FAZ: repassa quadro binário de um jogador pros
outros da sala (alvo: todos ou só o master) e mantém a vitrine. Não lê o
conteúdo do quadro, não simula nada, não guarda nada depois que a sala
esvazia. Quem manda na partida continua sendo o host (ver NetManager).

FLUXO DE ENTRADA: abre wss://<relay_host>/room/<codigo>; a 1ª mensagem é
o "hello" com o modo:
  create = só cria (erro `exists` se já tem gente)  -> host()
  join   = só entra (`not_found`, `full`)            -> join()
  queue  = balcão da fila: entra se existir, cria se não -> enter_queue()
O relay responde {"t":"joined", me, master, peers, created} — `created`
decide connected_as_host vs connected_as_client. Depois disso chegam
peer_joined/peer_left em JSON e os quadros do jogo em binário.

"NÃO ACHEI" NÃO É DERROTA enquanto a janela de tentativa está aberta: o
host pode estar criando a sala neste segundo. O socket é reaberto a cada
join_retry_seconds até join_timeout_seconds (tuning). `full`, `exists` e
`bad` são derrota na hora — é o que faz a fila ranqueada pular de balcão.

ID DOS JOGADORES: o master é o 1 (criador); os outros recebem 2, 3... na
ordem de chegada. Se o master sai e sobra gente, o menor id vira master e
todo mundo fica sabendo pelo peer_left. Numa sala de 2 isso não importa
(pro jogo, o outro sair = partida acabou), mas é o que deixa a sala de 4
(2x2) pronta do lado do relay.

MINHA CONEXÃO CAIU no meio da sala: pro jogo é o mesmo que o outro ter
saído — sai um peer_left por jogador, e o NetManager emite `disconnected`.

VITRINE: GET https://<relay_host>/rooms, pedida de room_list_poll_seconds
em room_list_poll_seconds enquanto a tela do lobby estiver interessada
(refresh_room_list() abre uma janela de room_list_poll_window_seconds).
Só quando NÃO estou em sala (dentro dela a vitrine não interessa). Salas
cheias e balcões da fila (mm=1) nunca aparecem.

SINAL DE VIDA: {"t":"ping"} a cada ping_seconds; o relay registra a última
atividade do jogador e responde pong. Após 75s sem ping, o alarme da sala
remove a conexão e atualiza a vitrine. Isso também cobre sockets mortos que
ficariam presos pela auto-resposta antiga.

PAUSA E TEMPO PARADO: o socket é pesquisado em _process; NetManager está em
PROCESS_MODE_ALWAYS e este nó herda. `Engine.time_scale = 0` não para o
_process (só zera o delta), e o poll não depende de delta — a rede não
morre mais com o tempo parado, ao contrário da Fusion.
```

<a id="tuning"></a>
## `tuning` (`tuning/net_relay_tuning.tres`)

```
relay_host                 endereço do Worker, sem esquema
join_timeout_seconds       quanto o ENTRAR insiste (10s)
join_retry_seconds         intervalo entre tentativas (1,5s)
room_list_poll_seconds     cadência da vitrine (3s)
room_list_poll_window_seconds  por quanto tempo a vitrine se renova sozinha
                           depois do último refresh_room_list() (90s)
ping_seconds               sinal de vida do socket (20s)
compress_over_bytes        quadro maior que isto sai em gzip (160)
buffer_bytes               buffers do WebSocketPeer (1 MB; o padrão de 64 KB
                           é apertado pra um keyframe do tabuleiro)
```

<a id="servidor"></a>
## `servidor` (relay/ na raiz do repositório)

```
relay/src/index.js   Worker + classes Room (sala) e Lobby (vitrine)
relay/wrangler.toml  nome do Worker, bindings dos Durable Objects
relay/package.json   `npm run login` (uma vez), `npm run deploy`, `npm run dev`

Teste local: `npm run dev` sobe em http://127.0.0.1:8787; um script Node
que cria sala, entra, troca quadro, lista e sai passou em 19 casos em
2026-09-22 (ver a memória do projeto).

CUSTO: cada ping agora acorda o objeto uma vez a cada 20s por jogador
(3 mensagens/minuto/conexão; ~2,1 requisições faturáveis por partida de 7 min
com dois jogadores, pela fração de 1/20 por mensagem). O plano grátis do
Cloudflare = 100 mil requisições/dia + 13 mil GB-s de objeto/dia. Mensagem que
chega num socket hibernável conta 1/20 de
requisição; a 30 mensagens/s por partida (15 retratos + 15 acks) dá
~630 requisições por partida de 7 min — uns 150 partidas/dia de graça, ou
~29 horas de partida/dia pelo teto de duração. Pra lançar de verdade, o
plano Workers Paid (US$ 5/mês) inclui 1 milhão de requisições e 400 mil
GB-s; acima disso é US$ 0,15 por milhão.
```
