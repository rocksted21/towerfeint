# Notas de `scripts/towers/tower_combat.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
tower_combat.gd — despacho e mira do TIRO de torre, tirado de tower_system.gd
em 2026-08-31 (mesma leva de tower_ghost/tower_context_menu; só
reorganização, nenhum comportamento mudou).

O que mora aqui: o laço por-frame que enfileira e solta as rajadas das
torres (_update_tower_attacks / _update_vampire_cannons / _queue_tower_volley),
a função que resolve UM tiro — escolha de alvo por arquétipo/variante e o
despacho pros módulos de herói (_tower_fire_once), a pontuação de ameaça
da variante CERTEIRO (_threat_score) e o ramo de SUPORTE das torres melee
(_tower_support_fire: escudo/arma/buff).

O que NÃO veio e continua em tower_system.gd: o voo do projétil
(_fire_tower_projectile & cia), a aplicação de dano (_apply_tower_hit/
_apply_tower_hit_stagger/_apply_tower_stagger/_tower_damage/_purge_dead_troops),
a Forja neutra (_update_forge_tower) e toda a geometria/stats. Chamadas a
elas levam `core.`; aos 4 módulos de herói, `core.vampire.`/`core.orc.`/
`core.infernal.`/`core.slime.`; ao suporte, `core.support.`; tudo que é da
partida, `game.`.

Quem chamava `game.tower_system._update_tower_attacks(...)` (ou
_tower_fire_once / _tower_support_fire / _threat_score / _queue_tower_volley)
de fora continua sem mudar nada — tower_system.gd guarda um repasse de 1
linha pra cada.
```

<a id="bloco-2"></a>
## `bloco-2`

```
APAGÃO TOTAL (ver game.arcane_blackout_beats): durante o evento o lado
apagado não ATIRA — nem a fila genérica, nem canhão do Vampiro, nem cast
do Beholder. Os RELÓGIOS de tiro congelam junto (o `continue` abaixo já pula
o decremento), então quando volta não sai uma salva sincronizada. Os
reforços NÃO passam por aqui, seguem saindo em _spawn_tower_reinforcements,
e as torres de SUPORTE continuam vestindo/armando aliado (_is_support_slot
logo abaixo) — o apagão cala o tiro, não o buff.
GERADOR (2026-09-03, ver blackout_shield.gd): o apagão deixou de ser um
estado do TABULEIRO e virou um estado POR TIME — quem religou o gerador
atravessa a virada atirando. Por isso não existe mais um `blackout` só
aqui em cima: cada torre pergunta pelo dono dela (game.blackout_hits).
Cada torre só entra novamente na fila quando a rajada anterior terminou.
Isso limita a fila a, no máximo, dois tiros pendentes por torre.
```

<a id="support-slot"></a>
## `support_slot`

```
APAGÃO: as torres de SUPORTE continuam trabalhando (2026-08-30, queixa
do usuário: "o apagão está desligando os buffs dos orcs? isso não pode
acontecer, tira totalmente a força deles"). O apagão sempre foi "só o
tiro cala" — mas o Bastião e o Brutamontes do Orc não atiram: eles
VESTEM e ARMAM a tropa aliada, e essa é a identidade inteira do
exército. Silenciá-los apagava o Orc, não a defesa dele. Passam só as
torres cujo trabalho é buff (ver _tower_support_fire, que em apagão
roda no modo buffs_only e não solta nem dano nem invocação).
```

<a id="bloco-4"></a>
## `bloco-4`

```
Olho do Beholder (vampire, especial): saiu do relógio genérico —
pedido do usuário 2026-08-28 ("cast": detecta inimigo, carrega, só
então solta). Um timer cego que dispara não importa se tem alvo no
alcance não fazia sentido pra uma habilidade que precisa MOSTRAR a
carga só quando há alguém pra atingir — ver InfernalTower.
_update_vampire_beholder_casts, chamado logo abaixo.
```

<a id="bloco-5"></a>
## `bloco-5`

```
POÇAS DE LAVA da Fornalha de Ossos (ver infernal_cauldron_pools.gd). Fica
aqui, FORA do laço de tiro por torre, de propósito: uma poça continua
queimando quem pisa nela mesmo depois da torre que a criou cair — é chão
alagado, não um efeito pendurado na torre.
```

<a id="update-vampire-cannons"></a>
## `_update_vampire_cannons`

```
Canhão da Torre_Vampire_MeleeBase — tique próprio, à parte da invocação de
zumbi (1x por virada desde 2026-09-08, ver _vampire_grave_beat_fire). Cada
torre dessas tem seu relógio em _cannon_clocks; ao zerar, o canhão mira +
anima + atira (VampireTower._vampire_cannon_fire) e só então recarrega —
se não havia alvo no alcance, tenta de novo no próximo frame.
```

<a id="vampire-grave-beat-fire"></a>
## `_vampire_grave_beat_fire`

```
Chamado dos Mortos (Lápides, vampire melee_base) virou 1 invocação POR
VIRADA (nerf 2026-09-08, pedido do usuário: "sem cooldown, 1 zumbi por
nível, 1 zumbi por turno") em vez do relógio contínuo genérico — por isso
ela nunca entra em game.tower_attack_clocks (ver o skip em
_update_tower_attacks) e dispara direto daqui, chamada por
BeatCycle.start_beat() uma vez por virada, host-only (mesma simulação que
já cobre o resto do ciclo).
```

<a id="threat-score"></a>
## `_threat_score`

```
Pontua a "ameaça" de um grupo pra mira CERTEIRO (ver _tower_fire_once,
case "threat"): tropa do slot "especial" pesa mais que qualquer nível, o
nível pesa mais que a vida, e a vida é o desempate fino. Conforme os
grandes caem, o próximo maior vira o alvo sozinho.
```

<a id="bloco-9"></a>
## `bloco-9`

```
Torre neutra pré-colocada (game.neutral_tower_cell): é sempre o Altar do
Demônio, não importa quem capturou. Ela não "vira" torre do herói do
dono (pedido do usuário 2026-08-22, "nada de mudar o tipo da torre") —
sem este atalho ela cairia no despacho genérico por slot/herói logo
abaixo e, pra qualquer capturador que não seja o herói infernal,
viraria torre de SUPORTE (buffa aliado) em vez de atacar o inimigo.
game.captured_towers só tem cells que nasceram "neutral" (ver
_is_capturable_tower), então este check nunca pega torre construída
normalmente.
```

<a id="bloco-10"></a>
## `bloco-10`

```
Altar do Demônio (infernal, melee_base): sai ANTES do despacho genérico
de suporte logo abaixo porque, diferente de todo outro melee_base/
melee_especial (que mira ALIADO pra vestir/armar), esta torre mira
INIMIGO — não é suporte, é ofensiva (ver _infernal_altar_fire).
```

<a id="bloco-11"></a>
## `bloco-11`

```
Fornalha de Ossos (infernal, melee_especial): só a rajada de borbulhas
dela, NADA de suporte. Sai antes do despacho genérico logo abaixo pelo
mesmo motivo do Altar acima — as duas torres melee do Infernal miram
INIMIGO, não aliado. Chegou a chamar _tower_support_fire junto (armava
o aliado mais próximo e cuspia um projétil nele, igual à elite do Orc)
e o usuário cortou na hora em 2026-08-24: "não é pra fazer nada disso".
```

<a id="bloco-12"></a>
## `bloco-12`

```
"especial" trocado com o Infernal em 2026-08-27 (ver tower_scenes.gd):
quem escolhe Vampire tem a cena/mecânica do Olho do Beholder (era do
Infernal). 2026-08-28: essa torre não passa mais por aqui — saiu do
relógio genérico de tiro, ver InfernalTower._update_vampire_beholder_casts e o
"continue" em _update_tower_attacks logo acima dele.
```

<a id="bloco-13"></a>
## `bloco-13`

```
Alcance do Orc (2026-08-27): virou o Gnoll de Pedra jogando pedregulho
em vez dos 2 goblins alternando lança/machado (ver core.orc._orc_boulder_fire)
— cai antes do despacho genérico logo abaixo, senão ele saía como o
fallback "nearest" cru, sem o arco de arremesso nem a arte certa.
```

<a id="bloco-14"></a>
## `bloco-14`

```
Slime (2026-08-26, ver slime_tower.gd): a Catapulta estoura em área em
vez do tiro único da Sentinela, e o Núcleo cospe tropa junto com a
salva. As duas melee dele ficam em _tower_support_fire, logo abaixo —
elas continuam sendo torres de suporte de verdade (vestem/armam o
aliado), ao contrário das do Infernal.
```

<a id="shooter"></a>
## `shooter`

```
Torres de dois atiradores (hoje só a Torre_Orc_Alcance): UM goblin
por rajada, alternando (ver _tower_take_shooter). O projétil sai do
marcador dele em vez do centro da célula, e o corpo toca o ataque
virado pro alvo — `origin` continua sendo o centro da célula, que é
o que mede alcance/distância acima. Torre sem esses nós devolve {}
e cai no comportamento de sempre.
```

<a id="best-index"></a>
## `best_index`

```
CERTEIRO (variante da torre DISTÂNCIA): mira a MAIOR ameaça —
tropa "especial" primeiro, depois nível 3 > 2 > 1, vida como
desempate — e TRAVA nela até um dos dois morrer (ou ela sair
do alcance): pedido do usuário 2026-08-31, "vai ficar só
nele". Sem a trava (ver game.tower_certeiro_lock) o melhor
alvo era recalculado A CADA disparo, então dois grupos
empatados em pontuação podiam trocar de tiro em tiro sem
nenhum cair — o oposto de "certeiro". Identidade por
is_same, nunca `==` (dois grupos de stats iguais bateriam
por conteúdo).
```

<a id="tower-support-fire"></a>
## `_tower_support_fire`

```
`buffs_only` (2026-08-30): estamos no APAGÃO TOTAL. A torre continua vestindo
e armando o aliado — só isso —, e todo ramo que causa dano, invoca tropa ou
solta área fica de fora. É o que impede o apagão de apagar o Orc junto (ver
_is_support_slot e a queixa do usuário lá).
```

<a id="bloco-18"></a>
## `bloco-18`

```
Bastião do Orc (2026-09-02): escudo(s) ricocheteiam nos inimigos +
armor no aliado, os dois na MESMA rajada — ver OrcTower._orc_bastion_fire.
Os outros heróis que compartilham o melee_base genérico
(Natureza/ReinoHumano) continuam no caminho de baixo, sem mudança.
No apagão só o armor sai (é buff); o(s) escudo(s) são dano, calam.
```

<a id="bloco-19"></a>
## `bloco-19`

```
O soco do Brutamontes é dano, independente do buff — por isso roda
antes do early-return de ally_indices logo abaixo, que só faz sentido
pro fluxo de buff daqui pra frente (sem aliado no alcance não há o que
armar, mas o soco continua saindo se tiver inimigo no alcance).
```

<a id="bloco-20"></a>
## `bloco-20`

```
Torre elite do Orc: seleciona aliados que ainda não receberam a espada
desta torre, mais os que já a receberam num nível inferior. Cada ativação
equipa 1/2/3 aliados novos conforme o nível. A melhoria atualiza todas as
espadas anteriores, inclusive de aliados que já saíram do alcance. A espada
é única e persistente por tropa; o soco de _orc_brute_punch continua
independente do buff.
```

<a id="charge-stats"></a>
## `charge_stats`

```
`charges` define quantos aliados novos cada nível equipa por ativação:
1/2/3. A aparência e o bônus de dano da espada são escolhidos pelo nível
da torre; melhorias também atualizam soldados que já avançaram pelo mapa.
```

<a id="charge-stats-2"></a>
## `charge_stats`

```
Bônus de dano da espada persistente do Orc, escalonado pelo nível da torre
(ver TowerStats.ORC_WEAPON_CHARGE_STATS). A animação de contato coincide
com o dano do ataque normal e não remove a espada.
```

<a id="bloco-23"></a>
## `bloco-23`

```
A ESPADA primeiro: equipa ou troca a arte da arma persistente antes de
registrar o bônus de dano. Assim não há bônus sem o visual correspondente.
O rack guarda uma espada por tropa; melhorar a torre substitui a aparência
e o nível do item, sem empilhar armas ou consumir a espada num ataque.
```
