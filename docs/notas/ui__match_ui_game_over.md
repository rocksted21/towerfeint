# Notas de `scripts/ui/match_ui_game_over.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="show-game-over-screen"></a>
## `_show_game_over_screen`

```
Tela de fim de partida (núcleo destruído, ver troop_movement._move_troops) —
antes disto a partida só marcava game_over=true e parava (_process devolve
cedo), sem NADA na tela além do texto de status já discreto do HUD: o
jogador ficava olhando um tabuleiro congelado sem saber o que fazer (bug
2026-08-21). Um véu + painel central, mesmo padrão visual dos outros
popups da partida (ver ContestPanel/TowerMenu em MatchHUD.tscn), com
"Jogar Novamente" (mesmos heróis, ver MatchConfig.player_hero/ai_hero) e
"Menu Principal" (volta pro Title.tscn).
`is_draw` (2026-09-01): a partida passou a poder acabar EMPATADA, quando o
teto de tempo estoura com os dois núcleos na mesma vida (ver
scripts/match/match_time_limit.gd). Até então o único fim possível era um
núcleo zerado, e um booleano de "quem venceu" dava conta. Com empate,
`blue_won` é ignorado — daí o parâmetro extra em vez de um terceiro estado
no mesmo bool.
```

<a id="bloco-2"></a>
## `bloco-2`

```
HINO DO VENCEDOR (ver victory_anthem.gd). Aqui em cima, junto com o
nascimento da tela: o `return` do guard acima garante que a tela (e
portanto a música) só dispara uma vez, e os dois finais possíveis
(núcleo zerado e tempo esgotado) desembocam neste mesmo funil.
```

<a id="center"></a>
## `center`

```
CenterContainer centraliza sozinho, sem precisar esperar um frame de
layout pra medir o tamanho do painel (só Containers de verdade fazem
isso — Panel puro com PRESET_CENTER precisaria de um await pra
reposicionar depois, e isto roda no meio de _process/_move_troops).
```

<a id="champion"></a>
## `champion`

```
O CAMPEÃO comemorando, no topo do painel (2026-09-04, ver
scripts/ui/victory_hero_stage.gd): a pose de vitória do herói vencedor
tocando em loop enquanto o hino DELE toma a trilha (VictoryAnthemScript,
disparado lá em cima junto com o nascimento da tela). Devolve null no
empate e pra herói sem arte própria — aí a tela fica igual era antes.
```

<a id="surrender-line"></a>
## `surrender_line`

```
O placar entra no subtítulo quando a partida acaba por TEMPO: sem ele o
jogador lê "VITÓRIA AZUL" sem saber por quanto, e no empate a tela não
explicaria nada. Fim por núcleo zerado continua com a frase de sempre.
DESISTÊNCIA (online, ver scripts/net/net_surrender.gd) vem antes das duas
frases de sempre: o núcleo de quem desistiu É zerado (é assim que a
desistência reaproveita o funil inteiro de fim de partida), então sem
este desvio a tela diria "Núcleo destruído" pros dois lados, sem contar
a quem ninguém derrubou nada.
```

<a id="local-won"></a>
## `local_won`

```
METAPROGRESSÃO (2026-09-02): este é o ÚNICO funil por onde toda partida
passa — fim por núcleo zerado (troop_movement) e fim por tempo esgotado
(match_time_limit) desembocam os dois aqui, e o `return` lá em cima
garante que a tela nasce uma vez só, então o registro também acontece
uma vez só. Registrar antes de montar o bloco: ele lê os números já
atualizados. O que fica na tela mora em ProgressionResultPanel — MatchUI
só encaixa o Control no VBox que já existia.

CLIENTE ONLINE (2026-09-02): Progression.record_match_end/
ProgressionResultPanel.build recebem "blue_won" mas TRATAM como "EU
venci" (creditam MatchConfig.player_hero — sempre o herói local, correto
nos dois lados) — presunção que só bate se "eu" for sempre o azul, que é
verdade em solo/IA mas NÃO no cliente online (ele é o vermelho). Sem
esta troca, o cliente registraria vitória DELE quando o AZUL vencesse
(o contrário do que aconteceu) e NUNCA registraria quando ele mesmo
vencesse. `local_won` já nasce certo dos dois lados: em solo,
_local_build_team() é sempre "blue" e local_won == blue_won, nada muda.
```

<a id="bloco-7"></a>
## `bloco-7`

```
ONLINE: os botões são outros e têm regra própria (revanche em comum
acordo, troca de personagem que arrasta os dois, saída que derruba a
sala) — ver scripts/net/net_endgame.gd. "Jogar Novamente" do jeito
offline (recarregar a cena só deste lado) seria errado aqui: cada lado
começaria uma partida diferente, sem o outro.
```
