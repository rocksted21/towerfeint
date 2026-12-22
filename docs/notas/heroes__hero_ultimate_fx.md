# Notas de `scripts/heroes/hero_ultimate_fx.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
hero_ultimate_fx.gd — caixa de ferramentas COMPARTILHADA pelas 4 receitas de
ultimate de herói (ver scripts/heroes/ultimates/*.gd). Só helper estático:
converter grid em pixel, nascer um efeito no lugar certo, empurrar tropa,
sacudir a câmera. Nenhuma decisão de "o que o herói faz" mora aqui (isso é
de cada receita) nem de "quando" (isso é do motor, ver
scripts/heroes/hero_ultimate_system.gd).

Existe pras 4 receitas não repetirem as mesmas 5 linhas de instantiate/
position/z_index/add_child cada uma — e pra a regra de z_index morar num
lugar só (ver Z_GROUND/Z_HIT abaixo).
```

<a id="z-ground"></a>
## `Z_GROUND`

```
O nó da partida nasce com z_index -3 (ver cena1.tscn/cena2.tscn) e todo
efeito filho herda isso como base. Os três degraus que as receitas usam:
 Z_GROUND (1 → -2 efetivo): ABAIXO dos corpos de tropa (troop_body_layer,
   z 2) — poça, rachadura, anel de chão, marca queimada;
 Z_HIT (3 → 0 efetivo): ACIMA das tropas e abaixo do herói (hero_layer,
   z 5) — o estouro em cima de quem levou o golpe;
 Z_SKY (6 → 3 efetivo): acima de TUDO no tabuleiro — só pro que vem do céu
   (meteoro do Infernal) e precisa passar por cima do próprio herói.
Z_GROUND/Z_HIT são os mesmos números que game._spawn_missile_impact_effect
e troop_abilities._spawn_gamma_wave_effect já usam.
```

<a id="hero-pos"></a>
## `hero_pos`

```
Onde o HERÓI está agora, em pixel. Sai da posição CONTÍNUA guardada no
estado (col/row são float — ver HeroUltimateSystem), não da célula
arredondada: desde 2026-08-31 (2ª rodada de ajustes do usuário — "que acha
da gente deixar o herói solto aí? sem esse movimento travado?") ele desliza
livre pela lane em vez de pular de grid em grid, e o efeito tem que nascer
onde ele REALMENTE está, não na casinha mais próxima.
```

<a id="troop-pos"></a>
## `troop_pos`

```
Onde ESTA tropa está desenhada agora. Passa por game._troop_visual_row (e
não por troop.lane cru) porque na lane larga a tropa escorrega entre as
duas fileiras centrais — mirar a lane crua faria o efeito nascer meia
célula fora do corpo dela.
```

<a id="spawn"></a>
## `spawn`

```
Nasce um efeito de tiro-único no ponto pedido. TODA cena de VFX deste
projeto se autodestrói sozinha (ver imp_burst.gd, ground_slam_effect.gd,
explosao_fogo.gd…) — ninguém precisa guardar referência nem dar queue_free.

A POSIÇÃO entra ANTES do add_child de propósito: os emissores desas cenas
são de espaço GLOBAL (local_coords desligado) e soltam tudo num sopro só
dentro do próprio _ready. Com o nó entrando na árvore ainda em (0,0),
metade do respingo nasce no canto do mapa — foi exatamente o bug do splat
do Slime em 2026-08-26 (ver projectile_slime.gd).
`size` multiplica a escala do nó inteiro (2026-08-31, pedido do usuário:
"os efeitos, como os caixões, as gosmas, acho q deveria ser maiores,
aumente em 3x"). Escala do NÓ e não campo interno de emissor: nenhuma
destas cenas usa local_coords desligado, então a escala do nó cresce o
desenho E o espalhamento juntos — mexer só no tamanho da partícula deixaria
um respingo grande espremido na área pequena de antes.
`apply_color`: recolore o efeito chamando `.apply(cor)` (o anel de choque
das 4 receitas de ultimate usa este método pra virar da cor do herói) DEPOIS
do add_child — as 4 receitas chamavam isso à mão até 2026-09-03; entrou
aqui pra o registro de rede (ver _record abaixo) saber a cor certa também.
Transparente (alfa 0, o padrão) = não recolore.
```

<a id="spawn-ex"></a>
## `spawn_ex`

```
Igual a spawn(), mas define PROPRIEDADES do nó ANTES do add_child — pra
cenas cujo _ready() já lê esse valor pra se montar (mesma armadilha do
comentário acima, só que com um campo de dados em vez da posição): a onda
do Orc lê `direction`, a onda do Infernal lê `direction_x`, o respingo do
Slime lê `tint`/`impact_scale`. Setar isso DEPOIS do add_child deixaria a
onda sem direção, o respingo sem cor — cada cena já dispara sozinha dentro
do próprio _ready.
```

<a id="record"></a>
## `_record`

```
Repasse pra rede (item 4/18 da fila — ver CLAUDE.md "padrão 2/4"): as 4
receitas de ultimate de herói rodam só no HOST (`_process_ticks`), então
sem isto o cliente nunca via NENHUM efeito delas — só o dano, via HP
sincronizado. No-op fora do host (`game.net_match` nulo no solo, ou
`NetMatch.record_ultimate_fx` recusa sozinho quando `role != "host"`).
```

<a id="spawn-after"></a>
## `spawn_after`

```
Igual a spawn(), com `delay` segundos de atraso. O timer é do SceneTree, ou
seja, anda no tempo do jogo — durante o congelamento dramático ele segura
junto com o resto do mundo, que é o certo aqui (o efeito atrasado não deve
estourar no meio de um quadro parado).
```

<a id="spawn-if-alive"></a>
## `_spawn_if_alive`

```
Metade de dentro do spawn_after: a partida pode ter sido trocada de cena
no meio do atraso (sair da partida durante o golpe), e aí não existe mais
nem `game` nem árvore pra pendurar o efeito.

NÃO chama spawn() — repetiria o registro de rede: spawn_after() já
registrou o evento UMA VEZ, com o atraso embutido (`dl`), antes mesmo do
timer começar a contar. Se chamasse spawn() aqui de novo o cliente veria
DOIS eventos pro mesmo efeito — um adiado localmente por `dl`, outro
imediato quando este timer (que só existe no host) vencesse.
```

<a id="knockback"></a>
## `knockback`

```
Tranco pra TRÁS na tropa (pro lado do núcleo DELA, desfazendo o avanço).
Reaproveita as chaves "knockback_*" genéricas que TroopMovement._move_troops
já sabe deslizar sozinho — mesmo mecanismo da cacetada da arma do Orc (ver
troop_combat_weapon_smash.gd) e do Míssil Arcano do Lich.
```

<a id="hit-hop"></a>
## `hit_hop`

```
Pulinho de quem foi pego por uma onda que veio VARRENDO o chão — as mesmas
chaves "hit_hop_*" que o slam do Gnoll de Pedra já usa (ver
troop_abilities._resolve_splash_impact / ts._update_troop_visual_node): o
corpo é jogado pro alto e empurrado no sentido da onda. `delay` existe
porque a crista leva um tempo pra CHEGAR em quem está mais longe — todo
mundo pular junto no frame do golpe entrega que o dano foi instantâneo.
```
