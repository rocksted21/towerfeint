# Notas de `scripts/ui/lobby_screen.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
Tela Online — hospedar (mostra um código de 4 dígitos pro amigo digitar) ou
entrar com esse código. Quando os dois aparelhos estão na sala, o HOST
aperta COMEÇAR e os dois caem juntos na cena da partida, com o mesmo
herói/mapa/dificuldade (ver MatchConfig.net_payload / NetManager.start_match).

A sincronia da partida em si (tropas, torres, ouro) roda dentro de
arcane_feint_match.gd — o host simula, o celular desenha. A conexão em si
é via relay WebSocket próprio (ver scripts/net/NetManager.gd e
scripts/net_relay/relay_connection.gd) — cada dupla usa um código
diferente, então várias duplas jogam ao mesmo tempo sem se misturar.

─── PADRONIZAÇÃO DE LAYOUT 2026-09-03 ───
O DESENHO desta tela saiu daqui e virou scripts/ui/lobby/lobby_layout.gd —
pílulas, cartões e cabeçalho do UIKit, a mesma língua do título e do codex
(pedido do usuário; ver o cabeçalho de lá). Este arquivo ficou só com a
REDE: quem conecta com quem, o que já dá pra apertar e o que a partida leva.

Os nós de scenes/ui/Lobby.tscn (HostButton, JoinField, StatusLabel...) não
são mais usados: o painel inteiro da cena é dispensado no _ready e a
montagem em código entra no lugar — mesmo tratamento que title_screen.gd dá
aos botões do título, e pelo mesmo motivo (a cena é do usuário; o código não
a edita).

─── SALA COM JOGADOR NOVO ───
A partida simplificada (sem evento da abertura e sem escolha de variante —
ver MatchConfig.simplified_run) vale pra quem ainda não venceu nenhuma
partida. Numa sala vale o MENOR dos dois lados: basta um novato pra a
partida inteira rodar simplificada.

Cada lado manda o próprio estado assim que conecta
(NetManager.send_client_profile) e o HOST é quem junta as duas metades — é o
único que tem as duas. Quando os dois estão em pés diferentes, o VETERANO
(seja ele o host ou o convidado) recebe o aviso NOVO JOGADOR e responde; até
ele aceitar, o COMEÇAR fica travado. O novato não vê nada disso e não decide
nada — ele nem sabe que existe um evento pra faltar.

O convidado não tem como saber que o HOST é novato (ele só conhece o próprio
save), então o host manda a linha de estado da sala pra ele
(NetManager.send_room_note) — é o que faz o aviso aparecer também quando o
veterano é quem entrou na sala.
```

<a id="local-accepted"></a>
## `local_accepted`

```
EXCEÇÃO desta sala: eu disse NÃO na preferência da conta, mas topei ESTA
partida no aviso NOVO JOGADOR. Zera a cada jogador que entra — a exceção é
pra aquele jogador, não vira regra. A resposta permanente mora no save (ver
Progression.accepts_beginners).
```

<a id="bloco-3"></a>
## `bloco-3`

```
VOLTAMOS PRO LOBBY COM A SALA AINDA ABERTA. Acontece quando alguém
escolhe "Selecionar Personagem" na tela de fim de partida (ver
scripts/net/net_endgame.gd): os dois vão pra seleção de herói e caem
aqui de novo, ainda conectados. Os sinais de entrada
(hosting_started/connected_to_host/peer_joined) já dispararam lá atrás e
NÃO disparam de novo — sem esta restauração a tela nasceria como se
ninguém estivesse conectado: host sem o botão COMEÇAR e convidado sem
nenhuma pista de que a sala continua de pé, os dois presos.
```

<a id="bloco-4"></a>
## `bloco-4`

```
Reenvia a escolha de herói: voltando da tela de seleção com a sala
ainda aberta, `connected_to_host` NÃO dispara de novo (ver
_on_connected_to_host) — sem isto o host continuaria com o herói
antigo do convidado, e trocar de personagem não teria efeito nenhum.
```

<a id="refresh-room-gate"></a>
## `_refresh_room_gate`

```
─── O PORTÃO DO COMEÇAR ───
Junta as duas metades numa resposta só. Quem chama é sempre o HOST: ele é o
único lado que conhece os dois saves.

Três desfechos:
  os dois veteranos  -> partida completa, COMEÇAR livre;
  os dois novatos    -> partida simplificada, COMEÇAR livre (ninguém está
                        sendo arrastado pra lugar nenhum);
  um de cada         -> partida simplificada, e o COMEÇAR espera o VETERANO
                        aceitar — ele é quem perde alguma coisa.

`prefix` é a novidade que disparou a checagem (jogador entrou, herói
escolhido); o resto da linha conta sempre o mesmo.
```

<a id="i-accept"></a>
## `_i_accept`

```
A minha resposta pra ESTA sala. É só o que eu respondi no aviso NOVO
JOGADOR — a preferência da conta (o botão do rodapé) NÃO responde por mim.

2026-09-03: por um momento ela respondia ("quem deixou SIM não é
perguntado"), e o usuário mandou desfazer na hora — "agora você escondeu o
aviso!". Ele quer a janela na cara toda vez que um novato entra: quem aceita
está aceitando uma partida capada e um desconto de ouro, e isso não é coisa
pra acontecer em silêncio porque um interruptor ficou ligado semana passada.

O botão do rodapé continua sendo a resposta que vai valer no dia em que
existir PROCURAR SALA (numa fila não há a quem perguntar), e é o que o outro
lado lê pra saber se você é do tipo que topa — mas aqui, com a sala montada e
a pessoa na sua frente, quem decide é o aviso.
```

<a id="bloco-7"></a>
## `bloco-7`

```
Manda o herói QUE ESTE JOGADOR escolheu na tela de seleção. Sem isto o
herói vermelho era o sorteio aleatório do HOST
(MatchConfig.pick_random_ai_hero, feito em hero_select._on_play_pressed)
e a escolha do convidado ia pro lixo — ele entrava na partida jogando um
herói que não pediu. `player_hero` aqui ainda é a escolha dele: quem o
sobrescreve é apply_net_payload, que só roda quando a partida começa.
```

<a id="bloco-8"></a>
## `bloco-8`

```
A decisão é do host e viaja no payload (ver MatchConfig.run_full_systems):
as duas máquinas têm que montar a MESMA partida, e cada uma perguntando ao
próprio save daria respostas diferentes justamente na sala em que os dois
estão em pés diferentes.
```

<a id="voltar-em-camadas"></a>
## `voltar-em-camadas`

```
2026-09-22, logo depois da tela nova: "quando eu entro em sala de amigo e
clico em voltar, tá voltando pra tela inicial; faça voltar de onde eu
estava".

O VOLTAR do cabeçalho sempre fez a mesma coisa — stop + troca de cena pro
Title. Com a tela dividida em dois lados (ver ui__lobby__lobby_sections.md),
isso passou a pular duas camadas de uma vez: quem estava olhando salas era
jogado pra fora do online inteiro.

Agora ele desce UMA camada por vez:
  dentro de uma sala   -> larga a sala e fica na LISTA de salas
  lado da sala de amigo -> volta pro cartaz da FILA
  na fila               -> aí sim sai pro Title

Sair da sala (`_leave_room`) é o mesmo trabalho do `_on_disconnected` —
solta a rede, limpa o nome do outro e o código — mas SEM trocar de cena, e
já pedindo a lista de novo, que é a tela pra onde o jogador volta.
```

<a id="opponent-hero-id"></a>
## `opponent_hero_id`

```
2026-09-24. O herói do OUTRO lado, só pro retrato da direita. Não é o
MatchConfig.ai_hero: esse é do host e vale pra partida contra IA também;
este vive só enquanto a sala existe. Zera em _ready, peer_joined, peer_left,
disconnected e _leave_room — sempre junto com o nome do outro.

Na volta pro lobby com a sala aberta (_restore_open_room_ui), o host lê o
herói do convidado do trinco NetManager.post_match_peer_hero_id (o anúncio
pode ter chegado enquanto esta tela nem existia) e reenvia o dele.
```
