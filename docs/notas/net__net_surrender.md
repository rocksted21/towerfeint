# Notas de `scripts/net/net_surrender.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
(sem class_name de propósito, igual net_pause_guard/net_stream_debug: quem
usa faz preload — ver os consumidores em net_match.gd, options_screen.gd e
MatchUI.gd.)
net_surrender.gd — DESISTIR de uma partida online.

─── O PROBLEMA QUE ISTO RESOLVE (pedido do usuário 2026-09-04) ───
O VOLTAR do menu de pausa (scripts/ui/options_screen.gd) era uma troca de
cena seca: quem apertava caía na tela de personagens e o outro lado ficava
jogando sozinho, sem tela de fim, sem aviso, sem nada — e a sala ainda era
derrubada no caminho (arcane_feint_match._exit_tree), o que deixava a tela
de ONLINE cinza e sem conseguir hospedar de novo.

Palavras do usuário: "o que deveria acontecer era aparecer a tela de game
over, aparecer o player q quis ir pra tela de seleção de personagens com
Perdedor, o herói [do outro] vai dançar ali". Ou seja: sair no meio de uma
partida online NÃO é desconectar, é DESISTIR. A sala continua viva, os dois
veem o mesmo fim de partida, e o fluxo normal de pós-partida toma conta
(4s de dança → tela de personagens → nova partida; ver net_endgame.gd e
hero_select_online_sync.gd). Só o VOLTAR da tela de personagens derruba a
sala de verdade.

─── COMO ───
Desistir = zerar o PRÓPRIO núcleo. Nenhum caminho novo de fim de partida
foi inventado: o mesmo funil de sempre (game_over + CoreDeathSequence +
MatchUI._show_game_over_screen) roda inteiro, com hino do vencedor,
metaprogressão e o herói campeão dançando de graça. E como blue_core/
red_core/game_over já viajam no retrato do host (ver net_match.build_
snapshot), o cliente vê exatamente o mesmo fim sem precisar de mensagem
nova nenhuma.

Autoridade é do HOST, igual todo o resto da simulação:
  • host desiste  → aplica aqui mesmo (blue).
  • cliente desiste → manda {"action": "surrender"} pelo canal de ordens e
    o host aplica (red). O cliente não mexe em nada sozinho: ele só fecha o
    menu e espera o retrato chegar com game_over.
```

<a id="apply"></a>
## `apply`

```
HOST: `team` ("blue"/"red") jogou a toalha. Zera o núcleo dele e deixa o
funil normal de fim de partida fazer o resto.
`reason` só muda a FRASE do subtítulo: "quit" = apertou VOLTAR (desistiu de
propósito), "lost" = a conexão dele sumiu (ver NetMatch._on_peer_left). Não
viaja no retrato — no caso "lost" não há mais ninguém do outro lado pra
receber, e cada máquina escreve o próprio.
```
