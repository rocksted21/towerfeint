# Notas de `scripts/ui/victory_anthem.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
victory_anthem.gd — o HINO DO VENCEDOR na tela de fim de partida (pedido do
usuário 2026-09-04: "seria legal um efeito quando um player perde... o
Player vencedor toca o hino dele — dar um motivo a mais ao hino além do
emote").

Reaproveita INTEIRO o encanamento que o ritual de hino já usa (ver
scripts/heroes/hero_anthem_system.gd): HeroAnthems.track_for resolve a
faixa do herói e MusicManager.play_hero_anthem toma a trilha e TRAVA
(`_anthem_locked`) — o que aqui é exatamente o que se quer, porque a
partida acabou e ninguém mais vai trocar de música até a próxima
(play_match_start solta o cadeado, ver music_manager.gd).

Herói de cada lado: MatchConfig.player_hero é o AZUL e ai_hero é o
VERMELHO nos dois aparelhos do online (os dois campos viajam no
net_payload, ver MatchConfig.apply_net_payload) — então `blue_won` basta
pra achar QUEM é o campeão. Já a VARIANTE do hino não viaja; ver a conta
do índice abaixo.

EMPATE não toca hino nenhum: não há campeão pra cantar.
`local_team` é o time de QUEM ESTÁ OLHANDO esta tela (game._local_build_team).
```

<a id="winner-team"></a>
## `winner_team`

```
ÍNDICE do hino (qual das tomadas gravadas do herói toca). Só existe UM
valor local — MatchConfig.player_anthem_index, a escolha de quem está
neste aparelho — e ele NÃO viaja pela rede (ver MatchConfig.net_payload:
só player_hero/ai_hero viajam).

Por isso a variante escolhida vale APENAS quando o campeão é o herói de
quem está olhando. BUG que isso corrige (2026-09-04): antes a conta era
"índice do jogador se o AZUL venceu", e no CLIENTE online (que joga de
vermelho) isso aplicava a escolha DELE no herói do HOST — variante
errada, e podendo nem existir naquele herói.

Efeito colateral aceito: quando o vermelho vence, os dois aparelhos
tocam takes diferentes do MESMO herói (o vencedor ouve a dele, o
perdedor ouve a 0). Cada um ouve a versão que é sua; consertar de
verdade exige mandar o índice no payload, o que não vale um campo novo
de rede por enquanto.
```
