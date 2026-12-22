# Notas de `scripts/troops/troop_phalanx_aura.gd`

No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
troop_phalanx_aura.gd — a AMARRA da variante FALANGE (variante da
ESPECIAL, 2026-09-18).

DE ONDE VEIO: a FALANGE era a 4a variante do PORRADA, e o usuario
apontou a redundancia com a MURALHA — "elas sao quase uma
redundancia... o interessante seria colocar a falange na tropa
especial, dando bonus de defesa, pq ai daria pra montar uma build
tank".

A TENTATIVA QUE FALHOU (mesma data, algumas horas antes): aura de
raio — quem estivesse a 2,2 grids da falange sofria 30% menos dano.
Em jogo nao acontecia nada. O usuario: "ele eh mto lento, nao
consegue buffar, ele fica mt atras... a outra lane ou ja morreu ou
andou, e ta longe". O bloqueador e a peca mais lenta do jogo e nasce
atras de todo mundo: medir DISTANCIA a partir dele e garantir que
ele nunca alcance ninguem. A distancia saiu da conta.

A REGRA DE HOJE: enquanto a falange esta viva, ela ENGOLE 30%
("phalanx_damage_share") de todo golpe que os aliados DAQUELA LANE
levam, onde quer que eles estejam. A vida alta do bloqueador vira o
pool de vida da lane inteira — e por isso a build tank tem um preco
real: quem mata a falange primeiro derruba a lane toda de uma vez.

ORDEM NA CONTA: a fatia sai ANTES da defesa da vitima, no mesmo
ponto do desvio do Chefe Slime (_damage_group). O que ela come nao e
"dano que passou pela armadura do outro", e golpe redirecionado no
ar. O golpe redirecionado entra nela com allow_share false: nao pode
ser redirecionado de novo, nem por ela mesma nem pelo Chefe.

CUSTO: _damage_group e o funil de TODO dano do jogo e nao pode
varrer nada. Descobrir QUEM e a falange de cada lane e uma varredura
de 2 Hz (SCAN_INTERVAL, prazo contado pelo TroopCombat, que guarda o
mapa em phalanx_by_lane); o golpe so faz uma busca de chave
"time|lane", O(1).
```

<a id="scan"></a>
## `scan`

```
Mapa {"time|lane": tropa} das falanges VIVAS. Uma por lane de
propósito: a especial ja tem teto de 1 viva por lane (ver
TowerReinforcements), entao a ultima encontrada e a unica que existe.
Refeito a cada 0,5s — uma falange que morre continua no mapa por no
maximo meio segundo, e por isso `absorb` reconfere o _group_count
antes de mandar o dano pra ela.
```

<a id="absorb"></a>
## `absorb`

```
Devolve quanto a falange da lane engoliu do golpe (0.0 quando nao ha
falange viva naquela lane, quando a vitima E a propria falange —
seria recursao — ou quando o share da 0).

O ELO VISUAL (pedido do usuario: "com um indicativo visual que ela
sofreu dano pela tropa"): a absorcao carimba na falange de ONDE veio
o golpe ("phalanx_bond_from") e ate quando o elo fica aceso
("phalanx_bond_until", BOND_FLASH_SECONDS = 0,35s). Quem desenha e
TroopVisuals._sync_phalanx_line, lendo so esses dois campos — a
versao antiga da funcao varria game.troops TODO FRAME atras do par
na outra faixa. O elo apaga junto com o prazo e casa com o numero de
dano que sobe da cabeca dela no mesmo instante: e a leitura de "a
vida DELA pagou isso".
```
