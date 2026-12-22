# Notas de `scripts/troops/troop_spawn.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="pelotao-removido"></a>
## `pelotao-removido` — o GRUPO saiu do código (2026-09-17)

```
Pedido do usuário: "esse grupo eu não uso mais no jogo, não temos mais
grupos, pode tirar do código por completo, as tropas são únicas."

O que saiu: _split_single_member/_duplicate_group/_holds_troop_ref,
_merge_troop_buffs, _start_troop_join_walk/_update_joining_troop_visuals
(e game.joining_troop_visuals), _merge_troop_groups, _form_combat_groups,
TroopCombat._can_join_groups (já devolvia false desde 2026-08-29),
AttackStagger.should_merge_groups + group_merge_interval, WarHero.on_merge,
os corpos extras do pelotão (TroopVisuals.MAX_VISIBLE_MEMBERS_*,
_visible_group_member_count/_offsets, _troop_member_frame -> _troop_frame)
e o selo ×N do render_troops.

A vida deixou de ser a lista `members` e virou o inteiro `hp` no Dictionary
da tropa. `_group_count` FICOU, com o nome antigo, devolvendo 1 (viva) ou 0
(morta): é a checagem de vida de mais de 100 chamadas, renomear era churn.
`_group_total_hp` == hp e `_group_max_hp` == _troop_max_hp.

Motivo de FPS: _form_combat_groups rodava um laço O(n²) a cada 0,15 s só
pra _can_join_groups responder false; e a sonda/visual contava "corpos".
As seções abaixo sobre fusão/junção/membro são HISTÓRICO.
```

<a id="cabecalho"></a>
## `cabecalho`

```
troop_spawn.gd — NASCER, JUNTAR e MORRER (quebra de troop_movement.gd,
2026-09-09). O ciclo de vida do pelotão fora da marcha: montar o Dictionary
da tropa, instanciar o corpo visual, a fila de nascimento por lane, a onda
paga, o revive e a carga do Caixão, a fusão de dois pelotões (com a
caminhada de encontro e a soma dos buffs), a divisão de um membro só, e a
morte — fila, corpo caído e liberação do nó.
```

<a id="instantiate-troop-body"></a>
## `_instantiate_troop_body`

```
Instancia mais um corpo (AnimatedSprite2D dentro da cena própria do tipo,
ver game.TROOP_TYPE_BODY_SCENES/game.TROOP_BODY_SCENES) — usado tanto pro primeiro
membro do grupo (_make_troop) quanto pelos extras que aparecem quando o
grupo cresce (2-4 = dupla, 5+ = trio, ver ts._visible_group_member_count).
`null` se o tipo ainda não tiver cena própria nem genérica emprestada.
```

<a id="bloco-3"></a>
## `bloco-3`

```
Brasa permanente de quem é do exército Infernal (ver
"infernal_ember_aura" em troop_registry.gd) — nasce junto com o corpo,
uma vez só, e morre com ele: não precisa de sync por frame porque
nunca liga/desliga durante a vida da tropa.
```

<a id="bloco-4"></a>
## `bloco-4`

```
Tropa "especial" (Beholder Infernal, ver ts._troop_slot_of_type)
já nasce em tamanho maior que o resto do exército (ver
ESPECIAL_TROOP_SCALE em troop_visuals.gd) — a brasa acompanha:
escala maior de propósito, pedido do usuário 2026-08-27.
```

<a id="body-parent"></a>
## `body_parent`

```
Corpo vivo entra na camada Y-ordenada (ver game.troop_body_layer) —
a de baixo na tela passa a desenhar sempre na frente da de cima, em vez
de valer a ordem de nascimento. Fallback pra `game` só por segurança
caso _ready ainda não tenha criado a camada.
```

<a id="lane-cap-enabled"></a>
## `LANE_CAP_ENABLED`

```
Teto de corpos VIVOS por time e por lane (2026-08-29, depois de ver a
partida entupir por volta do turno 50: o meio trava e as torres continuam
empilhando corpos na retaguarda pra sempre).

Com o pelotao ligado isto nao precisava existir — 10 corpos ocupavam UMA
posicao so, entao "producao maior que consumo" nunca aparecia na tela. Sem
pelotao cada corpo ocupa espaco de verdade e a conta fica visivel: passada
a metade da partida os dois lados produzem mais do que a frente consegue
matar, e a fila cresce sem fim.

Este teto e o que faz DANO voltar a significar alguma coisa. Com fila
infinita, matar o da frente so chama o proximo — a linha nunca anda, nao
importa quanto dano voce acumule. Com teto, matar mais rapido ESVAZIA a
reserva do inimigo, e quando ela seca a sua linha finalmente avanca. E a
diferenca entre "quem mata mais" e "quem passa do meio".

8 = ~4 de profundidade x 2 de largura na faixa larga (ver ALLY_FOLLOW_GAP),
ou seja a cauda para umas 3 celulas atras da linha de frente.
DESLIGADO em 2026-08-29, no mesmo dia em que foi criado, depois do usuario
testar: o teto tirava a identidade do VAMPIRO, cujo exercito inteiro e
swarm (tres fontes de nascimento, ver _spawn_reviving_troop). Um teto igual
pra todos os herois apaga justamente o que diferencia um do outro — nivelar
por baixo em vez de resolver.

Fica aqui inteiro, atras deste interruptor, porque o teto NAO estava errado
sobre o problema (producao maior que consumo entope a lane); estava errado
sobre a cura. Botar `true` devolve o comportamento com teto pra comparar.
```

<a id="max-pending-troops-per-lane"></a>
## `MAX_PENDING_TROOPS_PER_LANE`

```
Teto da RESERVA (game.pending_troop_spawns). Quem nao cabe na lane ESPERA a
vez em vez de nascer — de proposito: a producao nao e perdida e a reserva
estoura pra dentro no instante em que a frente abre, que e justamente o
momento dramatico que a fila infinita roubava. Mas ela tambem nao pode
crescer pra sempre numa partida longa, senao vira uma avalanche guardada de
200 corpos. Passando disto, a torre perde a batida e pronto.
```

<a id="lane-is-full"></a>
## `_lane_is_full`

```
A tropa "especial" passa por cima do teto de proposito. Ela ja tem limite
proprio de 1 viva por lane (ver _spawn_tower_reinforcements) e e EXATAMENTE
a resposta que o jogo oferece pra uma lane travada — se o teto a prendesse
junto com a carne de canhao, uma frente empatada nunca teria como ser
quebrada e o empate viraria permanente.
```

<a id="recovery-scale"></a>
## `recovery_scale`

```
Desmanchar o "compasso de metrônomo" (queixa de 2026-08-21, o pelotão
inteiro golpeando no mesmíssimo instante) mudou de lugar em 2026-08-22:
ANTES era o primeiro golpe de cada tropa que nascia atrasado por um
tempo sorteado (attack_phase). Agora o primeiro golpe é IMEDIATO ao
encostar no inimigo (ver ts._arm_attack_clock — o usuário pediu que o
respiro só valesse depois do primeiro ataque), então a variação passou
pro RESPIRO: cada unidade descansa ±15% a mais ou a menos que a irmã ao
lado, e a fila se espalha sozinha a partir do segundo golpe. Estável a
vida toda da tropa, não sorteado a cada frame.
```

<a id="move-speed-scale"></a>
## `move_speed_scale`

```
Mesma ideia do respiro acima, agora pra MARCHA (pedido do usuário
2026-08-27: "quando um decide andar pra baixo, todos andam pra baixo" —
pelotões diferentes andando na mesma velocidade EXATA nunca se
distanciam uns dos outros, então lêem como um bloco só avançando
igual). ±8%, estável a vida toda do pelotão — não é sorteado nos
_wide_converge_offset/_apply_wide_separation, que continuam
mexendo só na altura DENTRO da lane, nunca no avanço em si.
```

<a id="converge-jitter"></a>
## `converge_jitter`

```
Folga própria na convergência de altura (ver _wide_converge_offset
abaixo, mesmo pedido acima): sem isto, todo pelotão aliado mirando o
MESMO inimigo na mesma lane converge pro valor EXATO da altura dele —
vários pelotões diferentes colam na régua idêntica e parecem um só
decidindo por todos. Pequeno o bastante pra ainda ler como "as duas
linhas se encarando".
```

<a id="wide-offset"></a>
## `wide_offset`

```
Altura DENTRO da lane larga (cena2, ver game.wide_central_lane): 0 = colada
na fileira de cima, 1 = na de baixo, e qualquer valor no meio é válido —
a tropa não mora numa das duas fileiras, ela ocupa a faixa inteira e vai
escorregando enquanto anda (ver _drift_inside_wide_lane). No mapa normal
fica 0 a vida toda e nada muda.
wide_offset_hint (2026-08-27, pedido do usuário: "encavalado, mesmo com
apenas duas torres nível 1" — duas torres alimentando a MESMA lane
sorteavam alturas aleatórias e às vezes nasciam quase na mesma, ficando
uma por cima da outra até a separação empurrar, tarde demais pro olho).
Quem chama com uma altura já decidida (_spawn_tower_reinforcements) tira
o sorteio da equação: cada torre nasce numa banda fixa e diferente da
outra, sem depender da sorte nem esperar o steering reagir. -1 (padrão)
mantém o sorteio de sempre pra quem não passa nada (revive, wave da
relíquia etc.).
```

<a id="troop"></a>
## `troop`

```
"walk_frame"/"walk_frame_clock" saíram do dicionário em 2026-09-02: o
frame de marcha agora é calculado na hora a partir de animation_clock
(ver troop_visuals._troop_member_frame) — sem estado de tropa nenhum
pra manter nem mandar pela rede. "walk_started" continua (é usado por
hero_motion/match_renderer pra outra coisa, não pro frame do sprite).
```

<a id="bloco-14"></a>
## `bloco-14`

```
Já nasce armada: marcha até o inimigo e bate no encosto, sem esperar.
"attack_phase" acima (2026-09-07, sorteado UMA vez por tropa, ver
troop_attack_stagger.gd) é o que impede a leva inteira de bater no MESMO
quadro ao encostar — o "sem esperar" continua valendo, só que com até
um quarto de segundo de diferença entre um e outro.
```

<a id="node"></a>
## `node`

```
Cena própria do tipo exato primeiro (as 8 de game.TROOP_TYPE_BODY_SCENES, com
nível dentro); só cai no corpo genérico emprestado se o tipo não tiver
uma ainda. O grupo nasce com 1 membro visível — o pool cresce sozinho em
ts._sync_troop_visuals conforme mais gente se junta (ver
ts._visible_group_member_count).
```

<a id="bloco-16"></a>
## `bloco-16`

```
Posiciona JÁ, no mesmo frame em que nasce. Sem isto o nó fica em
world (0,0) — o canto superior esquerdo do tabuleiro — até o
ts._sync_troop_visuals do fim do frame. Bug 2026-08-21: a ordem em
game._process é spawn -> _move_troops -> _sync_troop_visuals, e
_move_troops já funde grupos (_form_combat_groups); um reforço que
se funde no mesmo frame em que nasce sai de `game.troops` ANTES de
ts._sync_troop_visuals posicionar o nó dele, e o
_start_troop_join_walk registrava esse nó ainda em (0,0) — daí os
dois fantasmas (um por time) marchando do canto superior esquerdo
até o centro do mapa desde a batida 1, em qualquer herói.
```

<a id="split-single-member"></a>
## `_split_single_member`

```
Separa 1 membro de um grupo (Dictionary com "members", ver ts._group_count)
numa cópia própria — corpo visual, posição e HP independentes — sem mexer
no resto do pelotão original, que continua lutando normal. Devolve o
PRÓPRIO grupo sem duplicar quando ele já tem 1 membro só (nada a separar).

Existe pra efeitos que a arte/design pede pra valer só numa UNIDADE, nunca
no pelotão inteiro — bug 2026-08-22 (pedido do usuário): a Entrada da
Caverna do orc (ver game.tower_system._orc_cave_fire) e o "medo" das torres
do vampiro (game.tower_system._vampire_mist_fire/_vampire_ranged_fire)
mexiam direto no Dictionary do GRUPO, então o pelotão inteiro entrava na
caverna ou fugia junto — "TODOS do grupo retornarem", nas palavras do
usuário. Quem chama ainda precisa marcar o resultado de alguma forma que
ts._can_join_groups reconheça (outro/"medo", ver _can_join_groups) — senão o
separado se funde de volta no pelotão original no próximo
ts._form_combat_groups, já que nasce na MESMA posição/lane/tipo/time.
```

<a id="merge-troop-buffs"></a>
## `_merge_troop_buffs`

```
Combina os buffs de "second" em "first" antes de "second" ser descartado
(ver _merge_troop_groups) — bug 2026-08-21: a fusão só juntava "members" e
deixava troop.buffs do grupo que chegou pra trás, então o escudo dele
simplesmente sumia em vez de continuar valendo pro grupo antigo. Reaproveita
o formato de troop.buffs (ver ts._troop_buff_entry/game._apply_armor_buff/
game._apply_weapon_buff/ts._apply_status): TODOS os campos, incluindo
"stacks" (escudo), ficam com o maior dos dois, igual à regra que cada
_apply_* já usa quando reaplica o mesmo buff duas vezes.

Bug 2026-08-22: "stacks" chegou a usar SOMA em vez de máximo. Como
_split_single_member (medo/preso) faz group.duplicate(true) — copiando o
buffs inteiro, escudo junto, pro membro que se separa — cada ciclo de
fugir-com-medo-e-reagrupar somava o MESMO escudo de novo nele mesmo, em vez
de restaurar o valor único que já era. Numa partida longa isso duplicava a
cada ciclo e inflava a contagem de stacks pra milhares (ver print do
usuário: pelotão 7x com "3480" de escudo).
```

<a id="bloco-19"></a>
## `bloco-19`

```
"sources" é bônus por TORRE (cell -> valor): buff de força "dano"
(ver TowerSupport._apply_weapon_buff) e redução "armor" (ver
_apply_armor_buff). Torres diferentes contam cada uma; a mesma
torre duas vezes não. Na fusão o conjunto é a união das torres dos
dois grupos e o "value" é recalculado a partir dele — SOMA pro
"dano", empilhado dentro de 100% pro "armor".
```

<a id="bloco-20"></a>
## `bloco-20`

```
"damage" é a queimadura por tique (ver BURN_STATUS em
troop_combat.gd) — mesma regra de tudo aqui, o mais forte dos dois
vence; "next_tick" fica com o do grupo que já estava queimando,
pra fusão não zerar o relógio do fogo.
```

<a id="start-troop-join-walk"></a>
## `_start_troop_join_walk`

```
Chegada 2026-08-21 (v2 — a v1 usava tween com overshoot e dava bug
visual, ver histórico): antes o nó do reforço era liberado no mesmo frame
em que a fusão lógica acontecia — a tropa que chegava simplesmente sumia
do nada no meio do caminho. Agora ela some da lista `game.troops` (a fusão
lógica já aconteceu), mas o(s) nó(s) dela ficam registrados em
`game.joining_troop_visuals` e continuam andando na MESMA velocidade da marcha
normal (game.TROOP_SPEED, ver _move_troops) até encostar na posição atual do
grupo que os acolheu — sem tween, sem easing, só a caminhada de sempre —
e então somem (ver ts._update_joining_troop_visuals, chamada todo frame em
game._process).

Bug 2026-08-21 (achado testando headless): um zumbi do Chamado dos Mortos
(ver game.tower_system._vampire_grave_fire) pode se fundir a outro enquanto ainda está
"reviving"/"walking_in" — parado ou subindo de lane perto da PRÓPRIA
TORRE, fora da lane de combate. Registrar esse nó pra "correr até o
grupo" não fazia sentido (ele nem estava marchando ainda) e prendia o
fantasma na altura errada perto do topo do mapa. Pra esses dois estados
de intro, mantém o comportamento antigo: libera o nó na hora, sem
caminhada visual.
```

<a id="update-joining-troop-visuals"></a>
## `_update_joining_troop_visuals`

```
`target` é o Dictionary do grupo que acolheu o reforço — tipo referência
em GDScript, então continua refletindo a posição real dele conforme a
marcha normal (_move_troops) segue avançando, mesmo depois deste merge.
Anda nos dois eixos (move_toward, não só X) — se o alvo por algum motivo
estiver numa lane ligeiramente diferente de onde o nó parou, ele converge
pra posição certa em vez de derivar pra sempre na altura errada.
```

<a id="changed"></a>
## `changed`

```
Duas tropas idênticas (mesmo time/lane/tipo) que ficam perto o bastante
(ts._can_join_groups, game.TROOP_JOIN_RANGE) já viram um grupo só, mesmo antes
de qualquer combate — reforços da mesma torre, um atrás do outro, não
precisam esperar encontrar inimigo pra deixar de duplicar selo/ícones
de game.status na tela. (Antes exigia já estar em grupo ou perto de um
inimigo pra sequer checar fusão; isso só existia pra evitar um loop
O(n²) todo frame sem necessidade, não era uma regra de jogo de verdade.)
```

<a id="wave-member-stagger"></a>
## `WAVE_MEMBER_STAGGER`

```
"delay" (2026-08-26, pedido do usuário): mesma ideia do delay de
_queue_troop_spawn, mas pra espaçar WAVES inteiras entre si, não tropas
dentro de uma wave. Existe pra relíquia WAVE DUPLA (map_event_system._grant)
poder soltar duas sub-waves de tipos diferentes sem nascerem empilhadas na
mesma célula: como os tipos são diferentes, elas não se fundem num grupo só
(ver TroopCombat._can_join_groups) e ficavam visualmente uma em cima da
outra até se separarem sozinhas, muito depois de nascer.
Respiro entre os TRÊS corpos de uma mesma wave (2026-08-26) — não confundir
com o `delay` do parâmetro, que espaça uma wave inteira da outra.
```

<a id="spawn-wave"></a>
## `_spawn_wave`

```
`visual_level` (2026-09-08): a WAVE GRÁTIS da relíquia sobe de nível junto
com as reaparições dela (ver map_event_system._grant_apply) — 1 é o padrão
de sempre, e é o que a wave COMPRADA (ritual_system._begin_order) continua
usando, sem passar nada aqui.
```

<a id="bloco-26"></a>
## `bloco-26`

```
...só que "mesmo ponto" + "mesmo instante" = os três sprites nascendo
um EM CIMA do outro (queixa do usuário 2026-08-26). O passinho de
WAVE_MEMBER_STAGGER é o que dá pra ver os três entrando. Total de
0.9s entre o primeiro e o último = ~0.6 célula, ainda dentro de
TROOP_JOIN_RANGE (1.15), então eles continuam virando um pelotão só
ao chegar no combate, exatamente como antes.
```

<a id="queue-troop-spawn"></a>
## `_queue_troop_spawn`

```
"delay" (2026-08-24, pedido do usuário): segundos a esperar antes desta
tropa nascer de verdade. Existe pra torre evoluída poder soltar os
pelotões de nível 1/2/3 ESPAÇADOS (ver TOWER_REINFORCEMENT_LEVEL_DELAY em
tower_system.gd) — nascendo todos juntos, os três pelotões saíam
empilhados no mesmo ponto da borda e o jogador não conseguia ver o sprite
de cada nível. Quem não passa nada continua nascendo na hora, igual antes.
```

<a id="bloco-28"></a>
## `bloco-28`

```
Reserva cheia (ver MAX_PENDING_TROOPS_PER_LANE): esta batida da torre se
perde. Sem este corte a fila de espera cresceria sem fim numa partida
travada e a lane viraria uma avalanche na hora em que abrisse.
Preso ao MESMO interruptor do teto da lane (LANE_CAP_ENABLED). Com o teto
desligado a lane nunca enche, entao a fila drena na hora e este corte quase
nunca dispararia — MAS uma torre nivel 3 enfileira 5 de uma vez com atraso,
e varias torres na mesma lane passam de 10 facil. Ficaria comendo reforco
em silencio exatamente no exercito que MAIS depende de volume (vampiro).
```

<a id="lane-has-living-troop-type"></a>
## `_lane_has_living_troop_type`

```
Já existe uma tropa VIVA de `troop_type` do time `team` na lane `lane`?
Usado pra limitar quantos especiais ficam em campo ao mesmo tempo (ver
_spawn_tower_reinforcements em tower_system.gd, pedido do usuário
2026-08-22: no máx 1 por lane). Não distingue reforço "pendente"
(game.pending_troop_spawns, ainda não virou tropa de verdade) — só o que
já está em game.troops, que é o que interessa pra saber se tem vaga.
```

<a id="apply-variant-mods"></a>
## `_apply_variant_mods`

```
Aplica a variante A/B da torre no reforço recém-nascido. A lógica mudou pra
tower_variants.gd em 2026-08-31 (STATIC — só mexe no dicionário da tropa);
este repasse mantém o nome de sempre pro chamador em
_process_troop_spawn_queue.
```

<a id="spawn-reviving-troop"></a>
## `_spawn_reviving_troop`

```
walk_in_duration <= 0 usa game.VAMPIRE_REVIVE_WALK_IN_DURATION (o padrão do
núcleo de runas). Só o Chamado dos Mortos da lápide passa um valor maior
(3x, pedido do usuário 2026-08-27: "quase instantâneo, deixa BEM mais
devagar") — fica por-tropa em vez de mexer na const global pra não voltar o
bug de empilhar zumbi no revive do núcleo de runas (cooldown 1.3s).
visual_level (2026-09-08, pedido do usuário: o zumbi da lápide "nasce do
mesmo nível da torre") — default 1 mantém o comportamento antigo pras
outras duas fontes (revive de cadáver do núcleo de runas, slime), que
sempre nasceram no nível visual padrão.
```

<a id="bloco-32"></a>
## `bloco-32`

```
O vampiro tem TRES fontes de nascimento (reforco da batida, Chamado dos
Mortos e revive de cadaver, ver vampire_tower.gd) e o slime tem o nucleo
— nenhuma passava pela fila de _queue_troop_spawn, entao elas furavam o
teto da lane e eram a maior causa do amontoado. Agora respeitam o mesmo
limite: lane cheia, o revive simplesmente nao acontece.
```

<a id="spawn-charging-troop"></a>
## `_spawn_charging_troop`

```
Esqueleto do Caixão elite do vampiro (2026-08-27, ver game.tower_system.
_vampire_launch_skeleton): nasce em spawn_pos (o marcador "Tiro1" da
torre) já correndo, como um projétil — usa a tropa "skeleton" pronta em
vez de uma cena de projétil nova (pedido do usuário: "usar a tropa do
esqueleto pra facilitar"). Persegue a posição atual da referência `target`
e só golpeia `charge_target` no contato; se ele morrer no caminho, a carga
some sem dano. `charge_row` mantém a altura absoluta durante a travessia da
lane larga, sem somar o `wide_offset` aleatório da tropa.
```

<a id="bloco-34"></a>
## `bloco-34`

```
Sem isto o corpo caído sempre montava o nome de animação como se
fosse nível 1 (ver MatchRenderer._troop_death_animation_name) —
inofensivo pra quem só tem "death_<direção>" sem sufixo, mas errado
pra qualquer tropa com arte por nível (Esqueleto do Caixão, Golem
etc).
```

<a id="bloco-35"></a>
## `bloco-35`

```
ENTULHO (2026-09-02, bug relatado pelo usuário: "o entulho ainda
continua lá, os inimigos tentando desviar de algo que não existe
visualmente" — a animação de morte sumia no TROOP_DEATH_HOLD de
sempre, 0.75s, enquanto o bloqueio de verdade (TowerVariantEffects.
variant_debris) durava os 2s de "debris_seconds"). Guarda quanto
este cadáver especificamente precisa segurar ALÉM do piso normal —
lido em _update_animation_state, junto com TROOP_DEATH_HOLD — pra
ele sumir na MESMA hora que o entulho expira, nunca antes.
```
