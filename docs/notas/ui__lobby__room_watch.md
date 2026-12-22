# ui/lobby/room_watch.gd

<a id="cabecalho"></a>
## `cabecalho`
A PLATEIA na tela da sala de amigo (2026-09-25).
- **Lista:** sala cheia ou em partida mostra ASSISTIR no lugar do 2/2 (LOTADA
  quando a plateia bateu o teto). Tocar entra na plateia; sala com senha pede
  a senha antes, igual ao convidado.
- **Quem joga** vê "ASSISTINDO: ANA, BIA +2" embaixo do nome da sala (até 3
  nomes). A linha nasce sob demanda dentro de `room_info`.
- **Quem assiste** vê o mesmo painel da sala com os dois jogadores (nome e
  herói da lista que o dono espalha), ASSISTINDO no lugar do código e nada
  clicável: sem PRONTO, EXPULSAR, COPIAR, EMOTE, MODIFICADORES, e os retratos
  não trocam herói nem cutucam: tocar num herói é TORCER por ele (o tick verde
  marca a escolha; tocar de novo larga). VOLTAR larga a sala.
- **Partida no ar:** quando a lista traz `m` (payload), quem assiste cai direto
  nela — tanto no começo (`MSG_MATCH_START`) quanto entrando no meio.

<a id="wants-watch"></a>
## `wants_watch`
Mora no `LobbyLayout` (a lista e a tela perguntam a mesma coisa): `playing` ou
`players >= max_players`. Sala com vaga e sem partida continua sendo ENTRAR.
