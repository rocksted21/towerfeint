# Notas de `scripts/troops/troop_reach.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
troop_reach.gd — o ALCANCE e o ENGAJAMENTO (quebra de troop_combat.gd,
2026-09-09). As perguntas de distância que a mira faz antes de escolher
alvo: a formação quebrou? a tropa está travada? divide faixa de combate com
o inimigo? está na mesma lane? passou do alcance no eixo x? qual o alcance
de ataque desta tropa, e ela é de longe ou de linha de frente?

As consts de alcance (MELEE_SUPPORT_REACH, ESPECIAL_REACH_BONUS,
FORMATION_BROKEN_DURATION…) FICARAM na fachada de propósito: código de fora
lê `TroopCombat.<CONST>` direto.
```

<a id="formation-is-broken"></a>
## `_formation_is_broken`

```
"formation_broken" (2026-08-29, manobra de flanco do melee elite — ver
TroopMovement._start_flank_maneuver): um grupo cercado pelas costas continua
brigando e BLOQUEANDO normalmente. O que ele perde é ser ESCUDO: enquanto o
prazo corre ele deixa de contar como linha de frente pros próprios aliados
(ver TroopMovement._standoff_limit), então o alcance/especial que se escondia
atrás dele fica exposto. É a "quebra de formação" pedida pelo usuário.

NÃO entra em _troop_is_blocked, e isso é o ponto todo: até 2026-08-29 entrava,
e o efeito colateral era absurdo — o grupo flanqueado virava fantasma pra
TODO MUNDO, inclusive pro elite que acabou de rodeá-lo. O usuário viu
exatamente isso: "ele flanqueia e continua andando, esquece o combate". Quem
acabou de cercar alguém tem que ficar ali batendo.
```

<a id="enemy-ranged-troop-exists"></a>
## `_enemy_ranged_troop_exists`

```
Existe ALGUMA tropa de alcance inimiga viva pra caçar (ver "haunting"
em ts._move_troops) — não importa a distância ainda, só se vale a pena
virar espectro. Sem isto, um Fantasma sem alvo nenhum atravessaria a linha
de frente inteira rumo ao núcleo à toa.
```

<a id="same-lane"></a>
## `_same_lane`

```
Engajamento direto (mirar, bloquear marcha, formar zona de combate) agora
exige a MESMA lane — cada lane briga só com ela mesma (pedido do usuário
2026-08-26). _shares_combat_band (±1 lane) continua valendo só pra
splash/AoE que atravessa lane de propósito (ver _resolve_imp_impact_zone).
```

<a id="is-engaged"></a>
## `_is_engaged`

```
Altura REAL da tropa em fileiras. game._troop_visual_row e o unico lugar do
jogo que converte lane+wide_offset em fileira (inclusive os casos especiais
de intro/outro), entao combate le dali em vez de refazer a conta.
Tem inimigo dentro do alcance de ataque? E o "estou lutando" do jogo; a marcha
usa o resultado para saber se deve congelar a altura (ver
TroopMovement._drift_inside_wide_lane). A busca O(n²) é atualizada a 10 Hz,
distribuída pela fase estável da tropa; a posição e a marcha continuam por frame.

Usa _troop_attack_reach (nao _troop_range) de proposito: quem esta na
segunda fileira ALCANCA o inimigo e portanto esta lutando, mesmo sem estar
encostado nele.
```

<a id="out-of-reach-x"></a>
## `_out_of_reach_x`

```
Distancia de combate agora e EUCLIDIANA de verdade, nos dois eixos
(2026-08-29, campo unico — ver FIELD_LANE em arcane_feint_match.gd). Antes
era |dx| mais uma penalidade fixa por lane inteira de diferenca: dentro da
mesma lane a altura simplesmente NAO CONTAVA, porque a lane tinha 2 fileiras
e todo mundo acabava na mesma linha de qualquer jeito.

Num campo de 4 fileiras isso quebraria tudo: dois inimigos em cantos opostos
do campo, no mesmo x, contariam como distancia ZERO e se acertariam de longe.
Contando os dois eixos, quem esta do LADO ou ATRAS entra no alcance como
deve, e quem esta do outro lado do campo fica de fora — que e o que faz
flanquear significar alguma coisa.
PENEIRA BARATA DE DISTÂNCIA (2026-09-07, queda de FPS no late game).
_combat_distance é chamada O(n²) vezes por quadro, e o caro dela não é a
raiz: é _troop_row, que passa por game._troop_visual_row DUAS vezes (vários
get em Dictionary, comparação de string do intro/outro e _lane_row_span).

|dx| sozinho já é um PISO da distância euclidiana — se ele estoura o
alcance, a distância real estoura também, sem precisar da fileira. No campo
único (cena2) a lane inteira é a mesma, então a esmagadora maioria dos pares
é reprovada exatamente aqui, e o resultado é IDÊNTICO ao de antes: isto não
muda nenhuma decisão, só evita calcular o que já se sabe que vai falhar.
```

<a id="reach-jitter"></a>
## `_troop_range` — `reach_jitter` (2026-09-18)

```
─── O PEDIDO ───
"o que to sentindo que ta acontecendo de bagunça é que quando eles brigam é
no meio da lane... sempre! daí vira um monte de briga." Os dois lados marcham
na mesma velocidade e param no mesmo alcance, então o encontro nasce sempre
como uma linha reta no mesmo x — toda virada empilha ali de novo. Jitter foi
o caminho escolhido antes de mexer em lane/zona (mudança grande, avaliada e
adiada — ver conversa 2026-09-18).

─── A REGRA ───
Cada tropa nasce com `reach_jitter` própria (troop_spawn.gd, randf_range(-0.25,
0.25) células, mesmo espírito do `converge_jitter` que já existia pra altura).
`_troop_range` soma isso ao alcance real: quem tem jitter negativo para mais
perto do alvo, quem tem positivo para mais longe — a "parede" de combate vira
uma faixa serrilhada em X em vez de um poste único.

─── REDE ───
Decidido no spawn, só o host usa pra calcular `x`/`wide_offset` — client só
recebe a posição resultante. Mesmo tratamento de `converge_jitter`:
`reach_jitter` entra em `NetMatch._SKIP_KEYS`, nunca viaja no retrato.
```

<a id="ranged-slot-range"></a>
## `RANGED_SLOT_RANGE`

```
Alcance (em GRIDS) de toda tropa do slot ALCANCE — 4.0 desde
2026-09-18, a pedido do usuario: "o range que estava no ATOLEIRO eu
quero padrao pra tropa Alcance, ou seja tamo mudando a raiz da
tropa".

Era o que a variante ATOLEIRO fazia com range_mult 2.0 em cima do
"range": 2.0 do registry. Virando raiz, o eixo do arquetipo
DISTANCIA deixa de ser "quem chega mais longe" e passa a ser
cadencia/pancada/apoio — e as 4 variantes do slot ficam todas com
range_mult 1.0, igual a gramatica das torres (a mesma forma de
alcance pros 6 herois).

E um PISO, aplicado em _troop_range so pra tropa do slot "alcance"
que seja "ranged". Cada tropa continua com o "range" dela no
troop_registry.gd: o corpo a corpo, o bumerangue de 3.0 do Vampiro,
o boulder_range do Gnoll de Pedra. Quem tiver um "range" maior que o
piso mantem o proprio.

NAO mexe no alcance da TORRE (TOWER_RANGE_CELLS.alcance continua 4
celulas de quadrado): quem atira mais longe e a tropa cuspida, nao a
construcao — mesma separacao que a ATOLEIRO ja respeitava.
```

<a id="direct-troop-combat"></a>
## `direct-troop-combat`

HERÓI FAZENDO SKILL não briga (2026-09-28). Zarak conjurando o CHAMADO fica
parado na lane larga (`hero_skill` na tropa-herói, ver hero_skills.gd), mas
nada nesta função nem em `TroopPairing._eligible`/`TroopBandDodge.active`
excluía ele — um inimigo marchando pela mesma faixa engatava par de briga
nele, disputava vaga, dodge-desviava dele etc. Sintomas relatados: o herói
"ficava se mexendo" mesmo com a animação de conjurar travada (era o
`TroopPairing.hold`/`TroopBandDodge._steer` empurrando a posição durante a
briga real) e a fala/raio da conjuração sumia no meio (o combate de verdade
interrompia o que devia ser um ritual parado, sem alvo).

`_direct_troop_combat_allowed` é o funil certo: `_nearest_enemy_in_attack_range`
(mira de ataque, corpo a corpo e à distância) e `TroopReach._is_engaged`
passam por aqui antes de qualquer coisa. Um `troop.has("hero_skill")` de
qualquer lado do par barra os dois PRIMEIRO, antes de `_same_lane`/grid —
mais barato e fecha a porta pra melee e ranged juntos. `TroopPairing._eligible`
e `TroopBandDodge.active` ganharam a mesma trava (pairing/dodge não passam
por esta função). Só afeta o modo SKILL: o herói do ULTIMATE (`hero_lane_team`
sem `hero_skill`) continua brigando de verdade, que é o design dele (ver
cabeçalho de hero_lane_unit.gd).
