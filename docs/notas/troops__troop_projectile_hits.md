# Notas de `scripts/troops/troop_projectile_hits.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
troop_projectile_hits.gd — VOO e IMPACTO genéricos de projétil de tropa
(quebra de troop_abilities.gd, 2026-09-09). O que não é de nenhum herói em
particular: mover o projétil com vida, aposentá-lo com fade, o pouso em
arco do Diabrete, o respingo em área, o empurrão do pulo da onda, a vítima
do respingo central, o inimigo mais perto de um PONTO e os marcadores de
boca da tropa (com o flip do sprite).
```

<a id="nearest-enemy-index-at-position"></a>
## `_nearest_enemy_index_at_position`

```
Índice do inimigo mais perto de `position` (dentro de `radius`) — usado
como PLANO B quando o Dictionary capturado no disparo já não existe mais
(ver _apply_lich_missile_hit). "Vários inimigos fundem/dividem em grupo
o tempo todo (ts._form_combat_groups roda todo frame) — se isso
acontecer bem no meio-tempo entre o tornado disparar e o hit_delay dele
vencer, o grupo específico que miramos pode já ter virado outro
Dictionary. Em vez de simplesmente desistir do golpe, procura quem
estiver bem ALI agora e acerta ele — pedido do usuário 2026-08-27:
"vários inimigos juntos, só 1 pega fogo".
```

<a id="troop-marker-position"></a>
## `_troop_marker_position`

```
Posição global de um marcador Area2D desenhado pelo usuário dentro do
corpo visual da tropa (ex.: "Tiro1" do Lich) — mesma ideia de
game.tower_system._vampire_marker_position, mas pra tropa em vez de
torre. Sem marcador (ou sem nó visual ainda), cai no centro da célula
(nunca crasha). Usada pelo Lich (Tiro1/Tiro_Livro) — o Beholder Infernal
tem a PRÓPRIA versão isolada agora, ver _beholder_shot_origin logo
abaixo (pedido do usuário 2026-08-25: "deleta o script do kamehameha e
faz de novo", depois de o disparo continuar saindo do lugar errado em
cima deste helper compartilhado).
```

<a id="flip-aware-marker-position"></a>
## `_flip_aware_marker_position`

```
Igual a _troop_marker_position, mas espelha o eixo X do deslocamento local
quando o sprite está de costas (sprite.flip_h) — necessário pra qualquer
marcador que NÃO esteja centralizado (x != 0), como o Tiro1 do Caçador Orc
(Vector2(-17, 4) em OrcHunter.tscn, criado pelo usuário 2026-09-04 pra
"disparar a lança do node Area2D Tiro1" em vez do centro da célula): sem
isto, o time cujo flip_h vira true atirava do lado ESPELHADO ERRADO —
mesmo bug que _beholder_shot_origin corrigiu pro Beholder Infernal
logo abaixo, 2026-08-25. Marcador centralizado (x=0, caso do Lich em
Lich.tscn) não muda de resultado com ou sem a correção — por isso
_troop_marker_position acima continua existindo do jeito simples, sem
espelhar nada, pra quem não precisa.
```

<a id="bloco-5"></a>
## `bloco-5`

```
Reserva UMA vaga de "lança cravada" pro `spear` neste `target` — pedido
do usuário 2026-09-04: "várias lanças na mesma tropa não ficou bom, tem
que ser só 1". Chamada de ProjectileSpear.play_impact() no instante em
que ela finca de verdade. Limpa entradas mortas (spear já liberado, ou
alvo que já não tem ninguém vivo — ver _group_count) e, se o alvo já
estiver no teto (MAX_SPEARS_PER_TARGET), manda a(s) mais ANTIGA(s)
sumir agora (ProjectileSpear.retire_now(), fade rápido) antes de aceitar
a nova. Identidade por is_same (nunca ==, mesma convenção de
TroopCombat._locked_enemy_index) — Dictionary de conteúdo igual bateria
errado num "==".
```

<a id="wave-hop-shove"></a>
## `WAVE_HOP_SHOVE`

```
Empurrãozinho visual (px) no sentido da onda que a crista dá em quem ela
joga pra cima — a placa "carrega" o inimigo um tico pra fora enquanto ele
está no ar (ver "hit_hop_shove" em _hit_hop_offset, troop_visuals.gd).
Puramente estético: não mexe em x/lane/alcance/dano.
```

<a id="resolve-splash-impact"></a>
## `_resolve_splash_impact`

```
Slam em área (Gnoll de Pedra, ver "splash" em troop_registry.gd) — em vez
de golpear só o inimigo mais perto, acerta TODOS os inimigos dentro do
alcance de ATAQUE da tropa (mesma banda de lane, ver ts._shares_combat_band).
O efeito visual (chão subindo em cascata) toca sempre que o golpe acontece,
mesmo se o alvo original já tiver saído do alcance nesse meio-tempo — o soco
no chão acontece de qualquer jeito, só o dano depende de ter alguém perto.

Reescrito 2026-08-30 (lanes largas): a onda mira o inimigo mais perto e
viaja num vetor 2D até ele — o Gnoll manda o terremoto pra cima/baixo quando
o alvo está mais alto/baixo na faixa. E o alcance do dano subiu do `range`
cru (2.0) pro alcance de ataque real (3.0): era 1 grid curto do ponto onde o
Gnoll de Pedra de fato para (2 grids atrás da linha, ver SLOT_STANDOFF), por
isso "não pegava ninguém".
```

<a id="aim"></a>
## `aim`

```
Direção da onda: aponta pro inimigo mais perto no alcance. O X fica
sempre travado pro lado inimigo (a onda nunca volta pra trás) e a
inclinação vertical é limitada a ~55° pra as placas ainda lerem como
"onda indo pro inimigo", não parede lateral. Sem alvo no alcance, vai
reto pra frente do time.
```

<a id="bloco-9"></a>
## `bloco-9`

```
Som dedicado (ver AudioManager.play_gnoll_slam) além do "Ataque"
genérico já tocado no início do swing (ver troop_combat.gd) — mesmo
padrão em camadas do golpe do Gnoll (voz de combate + efeito extra),
pedido do usuário 2026-08-22.
```

<a id="double-wave"></a>
## `double_wave`

```
Onda Dupla (ver "double_wave_level" em troop_registry.gd): no nível 3 a
crista sai também no sentido vertical ESPELHADO — uma placa pra cima e uma
pra baixo saindo do mesmo golpe. Some a inclinação de mira: vira leque fixo
±40°, e a checagem de faixa de lane abaixo é dispensada (a onda dupla
alcança as duas bandas de propósito).
```

<a id="hop-delay"></a>
## `hop_delay`

```
Pulinho pra cima de quem foi pego pelo slam — ver "hit_hop_started"
em ts._update_troop_visual_node, pedido do usuário 2026-08-22. O dano
aplica na hora (lógica de jogo), mas o pulo visual só deve aparecer
quando a PLACA daquele degrau realmente chega na posição do
inimigo — sem isso todo mundo pulava junto no instante do golpe,
antes da onda visualmente ter percorrido a distância. _wave_hop_delay
espelha a mesma matemática de degrau de gamma_wave_effect.gd (sem
duplicar os números — lê as consts de lá).
```

<a id="wave-hop-delay"></a>
## `_wave_hop_delay`

```
Quanto tempo depois do golpe a PLACA daquele degrau chega na posição do
alvo (ver gamma_wave_effect.gd — mesmo STEP_COUNT de degraus espalhados
em WAVE_MAX_DISTANCE, um a cada STEP_STAGGER segundos). Mede a distância
cheia agora (a onda viaja em diagonal desde 2026-08-30, não só no eixo X);
um alvo mais longe que WAVE_MAX_DISTANCE (não deveria acontecer, já que o
alcance da tropa é <= isso) cai no último degrau em vez de estourar o índice.
```

<a id="projectile-retire-fade-duration"></a>
## `PROJECTILE_RETIRE_FADE_DURATION`

```
Sumico natural do projétil de TROPA (2026-08-30) — mesmo motivo e mesma
regra de tower_system._retire_projectile: sem play_impact() próprio,
para de nascer partícula nova, desbota a cena inteira e só então libera,
em vez do queue_free() seco de sempre cortando o rastro no ar.
```

<a id="move-projectile-lively"></a>
## `_move_projectile_lively`

```
Um passo do voo com arco e/ou serpenteio — mesma função de
tower_system._move_projectile_lively, duplicada aqui porque as duas
classes não compartilham herança (ver "travel_arc_height"/"travel_
wobble_amplitude" no chamador acima). ARCO: seno no eixo Y do MUNDO.
SERPENTEIO: seno no eixo PERPENDICULAR à direção do voo, ida-e-volta
`wobble_cycles` vezes ao longo do trajeto.
```

<a id="imp-arc-height"></a>
## `IMP_ARC_HEIGHT`

```
Altura do arco da bola de fogo do Diabrete nível 3 (ver launch() acima) —
mesma ordem de grandeza do arco do Gnoll de Pedra
(STONE_GNOLL_BOULDER_ARC_HEIGHT=46), um pouco menor porque o alcance do
Diabrete é bem mais curto.
```

<a id="on-imp-arc-landed"></a>
## `_on_imp_arc_landed`

```
Chegada da bola de fogo (ver "landed" acima) — a cena já se
autodestrói sozinha ao emitir o sinal (is_instance_valid ainda é true
AQUI: queue_free() só libera de verdade no fim do frame). Estoura os
MESMOS dois efeitos do rojão de nível 1/2 (ver _land em
projectile_imp_rojao.gd, pedido do usuário 2026-08-25: "o impacto do
piercing não está sendo instanciado no alvo" — o alvo principal também
ganha o estouro pequeno, não só a explosão grande) + o som dedicado, no
lugar onde ela pousou.
```
