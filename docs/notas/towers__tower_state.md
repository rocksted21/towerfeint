# Notas de `scripts/towers/tower_state.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
tower_state.gd — pedaço de tower_system.gd (quebra de 2026-09-09): as
PERGUNTAS sobre uma torre que já existe. Que nível ela tem, quanto custa
subir, qual slot/arquétipo ocupa, que tropa ela cospe, se está calada, se
dá pra capturar ou profanar, e a tabela final de stats (o `_tower_stats`
que soma nível + arquétipo + variante + buffs).

Só LÊ estado — nada aqui muta a partida. É o módulo que quase todo mundo
consulta, por isso continua inteiro exposto pela fachada.
```

<a id="tower-level"></a>
## `_tower_level`

```
Teto 3 pra TODA torre de jogador — construir e evoluir nunca passa disso. O
Altar/Forja central é a exceção: ele sobe sozinho por agenda (ver
game.NEUTRAL_TOWER_EVOLVE_BEATS) e vai até
game.NEUTRAL_TOWER_MAX_LEVEL (4, na virada 100).
```

<a id="tower-upgrade-cost"></a>
## `_tower_upgrade_cost`

```
`from_level` (pedido do usuário 2026-09-01, ver _tower_upgrade_effective_
level): default -1 lê o nível ATUAL, igual sempre foi. Pré-agendar o
PRÓXIMO upgrade enquanto o de agora ainda está evoluindo precisa do preço
do nível seguinte ao que essa torre vai virar quando terminar — que
game.tower_levels ainda não reflete — por isso quem chama passa o nível
efetivo já calculado.
```

<a id="tower-upgrade-effective-level"></a>
## `_tower_upgrade_effective_level`

```
Nível "efetivo" de uma torre pra fins de PRÉ-AGENDAR o upgrade seguinte
(pedido do usuário 2026-09-01: clicar na própria torre que já está
evoluindo deve abrir o menu normal, oferecendo agendar o upgrade
SEGUINTE). Enquanto o upgrade atual está em andamento, game.tower_levels
ainda não subiu — só sobe de verdade em ritual_system._complete_project,
quando a barra bate 100%. Sem este +1, o menu (e a ordem agendada)
cobrariam o preço do upgrade ATUAL de novo, em vez do preço certo do
próximo nível.
```

<a id="bloco-5"></a>
## `bloco-5`

```
TORRE AINDA EM CONSTRUÇÃO (pedido do usuário 2026-09-01, ver
_tower_upgrade_effective_level/tower_context_menu.own_active_build_
here): o arquétipo só entra em game.tower_archetypes quando o projeto
COMPLETA (ver ritual_system._complete_project) — antes disso, quem sabe
o que está sendo erguido ali é só o próprio projeto ("slot" vem de
order_planning._plan_at, ramo "tower"). Sem isto, pré-agendar o upgrade
de uma torre ainda subindo lia o fallback por FILEIRA (pensado só pras
3 torres neutras do mapa) e podia calcular preço/variante do arquétipo
ERRADO.
```

<a id="tower-troop-type"></a>
## `_tower_troop_type`

```
O tipo da tropa vem do dono da torre + do arquétipo escolhido ao construir
(ver game.HERO_TROOP_ROSTER e game.tower_archetypes) — nunca do nível. Evoluir a
torre deixa a mesma tropa mais forte (ver game.TOWER_LEVEL_STATS), não troca
de unidade. A exceção é a Forja capturada: seu reforço usa o `melee_base` do
herói que a capturou, enquanto o disparo do Altar continua especial.
```

<a id="bloco-7"></a>
## `bloco-7`

```
Torre neutra pré-colocada (Forja) capturada: o reforço passa a ser a tropa
`melee_base` do herói que tomou a torre. O disparo continua sendo o Altar do
Demônio (ver `_tower_fire_once`), mas não se deve reutilizar essa identidade
especial para o corpo do reforço. `game.captured_towers` só tem cells que
nasceram "neutral" (ver `_is_capturable_tower`), nunca torre construída normal.
```

<a id="bloco-8"></a>
## `bloco-8`

```
PROTEÇÃO ANTI-CAPTURA (ver game.capture_immune_towers /
_tick_capture_immunity): torre que acabou de trocar de dono fica
blindada por CAPTURE_IMMUNITY_BEATS turnos, pros dois lados — sem isso
vira cabo de guerra, o mesmo alvo mudando de mão toda virada.
```

<a id="rival"></a>
## `rival`

```
RIVAL já capturando ESTA torre (ver ritual_system._project): o leilão
(_is_capture_contest) só nasce quando os dois ritais começam NA MESMA
batida — chegando depois, meu herói corre pra lá e só alcança o rival
numa barra que ele já vinha enchendo sozinho havia turnos, perdendo
sempre (reportado pelo usuário 2026-08-31: "eu fico 1 turno atrás dele
já capturando"). Em vez de deixar escolher uma ação fadada a perder,
tira CAPTURAR do menu pra essa torre — só INTERROMPER resta, que É a
resposta certa a um rival que já está capturando.
"feint_capture" entra no bloqueio pelo MESMO motivo que entra no
REVEAL_VERBS sem marca de blefe (ver reveal_phase._reveal_entry): pro
lado que está OLHANDO, captura real e blefe de captura são idênticos —
se só a real desabilitasse o botão, o botão viraria um detector de
blefe.
```

<a id="portal-team"></a>
## `portal_team`

```
Uma torre capturada mantém a natureza de objetivo de captura, mesmo quando
está nas mãos do rival; somente torres realmente construídas podem ser
profanadas. A torre NEUTRA (Altar central) nunca é profanável — ela é
disputada por CAPTURA (pedido do usuário 2026-08-30: o botão Profanar no
menu dela não fazia sentido).
PORTAL da faixa de virada (2026-09-01, ver comeback_lane_system.gd): não é
torre e não está em game.towers, mas é profanável pelo mesmo caminho e pelo
mesmo preço — é a única jogada que existe contra o fluxo da faixa. Reusa o
game.disabled_towers de sempre pra contagem (ver _tick_disabled_towers), e
_complete_project não precisou saber de nada disso.
```

<a id="bloco-11"></a>
## `bloco-11`

```
O nerf de alcance de 1 grid pra torre central (Balanceamento 2026-08-21)
saiu em 2026-08-22 (pedido do usuário: "torre neutra estava desativada"
— capturada, ela nunca achava alvo dentro de 1 célula e ficava muda pro
resto da partida). Ela agora usa o alcance normal do arquétipo, igual
qualquer outra torre, uma vez capturada.
O -1 grid que a torre de caixão do vampiro (slot "alcance") tinha desde
2026-08-27 saiu na padronização de alcance de 2026-08-30: hoje todo
arquétipo tem o mesmo quadrado, sem exceção por herói (ver
game.TOWER_RANGE_CELLS / _tower_reaches).
```

<a id="bloco-12"></a>
## `bloco-12`

```
Torre neutra pré-colocada capturada: sempre dispara como Altar do
Demônio (ver _tower_fire_once, mesmo game.captured_towers.has(cell)),
não importa o herói de quem capturou nem a fileira dela (aqui é
melee_especial, não melee_base) — a cadência precisa bater com esse
mesmo atalho, senão ela herdava o cooldown genérico de 1.5s.
```

<a id="bloco-13"></a>
## `bloco-13`

```
Cadência própria do Núcleo de Runas (game.INFERNAL_SPECIAL_STATS) em vez
do cooldown_multiplier genérico do arquétipo — sempre "shots": 1
porque a rajada de N caixões é toda resolvida DENTRO de um só
_tower_fire_once (_infernal_special_fire), não pela fila genérica de
tiros da torre. Era "hero == vampire" (o Núcleo é a cena do
Vampire); 2026-08-27 o Núcleo de Runas virou o especial do INFERNAL
(ver "especial" em tower_scenes.gd) — a cadência segue a CENA/
MECÂNICA, não o herói, então o gate trocou junto.
```

<a id="bloco-14"></a>
## `bloco-14`

```
Olho do Beholder / kamehameha (é o hero VAMPIRE que tem essa cena, ver
comentário do branch "infernal"+"especial" acima — os dois especiais
foram trocados em 2026-08-27). Cooldown TRIPLICADO em cima do genérico
de arquétipo (pedido do usuário 2026-08-28: "não quero que fique
soltando toda hora, tem que demorar e ser forte" — o dano vem
triplicado do mesmo pedido, mas isso é lido direto em
infernal_tower.gd). Esta torre não dispara mais pelo relógio genérico
de baixo (ver InfernalTower._update_vampire_beholder_casts/_tower_update_
attacks) — o valor aqui virou o DESCANSO entre disparos, não a duração
da carga (bug 2026-08-28: "o inimigo passou reto e ela nem atirou" —
usar esse número já triplicado como tempo de CARGA fazia a tropa sair
do alcance antes do kamehameha sair; a carga em si agora é curta e fixa,
ver InfernalTower.VAMPIRE_BEHOLDER_CAST_DURATION).
```

<a id="bloco-15"></a>
## `bloco-15`

```
Lápide (nerf 2026-09-08): não corre mais no relógio genérico — dispara 1x
por virada (ver TowerCombat._vampire_grave_beat_fire). `stats.cooldown`
fica com o default do nível, sem uso prático (a torre nem entra na fila
de tiro do relógio, ver o skip em _update_tower_attacks).
```

<a id="bloco-16"></a>
## `bloco-16`

```
Cadência própria pedida pelo usuário (2026-08-21, disparo tava rápido
demais): "shot_cooldown" de game.VAMPIRE_RANGED_STATS vira o cooldown da
torre, sempre 1 tiro por rajada — o nível 3 alterna entre "tiro1"/
"tiro2" a cada rajada (ver _vampire_ranged_fire), então cada marcador
individual acaba disparando na metade da frequência da torre.
```

<a id="bloco-17"></a>
## `bloco-17`

```
Slime: cadência própria pelos mesmos dois motivos das do vampiro — a
rajada inteira é resolvida DENTRO de um só _tower_fire_once (área/
spawn, ver slime_tower.gd), então "shots" é sempre 1, e o
cooldown_multiplier genérico do arquétipo especial não se aplica a uma
torre que também põe tropa em campo.
```

<a id="bloco-18"></a>
## `bloco-18`

```
Poça Pegajosa (melee_base): nerf 2026-08-30 (pedido do usuário — "ta
multishot, cooldown rápido, pegando em área"). Ela é a única torre do
Slime que acerta TODO MUNDO no alcance a cada rajada (ver
SlimeTower._slime_pool_fire) mas até aqui disparava na cadência
genérica de 1.5s, igual a uma torre single-target qualquer — mesma
folga que a Catapulta/Núcleo já tinham por fazer área/spawn.
```

<a id="bloco-19b"></a>
## `bloco-19b`

```
Entrada da Caverna (orc, especial) SAI antes de "A RÉGUA" (BASELINE),
não depois — bug achado 2026-09-18 (usuário: "no nível 1 tá puxando um
monte, cooldown rápido"). O bloco original ficava depois de
`if BASELINE.applies(hero): ... return stats`, e como BASELINE.applies
é true pros 4 heróis por padrão, o `return stats` dela saía primeiro:
todo especial de herói (inclusive a Caverna) tomava o cooldown FIXO
`especial_cooldown` (2.4s) do tower_baseline_tuning.tres, ignorando
ORC_CAVE_STATS por completo — a torre puxava sempre a 2.4s, não importa
o nível (7/5/5 pretendido). A régua serve pra especiais de DANO (Núcleo
de Runas, Beholder, Núcleo do Slime); a Caverna não é dano, é "pulls"
escalando por nível com respiro (ORC_CAVE_SECOND_PULL_DELAY) — não cabe
no molde da régua, então sai ANTES dela, igual a torre neutra capturada
logo acima. Ver data__tower_stats.md#orc-cave-stats.
```

<a id="bloco-19"></a>
## `bloco-19`

```
Golem de pedra (orc, alcance): sem esta linha ela caía no cooldown
genérico de TOWER_LEVEL_STATS (1.5/1.0/1.0) igual qualquer torre sem
cadência própria — só que ela sempre solta 2 pedregulhos por rajada
(ver _orc_boulder_targets, 2 alvos fixos), então na prática saía dano
em dobro NA MESMA cadência das torres de tiro único dos outros heróis.
Pedido do usuário 2026-08-31 ("alcance tá muito forte"): cooldown
dobrado, mantendo dano e os 2 alvos por rajada.
```

<a id="bloco-20"></a>
## `bloco-20`

```
Fornalha de Ossos (infernal, melee_especial): 1 rajada por recarga,
sempre. Sem isto o nível 3 herdaria "shots: 2" de TOWER_LEVEL_STATS e
dispararia a rajada INTEIRA duas vezes seguidas — quem escala aqui é
a quantidade de borbulhas DENTRO da rajada (ver "shots" em
game.INFERNAL_CAULDRON_STATS), não o número de rajadas.
```

<a id="bloco-21"></a>
## `bloco-21`

```
CADÊNCIA: o cooldown genérico (1.5/1.0/1.0s), inteiro.

Em 2026-09-02 ele era dividido por 3 (pedido do usuário na época:
"single target e mto baixo o dano e devagar... pode triplicar o atk
speed dela"). Em 2026-09-05 a divisão SAIU — a torre deixou de ser
single target naquele mesmo dia: cada rajada agora alaga várias
células e o chão fica queimando por segundos depois (ver
InfernalCauldronPools). Com o /3 ainda de pé, o campo inteiro virava
poça e as poças novas caíam antes das velhas secarem. Pedido do
usuário: "diminua o cooldown do ataque 3x, está muito rápido".
```

<a id="bloco-22"></a>
## `bloco-22`

```
Diabrete (infernal, alcance): virou sopro contínuo de curto alcance
(pedido do usuário 2026-08-25) — cadência curta em vez do cooldown
genérico de arquétipo (game.INFERNAL_IMP_COOLDOWN, ver tower_stats.gd
pra explicação de por que não é literalmente 0).
```

<a id="bloco-23"></a>
## `bloco-23`

```
Bastião (melee_base, não-vampiro/infernal): balanceamento 2026-08-21 —
1 tiro, 1 alvo (ver game.TOWER_ARCHETYPE_STATS.melee_base target_mode
"nearest"), cooldown fixo de 1s em todo nível, em vez de herdar
1.5s/1.0s/1.0s de game.TOWER_LEVEL_STATS.
```

<a id="bloco-24"></a>
## `bloco-24`

```
Cuspidor Ácido (slime, melee_especial): mesmo motivo dos Ossos
Amaldiçoados do Infernal acima — sem isto o nível 3 herdava "shots: 2"
de TOWER_LEVEL_STATS e cuspia duas vezes seguidas, a segunda mirando o
alvo já recalculado (ou nenhum), o que fazia o respingo "sobrar" longe
de qualquer inimigo (queixa do usuário 2026-08-26, "efeito duplicado").
Cadência própria (2026-09-01, buff pedido pelo usuário: "dano
baixíssimo, cooldown baixo, injogável") — sem isto ela herdava o
cooldown genérico de TOWER_LEVEL_STATS (1.5/1.0/1.0s) em vez do
"shot_cooldown" 2x mais rápido de game.SLIME_ACID_STATS.
```

<a id="is-support-slot"></a>
## `_is_support_slot`

```
Torre cujo trabalho é BUFFAR aliado, não atacar — as duas melee de todo herói
MENOS o Infernal, cujas melee miram o inimigo (ver _tower_fire_once, que
desvia infernal/melee_base e infernal/melee_especial antes de chegar em
_tower_support_fire). É a lista que continua trabalhando durante o APAGÃO.
```
