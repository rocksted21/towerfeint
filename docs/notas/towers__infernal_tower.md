# Notas de `scripts/towers/infernal_tower.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
infernal_tower.gd — habilidades do Infernal e implementação do Olho do
Beholder usado pela especial do Vampire, tiradas de tower_system.gd no split de 2026-08-24
(o arquivo tinha passado de 2200 linhas, ver REFACTOR_NOTES.md).
⚠ DONO ATUAL (troca de 2026-08-27, confirmada 2026-09-08): o Olho do
Beholder deste arquivo (VAMPIRE_BEHOLDER_*, _vampire_beholder_fire) é a
torre ESPECIAL da **VELARA (vampire)**, não do Infernal. A especial do
Infernal gera Lich pelo roster; sua implementação visual é o Núcleo de
Runas, que fica no módulo vampire_tower.gd.
O balanceamento segue `INFERNAL_SPECIAL_STATS`. Ver o branch de `hero` em
tower_combat.gd — o
nome do arquivo e o prefixo da const são do dono ANTIGO.

`core` é a referência de volta pro TowerSystem (a fachada que junta os 4
módulos + o core, ver tower_system.gd) — usado sempre que este arquivo
precisa chamar algo que mora no core ou em outro módulo (ex.:
core._tower_level, core._fire_tower_projectile, core.support._apply_
weapon_buff). `game` é a referência de volta pro Node2D da partida —
mesmo padrão de sempre (troops, tower_nodes, etc. viram `game.<nome>`,
tropa/combate viram `game.troop_system.<nome>`). Chamadas a funções
deste PRÓPRIO arquivo continuam diretas, sem `core.`.
```

<a id="beholder-charge-fx"></a>
## `_beholder_charge_fx`

```
Efeito de "carregando" (BeholderChargeEffect.tscn) que fica aceso no olho
enquanto o kamehameha recarrega, um por torre — ver _vampire_beholder_fire.
Guardado por cell pra saber qual apagar/estourar quando a PRÓXIMA rajada
sair (pedido do usuário 2026-08-28).
```

<a id="beholder-rest-remaining"></a>
## `_beholder_rest_remaining`

```
Quanto falta pra torre voltar a escanear depois de um cast (acertando ou
errando) — ver _vampire_beholder_release/_update_vampire_beholder_casts. Existe
porque o tempo de CARGA (VAMPIRE_BEHOLDER_CAST_DURATION) e o tempo de
DESCANSO entre disparos são coisas diferentes desde 2026-08-28 (ver
comentário grande em _vampire_beholder_start_cast).
```

<a id="infernal-dragon-breath-scene"></a>
## `INFERNAL_DRAGON_BREATH_SCENE`

```
Sopro de dragão do Diabrete (Torre_Infernal_Alcance), ver _infernal_imp_fire
— QUARTA versão do visual dela no mesmo dia (2026-08-24): clarão+labareda
parada, depois "erupção" de línguas de fogo, depois bola em arco — todas
rejeitadas. Esta é um jato de partículas nascendo no "Tiro1" e apontado
pro alvo (ver infernal_dragon_breath.gd) em vez de um corpo que viaja.
O Projectile_infernal_alcance.tscn (a bola em arco, tentativa anterior)
ficou sem uso — não apaguei porque o usuário estava mexendo nele na hora,
mas nada aqui chama mais ele.
```

<a id="infernal-hand-charge-scene"></a>
## `INFERNAL_HAND_CHARGE_SCENE`

```
Cerimônia das mãos (2026-09-05, arte nova da torre — duas mãos demoníacas
em chamas ocupando dois tiles): brasa em cada mão -> convergem no Centro ->
estouro de onde o sopro sai. Ver infernal_hand_charge.gd — o nó é puro
teatro, quem dispara o sopro continua sendo _infernal_imp_breathe.
```

<a id="infernal-imp-cone-half-width"></a>
## `INFERNAL_IMP_CONE_HALF_WIDTH`

```
Histórico: a constante foi removida em 2026-09-16. O sopro visual ainda pode
parecer largo, mas cada disparo do Diabrete acerta apenas o alvo escolhido
(ver _infernal_imp_fire/_infernal_imp_land); não há filtro de cone nem dano
em área.
```

<a id="infernal-beholder-beam-ticks-by-level"></a>
## `VAMPIRE_BEHOLDER_BEAM_TICKS_BY_LEVEL`

```
Feixe sustentado do Beholder da especial do Vampire (Torre_Vampire_Especial + o kamehameha, ver
_vampire_beholder_fire): quantos golpes ele dá enquanto fica aceso no
alvo e o intervalo entre eles. Os MESMOS números vão pro projétil via
sustain(), pra cada estouro de partícula cair junto com um golpe — mexeu
aqui, mexeu nos dois.

Quem evolui por nível aqui é o TEMPO que o feixe fica aceso: 3/6/9 ticks —
o Beholder evoluído "olha" o alvo por muito mais tempo. Quanto ele tira NO
TOTAL enquanto olha é a tabela logo abaixo.
```

<a id="infernal-beholder-beam-total-by-level"></a>
## `VAMPIRE_BEHOLDER_BEAM_TOTAL_BY_LEVEL`

```
Dano TOTAL do feixe por alvo, por rajada — fatiado entre os ticks acima.

CORREÇÃO 2026-08-30 (usuário: "a torre especial do vampire está muito
forte"). O tick cobrava o dano CHEIO da torre (dano bruto x 1.5), e o número
de ticks escalava por nível — então o dano por alvo era multiplicado duas
vezes: 6x3=18 no nv1, 9x6=54 no nv2, 8x9=72 no nv3. Vezes o teto de alvos
(2/3/4) dava 36 / 162 / **288 de dano por rajada**, num jogo onde a tropa
mais gorda tem 25 de vida — uma rajada do nv3 apagava tudo que estivesse no
alcance, sempre, e ainda amaldiçoava.

Agora o total por alvo é declarado aqui e DIVIDIDO entre os ticks, então
subir de nível continua deixando o feixe mais longo e mais forte, mas em
escala linear: 24 / 54 / 96 por rajada contando os 4 alvos do nv3. Pra
retunar, mexa só nestes três números — a divisão se ajusta sozinha.
```

<a id="infernal-beholder-max-targets-by-level"></a>
## `VAMPIRE_BEHOLDER_MAX_TARGETS_BY_LEVEL`

```
Quantos kamehamehas a rajada solta por nível — 1/2/3, um por nível
(pedido do usuário 2026-09-18: "faça o nível 1 soltar apenas um
kamehameha, o nível 2 vai soltar 2, o nível 3 vai soltar 3"). Cada
kamehameha mira um inimigo diferente, sempre os mais PRÓXIMOS da torre
primeiro (ver o sort em _vampire_beholder_release), não por ordem de
índice em game.troops.

Histórico: até 2026-09-18 este número era o teto de ALVOS SIMULTÂNEOS de
UMA rajada só (2/3/4, origem 2026-08-25 — "por que só o Beholder acerta
TODOS?", antes sem limite nenhum, ao contrário do Orc de 1-2 e do Vampire
de 3/5/7). Virou "quantos kamehamehas em sequência" no mesmo pedido que
trouxe VAMPIRE_BEHOLDER_SHOT_STAGGER_INTERVAL — antes os feixes de uma
rajada nasciam todos no mesmo frame, o que o usuário achou fraco/errado
("os olhos não são o problema", ele queria os PRÓPRIOS kamehamehas
cadenciados).
```

<a id="infernal-beholder-shot-stagger-interval"></a>
## `VAMPIRE_BEHOLDER_SHOT_STAGGER_INTERVAL`

```
Intervalo entre um kamehameha e o próximo da mesma rajada (2026-09-18,
pedido do usuário: "solta 1, espera meio segundo, solta outro... e assim
vai"). Implementado em _vampire_beholder_release/_vampire_beholder_fire_
single_shot: em vez de disparar todos os feixes de enemy_indices no mesmo
frame, cada um agenda com um Tween cujo atraso é
`posição_na_lista * VAMPIRE_BEHOLDER_SHOT_STAGGER_INTERVAL` (o primeiro
sai na hora, sem tween). _vampire_beholder_fire_single_shot reconfere
torre e alvo no instante do disparo, porque a torre pode ter caído ou o
alvo morrido durante a espera da cadência.
```

<a id="infernal-beholder-cooldown-multiplier"></a>
## `VAMPIRE_BEHOLDER_COOLDOWN_MULTIPLIER`

```
Pedido do usuário 2026-08-28: "triplica o dano e triplica o cooldown" do
kamehameha — ele tem que demorar mais e bater muito mais forte, em vez de
sair toda hora. O de cooldown é lido lá de tower_system.gd (_tower_stats),
que é quem decide a cadência de disparo de verdade.

O multiplicador de DANO saiu em 2026-08-30: o dano do feixe deixou de ser
derivado do dano bruto da torre e passou a vir da tabela própria
VAMPIRE_BEHOLDER_BEAM_TOTAL_BY_LEVEL (ver lá o porquê). Era esse
encadeamento — dano bruto x 1.5, cobrado uma vez POR TICK — que fazia a
torre tirar 288 por rajada no nível 3.
```

<a id="bloco-11"></a>
## `bloco-11`

```
A elipse achatada do Olho do Beholder (2026-08-29,
VAMPIRE_BEHOLDER_LATERAL_SHRINK_CELLS) foi aposentada na padronização de
alcance de 2026-08-30: hoje o Olho usa o quadrado padrão do arquétipo
"especial" (4 grids em volta do footprint, ver TowerSystem._tower_reaches),
igual a toda outra torre. Código original em
scripts/towers/_backup/beholder_ellipse_range_2026-08-30.gd.txt.
```

<a id="infernal-beholder-cast-duration"></a>
## `VAMPIRE_BEHOLDER_CAST_DURATION`

```
Bug 2026-08-28 ("o inimigo passou reto e ela nem atirou"): a carga usava o
cooldown JÁ TRIPLICADO como duração do cast (9-13.5s conforme o nível) —
tempo demais pra uma tropa continuar dentro do alcance até o fim, então a
torre carregava, o alvo saía andando, e o release() reconferia o alcance
vazio e desperdiçava o tiro inteiro. Carga e descanso viraram dois números
SEPARADOS: a carga é curta e fixa (VAMPIRE_BEHOLDER_CAST_DURATION, tempo
de sobra pra pegar quem cruzar o alcance, já que a tropa anda bem devagar —
ver game.TROOP_SPEED), e só DEPOIS de soltar o kamehameha (acertando ou
errando) a torre entra em descanso pelo cooldown triplicado de verdade
(ver _beholder_rest_remaining/_vampire_beholder_release) antes de voltar
a escanear. O ritmo "raro e forte" continua o mesmo, só que agora ela quase
sempre acerta quando carrega.
```

<a id="beholder-charge-effect-scene"></a>
## `BEHOLDER_CHARGE_EFFECT_SCENE`

```
Cena do olho "carregando" o kamehameha durante o cooldown (novo,
2026-08-28): nasce no marcador "Tiro1" logo depois de UM disparo e cresce
por toda a duração do próximo cooldown, estourando quando a rajada
seguinte sai — ver charge()/release() em beholder_charge_effect.gd.
```

<a id="infernal-shot-origin"></a>
## `_infernal_shot_origin`

```
De onde o fogo do Diabrete sai de verdade. Não dá pra usar
core._tower_root_marker_position aqui: naquela torre o usuário deixou o
Area2D "Tiro1" na origem (0,0) e posicionou a PONTA DA CAUDA no
CollisionShape2D filho (position (1,-36)) — ler só o Area2D punha a chama
36px abaixo, dentro do corpo da torre. Lendo o global_position da forma
filha os dois jeitos de montar a cena funcionam (marcador posicionado no
Area2D, como no Altar, ou na forma, como aqui), e qualquer torre sem o nó
cai no centro da célula igual ao helper genérico.
Amplitude de busca esticada em 2026-08-25 (bug do kamehameha da Torre
Infernal Especial, "o feixe sai de um lugar nada a ver"): lá o usuário
pendurou o "Tiro1" DENTRO do nível (torre1/Nivel1/Tiro1) em vez de solto
em torre1, então a busca antiga (só torre1/<nome>) não achava nada e
caía no centro da célula. Agora procura, nesta ordem: solto em torre1 ->
dentro do nível visível -> dentro de qualquer nível que tenha o marcador.
Esse último passo importa porque só o Nivel1 daquela cena tem o marcador
hoje; como a arte do Beholder é a MESMA nos 3 níveis (os TileMapLayers
vivem em torre1, não por nível), o olho está sempre na mesma altura e o
marcador do Nivel1 serve pros três. Cena que ganhar um marcador próprio
por nível continua sendo respeitada — o nível visível é procurado antes.
```

<a id="bloco-15"></a>
## `bloco-15`

```
Sem "torre1" (2026-08-27, ver Torre_Infernal_MeleeEspecial.tscn — a
Fornalha pendura Nivel1/2/3 direto na raiz, mesmo caso já tratado em
core._tower_level_node_at): tenta os mesmos 3 passos de novo sem o
prefixo antes de cair no centro da célula.
```

<a id="infernal-cauldron-fire"></a>
## `_infernal_cauldron_fire`

```
Rajada da Fornalha de Ossos (infernal, melee_especial). Trocou de
identidade duas vezes: era a estante que atirava livros/"Ossos
Amaldiçoados", virou caldeirão fervendo em 2026-08-27, e em 2026-09-05
virou um caldeirão que ALAGA O CHÃO — ver Torre_Infernal_MeleeEspecial.tscn
e InfernalCauldronPools. Continua sem ser suporte, mira só INIMIGO.

A MUDANÇA DE 2026-09-05 (pedido do usuário: "atualmente ela simplesmente
solta um projétil, quero melhorar... talvez o projétil onde estacionar
deixe essa lava... e o caldeirão pular a bolha sempre em grids distintos,
nunca no mesmo"): a rajada deixou de mirar TROPA e passou a mirar CÉLULA.

O que isso muda na prática, e por que é a identidade certa pra ela:
  - a borbulha não é mais teleguiada (nenhum `target_troop` vai pro
    _fire_tower_projectile): ela é ARREMESSADA num ponto do chão e cai lá,
    acerte quem estiver por perto ou ninguém;
  - onde ela cai fica uma poça de lava por alguns segundos, e quem PASSA
    por cima pega fogo (ver InfernalCauldronPools._burn_troops_over pras
    três travas que impedem isso de virar apelão);
  - duas borbulhas da mesma rajada NUNCA caem na mesma célula. Com um alvo
    só na frente — o caso comum no nível 3, que tem 4 borbulhas — a rajada
    alaga um charco de 4 células EM VOLTA dele em vez de furar o mesmo
    ponto quatro vezes. É o que faz o upgrade aparecer na tela: antes,
    "shots" escalava de 1 pra 4 e contra alvo único isso era invisível.

O Cultista em cima do caldeirão reza (down_pray) assim que a rajada começa
e volta pro down_idle depois de INFERNAL_CAULDRON_PRAY_DURATION — sem o nó
na cena vira no-op de graça, igual ao ritual do Vampiro.
```

<a id="infernal-cauldron-cultist-pray"></a>
## `_infernal_cauldron_cultist_pray`

```
Toca "down_pray" no Cultista do nível visível (se a cena tiver o nó) e
agenda a volta pro "down_idle" — mesmo par de animação que o Cultista do
Vampiro usa (ver VAMPIRE_CULTIST_PRAY_ANIMATION), pedido do usuário
2026-08-27.
```

<a id="cauldron-target-cells"></a>
## `_cauldron_target_cells`

```
Escolhe ATÉ `count` células DISTINTAS pra rajada alagar, em ordem de
prioridade. Duas passadas:

  1. a célula em que cada inimigo está de verdade — mais perto primeiro
     (_enemy_indices_in_tower_range já devolve ordenado por distância).
     Dois inimigos em cima da mesma célula rendem UMA célula, não duas.
  2. sobrou borbulha e acabou inimigo distinto: anéis crescentes ao redor
     de cada inimigo (POOL_TUNING.spread_search_rings), do vizinho mais
     colado pro mais afastado. É aqui que o "alaga em volta" acontece.

Toda candidata ainda passa por _cauldron_try_cell, que a rejeita se estiver
fora do tabuleiro, fora do alcance da torre, repetida na mesma rajada ou
(por padrão) já com poça viva em cima. Devolve MENOS que `count` quando não
sobrou onde pôr — nesse caso saem menos borbulhas, e está certo: repetir
célula é justamente o que a gente não quer.
```

<a id="bloco-19"></a>
## `bloco-19`

```
ÚLTIMO RECURSO: todo grid ao alcance já está molhado e a torre não achou
NENHUM lugar seco. Sem isto ela ficaria muda enquanto o chão seca — o que
passou a ser um risco real desde que a poça passou a durar 8s (2026-09-05).
Aqui a rajada aceita cair em cima de poça viva; a promessa de "nunca duas
borbulhas no mesmo grid" continua valendo DENTRO da rajada (chosen.has),
que é a parte que importa, e a queimadura não empilha de qualquer jeito
(ver as três travas em InfernalCauldronPools).
```

<a id="bloco-20"></a>
## `bloco-20`

```
SÓ CHÃO DE ANDAR (2026-09-05, pedido do usuário com print: "faça com que
não ataque a zona de construção de torres, não faz sentido isso"). Sem
isto os anéis de _cauldron_target_cells transbordavam pras fileiras de
construção (WIDE_TOWER_ROWS = 0/1/6/7 na cena2) e a torre alagava o
próprio quintal — lava debaixo das torres, onde tropa nenhuma pisa.

game._is_lane_row é a autoridade sobre isso e é usada em vez de comparar
com FIELD_LANE na mão: ela já sabe do campo único (fileiras 2..5) E da
faixa de virada, que nasce colada na zona de construção e É chão de andar
— hardcodar as fileiras deixaria a faixa de fora sem ninguém notar.
```

<a id="cauldron-ring-offsets"></a>
## `_cauldron_ring_offsets`

```
As células a exatamente `ring` de distância de Chebyshev (a "casca" do
quadrado), ordenadas pela distância EUCLIDIANA real — assim o anel 1 tenta
os 4 vizinhos ortogonais antes dos 4 diagonais, e o charco cresce em cruz
em vez de em quadrado.
```

<a id="infernal-cauldron-shot"></a>
## `_infernal_cauldron_shot`

```
Uma borbulha da rajada, arremessada na CÉLULA escolhida. Reconfere só a
TORRE neste instante (ela pode ter caído entre um tiro escalonado e outro);
o alvo não precisa mais de revalidação porque não existe alvo — a borbulha
vai pro chão. Isso resolve de vez o bug de 2026-08-27 ("osso passa muito do
círculo laranja") pela raiz, em vez de remendar: a célula foi validada
contra o alcance em _cauldron_try_cell e o chão não anda.
```

<a id="infernal-cauldron-land"></a>
## `_infernal_cauldron_land`

```
O "plop" da borbulha no chão. NÃO CAUSA DANO NENHUM — só deixa a poça e
toca o impacto.

Isso é o nerf de 2026-09-05 ("vamos tirar o dano pontual dela"). Até aqui o
pouso batia 2 em quem estivesse a meia célula, e somado às 4 borbulhas do
nível 3 isso era uma rajada de 8 de dano instantâneo POR CIMA do chão que
já queimava — a torre tinha as duas coisas, explosão e área persistente.
Agora tem uma só: o chão (ver InfernalCauldronPools._damage_troops_over).

O impacto continua com estouro de partícula, lampejo de luz e som — a
borbulha tem que PARECER que caiu com peso, ela só não machuca ninguém no
caminho. E o som agora é incondicional: antes ele dependia de ter acertado
alguém, e sem dano não existe mais "acertar alguém".
```

<a id="infernal-altar-fire"></a>
## `_infernal_altar_fire`

```
"Altar do Demônio" (game.INFERNAL_ALTAR_STATS): melee_base do infernal
quando construído normalmente, E o comportamento fixo de QUALQUER dono da
torre neutra pré-colocada (ver o atalho por game.captured_towers em
_tower_fire_once) — capturar a relíquia não troca sua identidade pro
herói de quem pegou. Mira o INIMIGO mais próximo dentro do alcance
genérico de melee_base (mesmo range de _tower_archetype_stats que o
Bastião usaria pra achar aliado) e desfere um golpe direto nele. Ela
AMALDIÇOAVA o alvo junto até 2026-08-24 — saiu a pedido do usuário ("ela
já está atirando uma fireball"), a marca é das outras torres agora. Sem
inimigo no alcance, não faz nada nesta rajada (mesmo padrão de
_orc_cave_fire/_vampire_ranged_fire).
```

<a id="projectile"></a>
## `projectile`

```
Sem maldição aqui desde 2026-08-24 (pedido do usuário: "ela já está
atirando uma fireball") — o Altar é dano direto e rápido, e a marca
ficou por conta das outras torres do Infernal.
2026-08-26: a fireball do Altar carrega o dano agora — antes o alvo já
tinha perdido vida quando ela mal saía do Tiro1 (ver `on_hit` em
core._fire_tower_projectile).
```

<a id="bloco-26"></a>
## `bloco-26`

```
Abaixo das tropas (z_index 2) — pedido do usuário 2026-08-26, mesmo
padrão do escudo do Bastião do Orc (ver
TowerSupport._fire_shield_projectile). _fire_tower_projectile por
padrão sobe pra 3 (acima), mas essa função é compartilhada por
várias torres — baixa só o do Altar aqui, não o padrão global.
```

<a id="infernal-imp-fire"></a>
## `_infernal_imp_fire`

```
Alcance do Infernal ("Diabrete"/Imp): o sopro continua amplo como efeito
visual, mas cada disparo seleciona e causa dano em um único inimigo — o mais
próximo entre os alvos válidos, respeitando a prioridade de tropas marchando.
Só esse alvo recebe dano, hit-stop e a chance de maldição.

Mudança 2026-09-16: removido o dano em cone para manter a regra do arquétipo
alcance (um alvo por disparo). A área visual do sopro não amplia a área de
dano.
```

<a id="found"></a>
## `found`

```
Histórico: até 2026-09-15, `found` reunia vários inimigos dentro de um cone
de duas células. Desde 2026-09-16, o disparo guarda apenas o Dictionary do
alvo escolhido; o dano atrasado confirma que esse mesmo alvo ainda existe
antes de aplicar o golpe. Não há filtro lateral nem lista de vítimas em área.
```

<a id="reach-along-aim"></a>
## `reach_along_aim`

```
Histórico de mira visual do cone, removido em 2026-09-16 junto do dano em
área. O sopro visual agora aponta diretamente para o único alvo travado.
```

<a id="breath-origin"></a>
## `breath_origin`

```
Sopro de dragão saindo do "Tiro1", apontado pro inimigo mais próximo —
ver infernal_dragon_breath.gd. O dano acerta um pouco depois (ver
_infernal_imp_land), não no mesmo frame do disparo.
Guardado numa variável (em vez de ler breath.global_position depois) pro
valor registrado pra rede ser EXATAMENTE o mesmo que foi atribuído aqui:
depois do add_child o global_position já passou pelo transform do nó da
partida, e o cliente atribui o valor com o nó ainda FORA da árvore — ler
depois faria o sopro nascer no lugar errado no cliente se a partida
algum dia deixar de estar na identidade.
CERIMÔNIA DAS MÃOS (2026-09-05). Antes o sopro nascia no marcador
"Tiro1", que a arte nova da torre não tem mais — a busca de
_infernal_shot_origin caía no fallback e o cone brotava do CENTRO DA
CÉLULA, sem procedência nenhuma. Agora nasce no marcador "Centro",
entre as duas mãos, e ganha três batidas antes: uma brasa em cada mão,
elas convergem no Centro, e o estouro é de onde o sopro sai.

ISTO NÃO É UM "CARREGAR E SOLTAR": essa é a identidade do Beholder
(ver _vampire_beholder_start_cast). A cerimônia inteira dura
converge_duration (0.10s por padrão) contra os 0.54s de
INFERNAL_IMP_COOLDOWN — é enfeite no tempo morto que já existia entre o
disparo e o golpe, não espera nova. O golpe continua caindo
INFERNAL_DRAGON_BREATH_HIT_DELAY depois do SOPRO (não depois daqui),
então o atraso das brasas entra somado nos dois agendamentos.
```

<a id="infernal-imp-breathe"></a>
## `_infernal_imp_breathe`

```
Batida 3 da cerimônia: o sopro em si, no instante em que as brasas se
encontram no Centro (ver _infernal_imp_fire). Separado numa função porque
agora ele roda ATRASADO — e, como qualquer coisa agendada, tem que
reconferir que a torre ainda é do mesmo dono e não foi desativada nesse
meio-tempo (mesmo cuidado de _infernal_imp_land). A mira é a do disparo,
não recalculada: os alvos do golpe também foram travados lá, os dois
precisam concordar.
```

<a id="bloco-32"></a>
## `bloco-32`

```
ONLINE: sem isto o cliente NUNCA vê o sopro (relatado pelo usuário
2026-09-03, "projétil do diabrete invisível") — o cliente não simula
combate, então todo efeito precisa ser registrado pra viajar no
retrato. Vai como "cone" e não como projétil comum porque este nó
não viaja: ele nasce aqui, apontado pro alvo, e quem se afasta são
as partículas (ver NetMatch.record_cone / NetVfxReplay._replay_cone).
```

<a id="infernal-imp-land"></a>
## `_infernal_imp_land`

```
Golpe do sopro de dragão do Diabrete (ver INFERNAL_DRAGON_BREATH_HIT_DELAY
acima): reconfere o único alvo travado pelo Dictionary (a torre pode ter
caído, ou o alvo ter morrido/sido removido no meio-tempo). Nunca redireciona
o dano para outro grupo e não acerta inimigos vizinhos.
```

<a id="bloco-34"></a>
## `bloco-34`

```
especial do vampire ("Olho do Beholder"): usa o mesmo alcance do
arquétipo especial genérico (game.TOWER_ARCHETYPE_STATS) e amaldiçoa CADA
inimigo atingido na mesma rajada, além do dano normal — um olho que julga
tudo que vê de uma vez, em vez de puxar (Caverna do Orc) ou ressuscitar
(Núcleo de runas do Vampiro).

2026-08-28 ("cast": pedido do usuário — "quando detectar um inimigo, ele
vai carregar a cena de charge e só então soltar o kamehameha"): a torre
saiu do relógio genérico de tiro (game.tower_attack_clocks, ver o
"continue" em tower_system._update_tower_attacks) e ganhou o próprio ciclo
de 4 passos, chamado a cada frame por _update_vampire_beholder_casts:
  1. IDLE — nem carregando (_beholder_charge_fx) nem descansando
     (_beholder_rest_remaining): escaneia o alcance
     (_vampire_beholder_scan). Sem ninguém, não faz nada.
  2. CAST — achou alvo: _vampire_beholder_start_cast acende o
     BeholderChargeEffect no olho e agenda _vampire_beholder_release pro
     fim de VAMPIRE_BEHOLDER_CAST_DURATION — curta e FIXA (não o cooldown
     triplicado; ver o bug 2026-08-28 "o inimigo passou reto e ela nem
     atirou" na const, era carga longa demais deixando o alvo sair do
     alcance antes do tiro sair).
  3. RELEASE — _vampire_beholder_release estoura o efeito e SÓ ENTÃO
     resolve o dano de verdade, reconferindo quem ainda está no alcance
     (o alvo pode ter fugido durante a carga curta — raro, mas aí o cast
     erra sem dano, e o efeito já estourou igual).
  4. REST — é AQUI que mora o cooldown triplicado de verdade
     (_beholder_rest_remaining, setado no início de _vampire_beholder_
     release): acertando ou errando, a torre fica surda por esse tanto de
     tempo antes de voltar pro passo 1. É o que faz ela ser rara/forte sem
     precisar de uma carga longa que quase sempre erra o alvo.
```

<a id="infernal-beholder-scan"></a>
## `_vampire_beholder_scan`

```
Escaneia sem disparar: só diz se há QUALQUER inimigo vivo no alcance desta
torre agora — usado pelo passo IDLE de _update_vampire_beholder_casts pra decidir
se começa a carregar. Quem entra na mira de verdade é decidido de novo em
_vampire_beholder_release, no momento em que o kamehameha realmente sai.
```

<a id="update-beholder-casts"></a>
## `_update_vampire_beholder_casts`

```
Chamado por tower_system._update_tower_attacks a cada frame, pra toda cell
do Olho do Beholder (hero vampire, slot especial) que não está carregando
nem descansando. `delta` só serve pra contar _beholder_rest_remaining —
o tempo de carga em si continua resolvido por Tween, ver
_vampire_beholder_start_cast.
```

<a id="infernal-beholder-start-cast"></a>
## `_vampire_beholder_start_cast`

```
Acende o olho e agenda a liberação pro fim da carga — sempre
VAMPIRE_BEHOLDER_CAST_DURATION (curta e fixa, ver comentário da const),
não mais o cooldown triplicado. `_beholder_charge_fx` guarda o nó do
efeito E funciona como flag "estou carregando" pro scan de cima ignorar
esta cell enquanto isso.
```

<a id="bloco-38"></a>
## `bloco-38`

```
ONLINE: sem isto o cliente não via o olho carregando — mesmo buraco do
sopro do Diabrete (o cliente não simula combate, todo efeito precisa ser
registrado). Vai como evento de CARGA e não como projétil porque tem
duas fases: nasce aqui e estoura mais tarde, em
_vampire_beholder_release, retratos depois. A célula é a identidade que
liga os dois eventos. Ver NetMatch.record_charge / record_charge_release.
```

<a id="infernal-beholder-release"></a>
## `_vampire_beholder_release`

```
Fim da carga: estoura o efeito e SÓ ENTÃO resolve o dano de verdade —
reconfere quem ainda está no alcance (pode ter mudado durante a carga
inteira, embora a carga agora seja curta o bastante — ver
VAMPIRE_BEHOLDER_CAST_DURATION — pra isso ser raro). Sempre entra em
DESCANSO ao sair daqui, acertando ou errando: é o cooldown triplicado de
verdade que faz a torre ser rara/forte, não mais o tempo de carga. Guarda
de torre sumida (destruída/capturada) igual ao resto do arquivo: se não é
mais dela, só limpa o efeito e sai, sem atirar nada (mas ainda descansa —
uma torre recapturada não deveria poder atirar na mesma hora).
```

<a id="charge-fx"></a>
## `charge_fx`

```
NÃO usar `as Node2D` aqui: se o efeito já foi liberado (torre capturada/
destruída, fim de partida, ou o próprio fx se auto-liberou no fim da
animação e o callback do tween chegou logo depois), o `as` num objeto
liberado CRASHA ("Trying to cast a freed object", infernal_tower.gd:507).
Pega solto e valida com is_instance_valid (aceita null de boa).
```

<a id="bloco-41"></a>
## `bloco-41`

```
Manda estourar a carga no cliente também. Vai INCONDICIONALMENTE, mesmo
quando o nó local já sumiu (torre destruída/capturada no meio da carga):
o cliente pode ter o dele vivo ainda, e um "estoura" sem dono lá é
inofensivo. Ver NetVfxReplay._replay_charge_release.
```

<a id="shot-origin"></a>
## `shot_origin`

```
O projétil sai do marcador "Tiro1" desenhado na cena, não do centro da
célula — pedido do usuário 2026-08-24 ("o kamehameha não tá saindo do
olho"). Via _infernal_shot_origin (e não o helper genérico) porque
nesta cena o Area2D "Tiro1" ficou na origem e quem carrega a altura do
olho é o CollisionShape2D filho — mesma armadilha do Diabrete, ver o
comentário lá em cima. `origin` continua sendo o centro, usado só pra
medir alcance/distância abaixo.
```

<a id="bloco-43"></a>
## `bloco-43`

```
Teto de alvos por rajada (pedido do usuário 2026-08-25 — "por que só o
Beholder acerta TODOS?", comparado com Orc (1-2 unidades) e Vampire (até
3/5/7): antes ele não tinha teto nenhum, então crescia sem limite com o
tamanho do grupo inimigo, ao contrário dos irmãos. Pega os mais
PRÓXIMOS primeiro, não ordem de índice.
```

<a id="beam-ticks"></a>
## `beam_ticks`

```
O dano do feixe não sai de uma vez no disparo: ele é fatiado em ticks
golpeando enquanto o kamehameha fica aceso no alvo (pedido do usuário
2026-08-25). O TOTAL por alvo vem da tabela e é dividido pelos ticks —
ver VAMPIRE_BEHOLDER_BEAM_TOTAL_BY_LEVEL pro porquê (era o total que
saía multiplicado pelo número de ticks).
```

<a id="tick-curse-duration"></a>
## `tick_curse_duration`

```
A maldição só pega quando o feixe REALMENTE chega (pedido do
usuário 2026-08-25: "quero que a maldição e a marca sejam
aplicadas somente quando o kamehameha acertar o alvo") — antes
saía junto com o disparo, antes até do feixe terminar de voar.
Vai junto do primeiro tick de dano, não repete nos seguintes.
```

<a id="bloco-46"></a>
## `bloco-46`

```
Sem reacender o "carregando" aqui: _beholder_rest_remaining (setado no
topo desta função) já garante o descanso, e o próximo cast só começa
quando _update_vampire_beholder_casts detectar outro inimigo no alcance depois
que o descanso zerar (passo IDLE).
```

<a id="infernal-beholder-target-tracker"></a>
## `_vampire_beholder_target_tracker`

```
Como o feixe pergunta, todo frame, onde o alvo está AGORA — pedido do
usuário 2026-08-25 ("quando a tropa está andando o kamehameha fica
atingindo o chão, parado"). Devolve a posição atual da tropa, ou null
quando ela morreu/trocou de dono (aí o feixe para de seguir e termina onde
está, ver projectile_kamehameha._follow_target).

Passar uma Callable em vez do índice cru mantém o projétil ignorante de
troops/troop_system: a cena só chama e recebe um Vector2, toda a leitura
do estado do jogo continua deste lado.
```

<a id="infernal-beholder-beam-tick"></a>
## `_vampire_beholder_beam_tick`

```
Um tick do feixe sustentado. Reconfere tudo NESTE instante, igual
_infernal_cauldron_shot: entre um tick e outro a torre pode ter caído
e o alvo pode ter morrido (o índice inclusive muda de dono quando
_set_troops recompacta a lista), então alvo inválido é simplesmente
descartado — sem cair pra outro inimigo, senão o feixe "pularia" de alvo
sozinho no meio do golpe, o que não é o que se vê na tela.
curse_duration > 0 só no primeiro tick (ver a chamada em
_vampire_beholder_fire) — é quando a maldição e a MarcaInfernal
(troop_visuals._sync_status_effect) pegam de verdade, junto do golpe que
chega no mesmo instante em que o feixe encosta no alvo.
```
