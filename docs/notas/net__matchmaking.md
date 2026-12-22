# Notas de `scripts/net/matchmaking.gd` e `tuning/ranked_tuning.tres`

Nasceu em 2026-09-20. Plano completo em `docs/PLANO_ranqueada.md`.

<a id="cabecalho"></a>
## `cabecalho`

```
A FILA. O jogador aperta RANQUEADA e este autoload acha outro jogador que
também está procurando. Ele não sabe o que é herói, mapa ou ponto: entrega
"achei, e você é o host" e sai de cena. Quem monta a partida é
scripts/ui/ranked/ranked_screen.gd.

Enquanto NÃO está procurando, a fila fica desligada dos sinais do NetManager
de propósito: fora dela quem responde a hosting_started/peer_joined é a sala
de amigo, e os dois respondendo junto brigariam pela mesma partida.
```

<a id="fila-no-servidor"></a>
## `fila-no-servidor` (2026-09-23 — substitui o balcão abaixo)

Primeiro teste real da ranqueada (2026-09-23): 1ª partida pareou, a 2ª nunca.
Os balcões fixos `rkq_0..7` tinham dois furos: (1) quem falhava o `rkq_0` por
prazo (4 s, curto pra celular) pulava pro `rkq_1` e ficava esperando lá pra
sempre, enquanto o outro esperava no 0; (2) depois da partida os dois
continuavam DENTRO do `rkq_0` — quem voltava pra fila entrava na sala de quem
estava na tela de fim. Na tela: "SEM CONEXAO"/"CONECTANDO" piscando e depois
"NA SALA" sozinho.

Agora quem junta é o objeto `Queue` do relay (`WS /queue`): o mais antigo
vivo (ping a cada `queue_ping_seconds`, 15 s sem ping = fora) recebe
`role:"host"`, quem chegou `role:"client"`, e os dois ganham uma sala NOVA
`rk_<aleatório>` (host `create`, cliente `join`). Sala não fechou em
`pair_timeout_seconds` → os dois voltam pra fila. APK velho (balcão) e novo
(fila) NÃO se encontram.

Junto: quem tem a PRÓPRIA conexão caída perde por W.O. (`NetManager.local_link_lost`)
— antes o `peer_left` sintético da queda local dava vitória a quem caiu.

<a id="balcao"></a>
## `balcao` (HISTÓRICO — saiu em 2026-09-23)

```
O BALCÃO. Em vez de listar salas e escolher (quem espera dentro de uma sala
não acompanha a vitrine, então ficaria cego), todo mundo vai pro MESMO ponto
de encontro: `rkq_0`, via RelayConnection.queue_room ("queue" no relay =
entra se existir, cria se não existir).

Quem chega primeiro CRIA a sala e fica de pé esperando. Quem chega depois
ENTRA. O relay decide quem foi primeiro (o objeto da sala processa uma
mensagem por vez), então dois jogadores apertando PROCURAR no mesmo milésimo
nunca abrem duas salas — não existe empate pra desempatar.

Os balcões 1, 2, 3... só entram em cena quando o 0 está cheio (dupla já
formada lá dentro): a tentativa falha por sala cheia e a fila pula pro
próximo. Ou seja, quem espera está SEMPRE no balcão mais baixo livre, que é
exatamente onde o próximo a chegar vai procurar primeiro.

Tentativa de balcão que não responde em `slot_timeout_seconds` também pula.
```

<a id="faixa"></a>
## `faixa`

```
FILTRAR POR PONTOS ESTÁ DESLIGADO (skill_buckets_enabled = false) e isso é
decisão, não esquecimento.

Com um punhado de jogadores online, exigir que o rival esteja na mesma faixa
de pontos é o mesmo que desligar a fila: cada um espera sozinho no seu balcão
e ninguém joga. "Match ruim agora ganha de match perfeito nunca".

Os pontos e as faixas continuam existindo pro jogador (é o ranking); o que
está desligado é só o filtro do PAREAMENTO. Ligar quando houver gente —
os knobs de janela já estão no .tres.
```

<a id="ranked"></a>
## `ranked`

```
`MatchConfig.ranked` é o que separa as duas escadas. Só partida que saiu da
FILA pontua; sala de amigo é sempre false, e é isso que impede dois
combinados de inflarem o ranking um do outro (foi o problema que deu origem a
tudo isto).

A bandeira viaja no net_payload como "rk": o host carimba, o cliente recebe.
Ela NÃO é decidida em cada aparelho — se fosse, bastava mentir de um lado.

Ranqueada é sempre a MESMA partida: sem aula, sem partida simplificada e sem
handicap de veterano. Se cada uma pudesse ter regra diferente, os pontos não
comparariam nada.

SEM EVENTO por enquanto (2026-09-20) — decisão dele, não esquecimento: o
funcionamento dos eventos ainda não está fechado, e ranqueada não é lugar de
regra em dúvida. Variante de torre continua valendo.
```

<a id="rede-fora"></a>
## `rede-fora` (a linha de estado da rede na tela)

```
A tela da RANQUEADA mostra NetManager.connection_label() embaixo do
relógio, porque no celular não há console. O que cada palavra quer dizer
(RelayConnection.status_label):

  SEM CONEXAO   — ocioso, nenhum socket aberto (ainda não tentou nada)
  CONECTANDO    — abrindo o WebSocket até o relay
  ENTRANDO      — socket aberto, esperando o relay confirmar a sala
  NA SALA       — dentro da sala
  ERRO DE REDE  — a última tentativa falhou (sem internet / relay fora)
  REDE FORA     — o RelayConnection nem existe (não deve acontecer mais;
                  na época da Fusion era "a extensão não carregou")

Cuidado: "SALA ABERTA" e o código da sala aparecem ANTES de qualquer
resposta da rede — não provam conexão nenhuma. Quem prova é esta linha.
```
