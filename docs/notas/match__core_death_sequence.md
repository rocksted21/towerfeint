# Notas de `scripts/match/core_death_sequence.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
core_death_sequence.gd — a MORTE DO NÚCLEO: o intervalo entre o golpe que
zera a vida e a tela de fim de partida.

Pedido do usuário 2026-09-04: "quando bate zero no núcleo, instantaneamente
aparece a tela de gameover perguntando se quer rejogar". O pulso de dano do
núcleo (game._pulse_core + CoreHitVignette, de 2026-08-26) SEMPRE existiu e
funciona em todo golpe do meio da partida — mas no golpe final ninguém
nunca viu, porque _show_game_over_screen subia no MESMO frame e o painel
cobria a tela antes do primeiro quadro do pulso.

Agora esse mesmo golpe abre uma sequência curta: estouros crescendo em cima
do núcleo morto, o pulso reaplicado pra vinheta ficar acesa, e o painel
depois de `panel_delay`. Nada de novo foi inventado pra isso — os estouros
são a cena de explosão do Diabrete (IMP_DEATH_BLAST_SCENE, que já se
autodestrói sozinha, ver imp_burst.gd) e a vinheta é a que já estava lá.

─── POR QUE NÃO MEXE EM Engine.time_scale ───
Um "slow motion" seria o instinto aqui, e é justamente o que NÃO dá: com
time_scale em 0 a Photon Fusion para de bombear e o online trava (história
inteira em arcane_feint_match.gd, ver os comentários de freeze_until_ms).
Não precisa: quem chama já colocou `game.game_over = true`, e isso sozinho
barra o _process da partida — o mundo congela de graça, sem tocar no relógio
do motor. Por isso a espera usa um SceneTreeTimer com ignore_time_scale.

─── OS DOIS CHAMADORES ───
troop_movement._move_troops (host/solo, o golpe de verdade) e
net_match.apply_snapshot (o cliente online, que não simula nada e só vê
game_over virar true no retrato). Passar pelos dois é o que faz os dois
lados verem a mesma morte — antes o cliente pulava direto pro painel.
O fim por TEMPO ESGOTADO não explode nada: no host ele nem chama esta
função (match_time_limit vai direto ao painel), e no cliente — que só vê
`game_over` virar true, sem saber a causa — a checagem `core_died` logo
abaixo faz o mesmo desvio.
```

<a id="core-died"></a>
## `core_died`

```
NENHUM núcleo zerado = a partida acabou por TEMPO, não por golpe (ver
match_time_limit). Nada pra explodir: o painel sobe na hora.

BUG que esta checagem corrige (2026-09-04, achado ao revisar o online):
no HOST o fim por tempo nem passa por aqui (match_time_limit chama
_show_game_over_screen direto), mas o CLIENTE não sabe COMO acabou — ele
só vê `game_over` virar true no retrato e chamava a sequência sempre.
Resultado: vitória por tempo explodia um núcleo intacto na tela dele e
não na do host. Não precisou de campo novo na rede — blue_core/red_core
já viajam, e "algum deles chegou a zero" é a própria definição.
```

<a id="core-world-position"></a>
## `_core_world_position`

```
Onde o núcleo morto fica no mundo. Não existe nó "núcleo" no jogo — a vida
de cada time é um número, e a "linha de chegada" é a borda do tabuleiro (ver
troop_movement._score_goal_x: azul pontua em x >= COLS, vermelho em x < 0).
Então a explosão nasce na altura do meio dessa borda, que é exatamente onde
o jogador viu a tropa entrar.
```
