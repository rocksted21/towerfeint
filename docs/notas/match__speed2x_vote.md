# Notas de `scripts/match/speed2x_vote.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
O botão 2x — pedido do usuário em 2026-09-18: "tem vezes que tem só uma
tropa e ela está no meio da lane... e às vezes sem torre na lane... e tem
que ficar esperando, isso tá chato e perde tempo".

O jogo já tinha um atalho pra isso, mas só valia contra IA/PC (SpeedToggle,
1x/3x local via Engine.time_scale) — desligado em ONLINE de propósito
("sem ninguém pra desincronizar", ver git blame de MatchUI._make_ui). O
pedido novo é o mesmo botão, no mesmo lugar (canto superior direito, ao
lado simétrico da engrenagem/RightDock), mas valendo também ONLINE, com uma
condição: 2x só acontece se os DOIS jogadores concordarem — "para ser algo
consensual". Contra IA continua sem essa exigência, óbvio (não existe
"outro jogador" pra concordar).

REGRAS PEDIDAS PELO USUÁRIO
- Clicar acende o MEU voto na hora.
- A velocidade só sobe (2x) quando os dois lados estão acesos ao mesmo tempo.
- Clicar de novo SEMPRE volta ao normal, mesmo que só um dos dois tenha
  clicado (desligar é unilateral — nunca precisa dos dois pra desarmar).
- A intenção fica ligada entre viradas até algum jogador clicar novamente.
- A velocidade real continua valendo apenas durante o combate; a janela de
  decisão permanece em 1x.

DOIS BOTÕES, NÃO UM (2ª passada, mesmo dia — o usuário testou a 1ª versão,
que reaproveitava o SpeedToggle antigo pros dois papéis, e cobrou: "eu não
falei pra você fazer um botão NOVO do tamanho dos botões da dock? esse botão
3x é pra debug só... já move ele, coloca ele lá no rodapé"). Agora são dois
nós separados em `MatchHUD.tscn`:
  `Speed2x`      — o botão de verdade, 100x62 (tamanho de dock, mesmo molde
                   do `Action_Hold`/JUNTAR), no topo ao lado da RightDock.
  `SpeedToggle`  — o atalho antigo de dev (1x/3x, imediato, sem voto),
                   encolhido e mandado pro rodapé da tela.

COMO FUNCIONA
`Speed2xVote` guarda um `_want` por time (RefCounted, dono é `game`, mesmo
molde de `WaveHold`). `active()` é `want("blue") and want("red")`.

O clique no `Speed2x` (`MatchUI._toggle_game_speed_2x`) se comporta diferente
por modo:
  IA/PC     não existe "outro jogador" pra concordar — o clique liga os dois
            lados (`_want["blue"]` e `_want["red"]`) de uma vez.
  ONLINE    só mexe no MEU lado: no cliente manda a intenção por ordem
            (`NetMatch.client_send_speed2x_want`, mesmo padrão do
            JUNTAR/`hold_wave`) e o host escreve o estado de verdade
            (`NetMatch._on_order_received`, ação `speed2x_want`). O estado
            dos dois lados entra no retrato (`net_state()`/`load_net_state()`,
            mesmo par que `WaveHold`) — sem isso o cliente nunca saberia que
            o host também está pedindo 2x (ver item 1 do checklist ONLINE do
            CLAUDE.md).

O multiplicador de verdade e o texto do botão são recalculados TODO QUADRO
em `MatchUIHud._update_ui` (não só no clique), lendo
`speed2x_vote.active()`. A intenção sobrevive às viradas nos dois modos,
inclusive IA. Se os dois lados mantiverem o voto, o 2x volta a valer assim
que começar o próximo combate; basta um jogador clicar novamente para
desarmá-lo. O botão também pode ser clicado durante a janela de decisão para
cancelar ou preparar o voto para o próximo combate; o host aceita essa
intenção e a replica aos clientes. A janela permanece em 1x.

O `Speed2x` e o `SpeedToggle` (debug) mexem na MESMA variável
(`game.speed_multiplier`) e por isso o bloco de `_update_ui` só escreve nela
quando é ELE quem está no controle — ligado (`speed_active`) ou acabou de ser
desligado (`speed_multiplier == GAME_SPEED_2X`) — pra não pisar num 3x ligado
pelo atalho de debug.

O estado visual e a aplicação do multiplicador são separados: os votos
continuam registrados entre viradas, enquanto `speed_active := both_want_speed
and speed_can_use` mantém `Engine.time_scale` em 1x fora do combate.
```

<a id="game-speed-online"></a>
## `game-speed-online`

```
GAME_SPEED_2X = 2.0, não 3.0 (GAME_SPEED_FAST, que é só do modo IA).
Motivo: o multiplicador ONLINE também acelera Engine.time_scale nos DOIS
peers (host e cliente, os dois passam por MatchUIHud._update_ui todo
quadro) — é o que mantém a interpolação do cliente no mesmo ritmo do que o
host está de fato simulando. 3x nunca foi testado ao vivo em 2 máquinas
nessa condição; 2x foi o número pedido e é o ponto de partida mais seguro
pra essa primeira versão. Ver o bônus do checklist ONLINE do CLAUDE.md:
só `Engine.time_scale = 0` mata a Fusion — valores positivos como este são
seguros mesmo em partida online.
```

<a id="cliente-segue-o-host"></a>
## `cliente-segue-o-host` (2026-09-28)

```
BUG: no modo SÓ COMBATE o "é combate?" virou combat_phase.running(), mas o
CLIENTE nunca arma o CombatPhase (ver CombatPhase.can_force_end) — running()
era sempre false lá. Com os dois votos acesos, o HOST ia pra 2x e o cliente
ficava em 1x: o animation_clock do cliente ficava pra trás ~0,9 s por segundo
e o _sync_animation_clock (CLOCK_RESYNC_JUMP 0,75) dava um pulo a cada ~0,8 s.
No cliente isso aparecia como tropa andando TRAVADA/aos trancos.

Agora o host manda `speed2x_live` no retrato (o 2x que ele está aplicando de
fato) e, no cliente, MatchUIHud usa isso no lugar do in_combat local.
Não testado em duas máquinas.
```
