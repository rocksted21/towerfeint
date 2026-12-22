# Notas de `scripts/troops/attack_stagger_tuning.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
attack_stagger_tuning.gd — números do ESPAÇAMENTO DOS GOLPES (ver
scripts/troops/troop_attack_stagger.gd) num Resource próprio, editável pelo
Inspector sem mexer em código (regra do projeto: valor de tuning vira .tres,
não const espalhada). Instância padrão em
res://tuning/attack_stagger_tuning.tres.

─── DE ONDE VEIO (2026-09-07, playtest no PC do usuário) ───
Late game, fase de COMBATE, PC bom (Ryzen 9 5950X + RX 7600): 23 FPS com
1470 nós na tela. Na fase de DECISÃO, com o mundo parado, 135 FPS. Palavras
dele: "alguns ataques de tropas estão saindo tudo ao mesmo tempo, ataque das
torres também".

Ele está descrevendo a causa, não um detalhe estético. Um golpe não é uma
conta: é som (AudioManager), VFX (instanciar cena + add_child), números
flutuantes, flash de sprite. Quando 20 grupos batem NO MESMO QUADRO, o
motor paga 20 dessas rajadas de uma vez — e o quadro estoura. Pior, isso se
realimenta: quadro longo = delta grande = mais relógios de ataque cruzam o
limiar juntos no quadro seguinte = quadro ainda mais longo.

Por que eles sincronizam sozinhos: uma leva de reforços nasce junta, marcha
junta e ENCOSTA junta na linha inimiga — e o relógio de ataque nasce ARMADO
(ver TroopCombat._arm_attack_clock: "bate no instante do encosto", pedido do
usuário em 2026-08-22). Todos disparam no mesmo quadro e, como o ciclo é
igual pra todo mundo do mesmo tipo, continuam em fase pra sempre.

Nada aqui foi jogado/testado ao vivo (regra do projeto, ver
[[feedback_no_game_testing]]) — quem sente na mão e ajusta pelo Inspector é
o usuário.
```

<a id="phase-jitter"></a>
## `phase_jitter`

```
DESSINCRONIZAÇÃO — fração do ciclo de ataque sorteada, POR TROPA e uma vez
só (ver "attack_phase" em TroopMovement._queue_troop_spawn), como atraso do
PRIMEIRO golpe. 0.35 = a tropa entra na briga com até 35% do ciclo de
respiro; 0 devolve o "todo mundo bate no encosto, no mesmo quadro".

É o remédio da causa, não do sintoma: uma vez que dois grupos batem em
quadros diferentes, eles nunca mais voltam a coincidir sozinhos, porque o
relógio de cada um reinicia no PRÓPRIO golpe (`attack_clock -= cycle`).
```

<a id="phase-jitter-max-seconds"></a>
## `phase_jitter_max_seconds`

```
Teto ABSOLUTO, em segundos, pro atraso acima. Existe pra tropa de ciclo
longo (ou tropa com o ciclo esticado por gosma/lentidão) não nascer com um
respiro que o olho lê como "ela travou e não bateu". Com o ciclo base de
0.72s (game.TROOP_ATTACK_INTERVAL), o jitter de 0.35 dá 0.25s e este teto
nem entra em ação — ele é rede de segurança pros casos extremos.
```

<a id="max-swings-per-frame"></a>
## `max_swings_per_frame`

```
VÁLVULA DE SEGURANÇA — quantos golpes podem COMEÇAR no mesmo quadro, no
jogo inteiro (tropas; as torres já têm a válvula delas, ver
game.TOWER_GLOBAL_SHOT_INTERVAL). Quem passa do teto não perde o golpe: o
relógio dele fica SEGURO no limiar (mesmo mecanismo que já existia pro
golpe pendente do orc em fúria, ver TroopCombat._troops_fight) e ele bate no
quadro seguinte.

Isto é o que quebra a espiral: num quadro ruim o custo de golpe fica
limitado, o quadro seguinte volta a ser curto, e aí o delta menor já não
amontoa tanta gente no limiar. O preço é o DPS coletivo encostar num teto
quando a demanda passa dele — o que só acontece exatamente na cena em que o
jogo já estava a 23 FPS.

Conta de guardanapo pra calibrar: 20 grupos com ciclo de 0.72s no 3x pedem
~83 golpes/segundo. A 60 FPS isso é ~1,4 golpe por quadro — o teto de 8 nem
encosta. É só quando o FPS despenca (e o delta cresce) que ele começa a
segurar, que é justamente quando a gente quer que segure. 0 ou menos
desliga o teto e deixa só a dessincronização.
```

<a id="group-merge-interval"></a>
## `group_merge_interval`

```
CADÊNCIA DA FUSÃO DE GRUPOS — segundos entre duas passadas de
TroopMovement._form_combat_groups. Ela roda um laço O(n²) com REINÍCIO a
cada fusão (na prática O(n³) no pior caso) e rodava TODO QUADRO, mesmo com
o campo cheio e ninguém pra fundir.

Fundir dois pelotões um sexto de segundo mais tarde não muda nada que o
olho veja (a fusão é de bookkeeping: junta selo/ícone/barra de vida), e no
late game é o laço mais caro do quadro. 0 devolve "toda passada", que é o
comportamento de antes de 2026-09-07.
```

<a id="min-frames-between-scans"></a>
## `min_frames_between_scans`

```
PISO DE REESCANEIO (2026-09-16, auditoria de FPS). As buscas por tropa que
são O(n²) — vaga 1x1 (_is_engaged, _movement_is_blocked), mira, desvio,
separação, alinhamento — guardam o resultado por TEMPO (0,1-0,3 s). Isso
limita o custo por SEGUNDO, não por quadro: quando o quadro passa de ~0,1 s
(menos de 10 FPS) TODAS vencem em TODO quadro, o quadro fica mais longo ainda
e o jogo entra em espiral.

Medido (80 tropas): _move_troops com cache válido 4,5 ms; com todos vencidos
110 ms. Na bancada de campo cheio o jogo parava em 7-10 FPS.

O piso faz o intervalo virar max(intervalo, delta_do_quadro × este número).
A 60 FPS no 1x não muda nada (4 × 0,017 = 0,067 s, abaixo de todos os
intervalos). No 3x o delta de jogo é 0,05 e as buscas de 0,1 s passam a
0,2 s de jogo — continua 15 vezes por segundo de relógio. Só com FPS baixo
a decisão fica mais espaçada, que é exatamente o que quebra a espiral.

0 desliga (volta ao intervalo puro de antes).
```
