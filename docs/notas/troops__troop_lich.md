# Notas de `scripts/troops/troop_lich.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
troop_lich.gd — as magias do LICH (quebra de troop_abilities.gd,
2026-09-09). Míssil Arcano (anel de conjuração, a leva de tiros, o
impacto), o Grimório (o altar que aparece e some, os projéteis do livro),
o Pilar de Fogo (o feixe e a onda) e a Pira que fica queimando o chão.
```

<a id="lich-missile-ring-frame"></a>
## `LICH_MISSILE_RING_FRAME`

```
Frame do swing em que o anel (ExplosaoFogo, ver ExplosaoFogo.tscn) estoura
EM VOLTA DO PRÓPRIO LICH — só no Míssil Arcano, não no Grimório (ver
_resolve_pending_casts). Contado do mesmo jeito que
TROOP_ATTACK_IMPACT_FRAMES (começa em 1). Pedido do usuário 2026-08-22.
```

<a id="resolve-pending-lich-fires"></a>
## `_resolve_pending_lich_fires`

```
Golpe do Lich no 5º frame do swing (ver "lich_fire_at" acima).

2026-09-01, bug do usuário ("Especiais (todos)": "eles estão ameaçando
fazer uma kill e não faz... começou a gastar, TERMINA!!! os projéteis
pegam em área, atravessam... quando começar a cantar, casta, não
para!"). Até aqui, SEM inimigo dentro de `_nearest_enemy_in_attack_range`
bem no instante em que o cast termina, a função inteira desistia —
`continue` antes de chamar QUALQUER skill. Isso contradizia o próprio
design das duas skills que ficaram no rodízio (ver LICH_SKILL_ROTATION):
Míssil Arcano e Pilar de Fogo já são escritas pra SEMPRE sair, mesmo sem
ninguém no caminho ("sempre sai mesmo sem alvo", ver os comentários de
_fire_lich_missile_shot/_fire_lich_fire_pillar) — elas mesmas varrem a
lane inteira procurando quem acertar, não dependem do `enemy` que
recebem (parâmetro `_target` nem é lido). O Lich gastava os 1,1s+ de
canto inteiros, a barra de vida do alvo quase zerava, o alvo morria de
outro golpe ou saía do alcance no instante exato do disparo — e o feitiço
simplesmente não saía, o Lich "esquecia" e voltava a andar. Agora as duas
disparam SEMPRE; só o Grimório (fora do rodízio hoje, mas o código
continua vivo) e a Pira (nível 3) realmente PRECISAM de um alvo vivo pra
mirar, e são os únicos que ficam condicionados a `enemy_index >= 0`.
```

<a id="bloco-4"></a>
## `bloco-4`

```
Pira (nível 3, ver "pyre_level"/"pyre_duration" em troop_registry.gd):
independente da skill que o Lich soltar, ele planta uma fogueira no
chão em cima do alvo — queima quem passar por ali durante a duração.
Precisa de um alvo de verdade pra saber ONDE plantar; sem alvo, só
não planta (as skills abaixo saem do mesmo jeito).
```

<a id="bloco-5"></a>
## `bloco-5`

```
Som dedicado por skill (ver "MissilArcano"/"Grimorio"/"FirePillar"
em Tropas/Vampire/Especial, AudioManager.tscn) — não mais o
Ataque genérico, já que as 3 skills do Lich precisam soar
diferentes. Pedido do usuário 2026-08-22, 3ª skill somada
2026-08-27.
```

<a id="lich-missile-shot-count"></a>
## `LICH_MISSILE_SHOT_COUNT`

```
Tornado de Fogo do Lich — uma das 2 skills que ele alterna (ver
_resolve_pending_casts/_resolve_pending_lich_fires). Reescrito várias
vezes no mesmo dia (2026-08-27): virou "N tornados em linha reta,
sempre sai mesmo sem alvo" (era empurrão/congelamento de gelo do
Míssil Arcano antigo); depois PIERCING — atravessa a lane inteira
acertando e queimando TODO MUNDO no caminho (não só 1 alvo), com uma
explosão (ver _spawn_lich_cast_ring/LICH_CAST_RING_SCENE — o mesmo anel
de fogo reaproveitado, ExplosaoFogo) em cada acerto, no instante em que
o tornado cruza a posição de cada um (mesmo padrão de "hit_delay" do
feixe da 2ª skill, ver _fire_lich_fire_pillar); por fim (pedido do
usuário: "eu quero calma, 3 segundos ali soltando magia, 1 a cada
segundo, ele não anda até terminar de soltar os 3") virou 3 tornados
espaçados 1 SEGUNDO entre si (era quase instantâneo, 0.22s) — a trava
de movimento fica em "lich_busy_until" (ver troop_combat.gd), não
aqui. Viagem 4x mais lenta (pedido do usuário) — o tornado bem mais
devagar cruzando a lane. Sai do marcador "Tiro1" desenhado na cena (ver
_troop_marker_position), não do centro da célula.
```

<a id="fire-lich-missile-shot"></a>
## `_fire_lich_missile_shot`

```
Um dos 4 tornados — viaja reto por LICH_MISSILE_TRAVEL_GRIDS SEMPRE
(mesmo sem ninguém no caminho, pedido do usuário 2026-08-27: "deixa ele
fazendo o show dele") e faz PIERCING: todo inimigo na mesma lane que
esteja dentro do trajeto leva dano+queimadura+explosão no instante em
que o tornado, viajando reto, cruzaria a posição dele — não é mais "1
alvo só", é "atravessa e acerta o que estiver no caminho" (comparado
com o feixe da 2ª skill, que cruza a lane INTEIRA — aqui é só o trecho
curto que o tornado percorre).
```

<a id="bloco-8"></a>
## `bloco-8`

```
Captura o Dictionary do alvo DIRETO (não o índice) — mesmo bug já
documentado em _infernal_special_fire (vampire_tower.gd): se OUTRA
tropa morrer/se fundir enquanto este hit_delay espera, game.troops é
reconstruído (ver _set_troops) e um índice guardado passaria a
apontar pra outra coisa (ou pra nada) — o acerto sumia em silêncio,
sem erro nenhum, sem dano, sem fogo. Dictionary é referência em
GDScript: continua válido e mutável mesmo que a posição dele no
Array mude. Era esse o bug reportado 2026-08-27 ("passa por cima do
inimigo e não faz nada").
```

<a id="apply-lich-missile-hit"></a>
## `_apply_lich_missile_hit`

```
Um acerto do tornado (piercing) — `hit_troop` é o Dictionary capturado
no disparo (ver comentário de _fire_lich_missile_shot). Se esse grupo
específico já morreu/se fundiu com outro nesse meio-tempo (ver
_nearest_enemy_index_at_position acima), procura quem estiver bem no
`hit_position` agora em vez de desistir do golpe. Dano + suga-vida +
queimadura + a explosãozinha no ponto do acerto (ver
_spawn_lich_cast_ring).
```

<a id="lich-book-shot-count"></a>
## `LICH_BOOK_SHOT_COUNT`

```
Grimório do Lich — a outra skill que ele alterna (ideia original do
usuário 2026-08-22, olhando os sprites que ele tinha: pentagrama no
chão, mesa surge, o LIVRO em cima dela é o projétil). O pentagrama e a
mesa já aparecem em alpha DURANTE o próprio cast (ver
game._fade_in_lich_altar_piece em ts._troops_fight — cada um usa metade do
cast_duration), então quando esta função roda (no 5º frame do swing,
cast já terminou) os dois já estão visíveis. Daqui só saem
LICH_BOOK_SHOT_COUNT livros do marcador "Tiro_Livro" em sequência rápida
— cada um num inimigo diferente dentro do alcance (repete alvo se tiver
menos inimigos que disparos) — e no fim os dois somem de novo. Sem
empurrão (isso é exclusivo do Míssil Arcano) — dano simples por golpe.
```

<a id="lich-fire-pillar-burn-duration"></a>
## `LICH_FIRE_PILLAR_BURN_DURATION`

```
Pilares de Fogo do Lich — a outra skill que ele alterna. Era em ÁREA (o
pilar nascia em cima de quem estava no alcance, ver FirePillarEffect.tscn/
FirePillarWaveEffect.tscn — a versão de gelo original virou fogo em
2026-08-27). Reescrita do zero no MESMO dia (pedido do usuário, "só um
projétil que vai do começo ao fim da tela batendo em tudo e dando dano
de fogo em tudo"): agora é 1 FEIXE só (ver Projectile_Lich_FireBeam.tscn)
que atravessa a LANE INTEIRA em linha reta, sem depender de alcance —
acerta e queima TODO MUNDO que estiver na mesma lane, não só quem
estava perto. FirePillarEffect continua vivo aqui, mas mudou de papel:
vira o flash de IMPACTO em cada acerto (ver _apply_lich_fire_beam_hit),
sincronizado com o instante em que o feixe passa por cada um (ver
"hit_delay" abaixo) — dá a leitura de "o feixe está realmente varrendo
a lane", não um dano instantâneo com um projétil decorativo por cima.
FirePillarWaveEffect ficou sem uso (era a onda saindo do Lich; não faz
mais sentido com 1 feixe só).
```

<a id="lich-fire-beam-travel-time"></a>
## `LICH_FIRE_BEAM_TRAVEL_TIME`

```
Tempo que o feixe leva pra atravessar a tela inteira — cobre uma
distância BEM maior que 1 tornado (tela inteira vs. LICH_MISSILE_TRAVEL_GRIDS),
de propósito: é o golpe "grande" do Lich, tem que se ler como mais
pesado/dramático mesmo passando mais rápido por cada célula individual.
```

<a id="bloco-13"></a>
## `bloco-13`

```
Acerta TODO MUNDO na mesma lane (não só no alcance) — cada um leva o
golpe no instante em que o feixe, viajando reto, cruzaria a posição X
dele (ver "hit_delay" abaixo), não todos de uma vez no disparo.
Captura o Dictionary do alvo DIRETO (não o índice) — mesmo bug já
documentado em _infernal_special_fire/_fire_lich_missile_shot: um
índice guardado fica errado se OUTRA tropa morrer/se fundir enquanto
o hit_delay espera (game.troops é reconstruído nesse meio-tempo).
```

<a id="apply-lich-fire-beam-hit"></a>
## `_apply_lich_fire_beam_hit`

```
Um acerto do feixe — `hit_troop` é o Dictionary capturado no disparo
(ver comentário de _fire_lich_fire_pillar). Se esse grupo específico já
morreu/se fundiu com outro nesse meio-tempo (comum com vários
inimigos juntos, ver _nearest_enemy_index_at_position), procura quem
estiver bem no `hit_position` agora em vez de desistir do golpe — mesma
correção do Tornado, 2026-08-27 ("vários juntos, só 1 pega fogo"). Dano
+ suga-vida + queimadura; o flash (FirePillarEffect, ver comentário de
_fire_lich_fire_pillar) marca o acerto na posição atual do alvo.
```

<a id="fade-out-lich-altar-piece"></a>
## `_fade_out_lich_altar_piece`

```
Some em alpha (era instantâneo, ver "visible = false" antigo) uma peça
do altar do Grimório — pedido do usuário 2026-08-22. `fade_duration` é
quanto tempo o alpha leva pra ir de 1 a 0; some de vez (visible=false)
só no fim, pra não deixar um TileMapLayer transparente "fantasma"
bloqueando clique/desenho à toa.
```

<a id="spawn-fire-pillar-effect"></a>
## `_spawn_fire_pillar_effect`

```
Flash de impacto do feixe (ver FIRE_PILLAR_EFFECT_SCENE) — nasce em cima
de CADA alvo no instante em que o feixe passa por ele (ver
_apply_lich_fire_beam_hit), não mais 1x só no epicentro do grupo (isso
era a versão em área, até 2026-08-27). Se autodestrói sozinha.
```

<a id="spawn-fire-pillar-wave-effect"></a>
## `_spawn_fire_pillar_wave_effect`

```
Onda de Fogo em 3 passos (ver FIRE_PILLAR_WAVE_EFFECT_SCENE) — nasce na
posição do Lich e avança sozinha (ver "direction_x" em
fire_pillar_wave_effect.gd). Se autodestrói sozinha. Sem chamador desde
2026-08-27 (a skill virou 1 feixe atravessando a tela, não uma onda
saindo do Lich) — deixado pronto se algum dia servir de novo.
```

<a id="pyre-tick"></a>
## `PYRE_TICK`

```
Fileira de placas de terra da Onda Gama do Gnoll de Pedra (ver
_resolve_splash_impact) — a cena se autodestrói sozinha (ver
gamma_wave_effect.gd). `direction` (vetor 2D, não precisa vir normalizado —
o _ready() normaliza) precisa ser setado ANTES do add_child: aponta do
Gnoll pro inimigo mirado, X sempre pro lado inimigo.
Pira do Lich (ver o gatilho em _resolve_pending_lich_fires): fogueira parada
no chão que acende ("queimando") todo inimigo dentro do raio, reaplicando a
cada PYRE_TICK enquanto a duração não acaba. Reusa BURNING_EFFECT_SCENE
(BurningEffect.tscn, que já sabe se apagar via extinguish()) como o visual
solto no mundo. Raio em pixels = PYRE_RADIUS_CELLS * game.CELL.
```
