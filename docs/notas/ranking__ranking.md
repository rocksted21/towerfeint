# ranking.gd — RANKING online (LootLocker)

## cabecalho
Feito 2026-09-17. Pedido: ranking de VITÓRIAS em PONTOS (vitória soma, derrota
tira) mostrando V/D ao lado. Photon Fusion não guarda nada depois da sala e
itch.io não tem API de ranking, por isso LootLocker (plano grátis, login de
convidado, leaderboard pronto).

Arquivos:
- `scripts/ranking/ranking.gd` — autoload `Ranking` (pontos/V/D, save em `user://ranking.cfg`).
- `scripts/ranking/lootlocker_client.gd` — as chamadas REST.
- `scripts/ranking/ranking_tuning.gd` + `tuning/ranking_tuning.tres` — chave do jogo, pontos.
- `scripts/ui/ranking/ranking_screen.gd` + `scenes/ui/Ranking.tscn` — a tela (botão RANKING no ONLINE, debaixo das salas; VOLTAR volta pro ONLINE).
- `scripts/ui/ranking/ranking_result_line.gd` — "1025 PTS +25" na tela de fim.

**O NOME É A CONTA (2026-09-17, pedido do usuário):** por enquanto não há
cadastro nem loja. O nome do online em minúsculas (`PlayerProfile.account_key`)
é o login de convidado no LootLocker e a seção do save. "Lucian" = "LUCIAN".
Trocar de nome = outra conta. Quem digitar o nome de outro entra na conta dele:
aceito porque o teste é só entre amigos. Depois: Play Games (Android) e Game
Center (iPhone).

Conta só partida ONLINE fora da aula e da partida guiada (`Ranking.counts_this_match`).

## lootlocker
Configuração no painel do LootLocker:
1. Criar o jogo; copiar a Game API key pra `game_key` no `.tres`.
2. Plataforma **Guest Login** ligada.
3. Leaderboard tipo **Player**, key `ranking_pontos`, ordem decrescente,
   **Overwrite score on submit** LIGADO (pontos descem) e **metadata** LIGADO
   (V/D viaja no metadata como "V-D").
4. No mesmo leaderboard, **Game API writes** LIGADO. Desligado, o `submit`
   volta 400 "not allowed to write from client" e ninguém entra na lista
   (achado em 2026-09-23). Vale pra Stage (`dev_`) E pra Live, cada um tem o seu.

`game_key` vazio = ranking desligado; tudo continua funcionando só no aparelho.

## fuga
`begin_match()` (em `net_match.setup`) marca `match_open` no save. Se o app
morrer antes da tela de fim, o próximo boot conta DERROTA. Quem fica na partida
já ganha pela desistência por queda (`NetSurrender`, motivo "lost").

## limites conhecidos
O próprio aparelho calcula e envia os pontos: dá pra trapacear editando o
save/requests. Resolver exige o servidor validar o resultado (Server API do
LootLocker ou função própria). Ficou pra depois.

## tela
Linha do jogador fixa no topo (dados locais, atualiza em `Ranking.changed`),
lista do topo embaixo (`top_count` nomes). Sem rede: "SEM REDE"; sem chave:
"RANKING OFFLINE".

<a id="piso"></a>
## `piso`

```
O PISO DA FAIXA (2026-09-20). Cada faixa tem um número onde ela começa, e
perder nunca leva pra baixo dele: chegou em OURO (900), não volta pra FERRO.

É a peça mais importante da escada inteira, e não é sobre justiça — é sobre
o jogador continuar jogando. Sem piso, quem perde duas seguidas para de jogar
pra não perder o que já tem, que é o pior resultado possível numa fila com
pouca gente. Clash Royale faz isso com os degraus dourados; LoL, com o piso
de tier.

Vale só pra DERROTA. Ganhar continua livre pra cima.
```

<a id="forca-do-rival"></a>
## `forca-do-rival`

```
QUANTO A PARTIDA VALE depende de contra quem ela foi. Os dois lados mandam os
próprios pontos ao parear (NetManager.send_ranked_profile) e cada um guarda os
do outro em `rival_points`.

ajuste = (pontos_do_rival - meus_pontos) / strength_step, limitado a
strength_max pros dois lados. Vitória vale win_points + ajuste; derrota custa
loss_points - ajuste. Ou seja: ganhar de quem está muito acima paga mais, e
perder pra ele dói menos.

`rival_points` = -1 significa "não chegou" (partida antiga, pacote perdido,
sala de amigo) e aí a partida vale o valor seco. -1 e não 0 porque ZERO é
pontuação válida: é onde todo mundo começa.

Isto é o que permite a fila NÃO filtrar por elo sem virar injustiça — ver
docs/notas/net__matchmaking.md#faixa.
```

<a id="top-online"></a>
## `top-online`

```
2026-09-22, print dele na tela RANKING: "pq quando clico em ranking aparece
ali SEM REDE?".

A tela só sabia que a lista tinha voltado VAZIA, e vazio tinha três causas
diferentes com a mesma frase:

  1. conta sem rede ligada        -> "RANKING OFFLINE" (essa já existia)
  2. login ou HTTP falhou          -> SEM REDE, e a frase está certa
  3. o servidor respondeu OK com a lista vazia, porque NINGUÉM pontuou ainda

O caso 3 é o normal numa temporada recém-aberta — e era o do print: conta
nova, 0V 0D, ninguém tinha terminado uma ranqueada. A frase acusava a
internet por um ranking que estava só vazio.

`Ranking.top_online` agora marca se a busca chegou a falar com o servidor
(fica false quando cai no fallback do `request_top`), e RankingEmptyText
escolhe a frase. O caso 3 virou "SEJA O PRIMEIRO".
```
