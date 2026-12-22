# Notas de `scripts/data/troop_registry.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
troop_registry.gd — primeiro pedaço tirado do arcane_feint_match.gd
(2026-08-21, começo do refactor pra desinchar o arquivo gigante). Só DADO
puro aqui — stats de tropa. A lógica continua toda em
arcane_feint_match.gd, que só referencia isto via
`const TROOP_TYPES := TroopRegistry.TROOP_TYPES` (ver lá) — todo o resto
do arquivo continua chamando TROOP_TYPES exatamente como antes, sem
precisar saber que mudou de lugar.

TROOP_MELEE_RANGE aqui é uma CÓPIA do valor de arcane_feint_match.gd
(0.78) — só existe pra montar TROOP_TYPES abaixo; se um dia o alcance de
contato mudar lá, muda aqui também (é raro, é uma regra de jogo única,
não por-tropa).
```

<a id="troop-level-stats"></a>
## `TROOP_LEVEL_STATS`

```
NÍVEL DA TROPA (2026-08-24) — o "visual_level" deixou de ser só aparência.
Até aqui, o nível que a torre passava pro reforço (ver
tower_system._spawn_tower_reinforcements) só trocava o sprite: um Demônio
nascido de torre nível 3 tinha exatamente a mesma vida e o mesmo ataque
do de uma torre nível 1. Era o motivo número um de evoluir torre não
compensar — o jogador pagava 125 de ouro e continuava com o MESMO
exército, só mais bonito.

Agora o nível multiplica a vida e soma no ataque de CADA membro. Vale pra
toda tropa do jogo de uma vez (não é tabela por tipo de propósito: o
nível é uma escada só, quem muda entre as tropas é o stat base logo
abaixo).

Grupos de níveis DIFERENTES não se fundem (ver
TroopCombat._can_join_groups) — senão a vida máxima do grupo virava uma
média sem sentido, e o pelotão de elite sumia dentro do pelotão comum.
PESO DO NIVEL (2026-08-29). Desde que cada torre passou a mandar UMA tropa
por batida (ver TOWER_REINFORCEMENT_LEVELS), o nivel deixou de significar
"mais corpos" e passou a ser a UNICA coisa que o upgrade compra. Com hp_mult
2.0 o nivel 3 era "um cara um pouco mais durao" — nao furava linha nenhuma, e
frente que nao fura e frente parada no meio a partida inteira (a monotonia que
o usuario relatou).

3.0 e proposital: o nivel 3 substitui os ~3 corpos que a leva antiga trazia,
entao ele precisa valer 3 de verdade — nao ser so um sprite maior.

"attack_bonus" subiu de 0/1/3 pra 0/3/6 em 2026-08-29, depois do usuario
reportar: "o meu nivel 3 nunca consegue passar do meio contra 2 torres nivel
1". Nao era falta de forca — era ESTEIRA. Com ataque 3 contra 7 de vida, o
nivel 3 gastava TRES golpes (~4s) por corpo, ~8s pra limpar dois; duas torres
nivel 1 entregam dois corpos a cada 7s. Ele vencia todas as brigas e nunca
saia do lugar, porque tropa engajada NAO avanca (ver TroopCombat._troop_is_blocked).

Com 6 de bonus o nivel 3 bate 7 e MATA UM NIVEL 1 EM UM GOLPE. A escada fica
legivel na tela: 1 golpe num nivel 1, 2 num nivel 2, 3 num nivel 3. E a conta
inverte — ele limpa os dois em ~2.6s e ganha ~4s de avanco livre por batida.
Terreno so se compra matando mais rapido; vida nenhuma compra.

Continua SOMADO (nao multiplicado) porque na tropa comum, de
ataque base 1, o +2 ja entrega os mesmos 3x. Nas tropas de ataque 3 (Gnoll de
Pedra, Lich) ele pesa menos de proposito: elas ja nascem fortes e triplicar
em cima disso passaria de qualquer vida do jogo.
```

<a id="bloco-3"></a>
## `bloco-3`

```
Projétil por tipo de tropa à distância MOROU aqui até 2026-08-21 (bug: o
caçador orc atirando magia em vez de lança) — migrado pro padrão "um
script por tropa" (ver scripts/troops/troop_behavior.gd e
scripts/data/troop_behaviors.gd, Profundidade A do refactor de lógica em
REFACTOR_NOTES.md). Tropa nova com comportamento próprio ganha um script
em scripts/troops/, não uma entrada aqui.
```

<a id="troop-types"></a>
## `TROOP_TYPES`

```
Esta tabela é o ponto único para adicionar os próximos tipos de tropa.
Cada grupo guarda a vida de cada membro separadamente em `members`.
HP alto de propósito: com o spawn fixo (sem escalar por batida), o mapa
fica com poucas unidades em campo, então cada uma precisa ter peso —
uma tropa singular aguenta vários tiros de torre, não morre num só golpe.

+30% de HP em 2026-08-27 (pedido do usuário, motivado pelo DOT novo do
Infernal): tropa morrendo rápido demais não dava tempo do queimando/
outros status aparecerem na tela. Só melee_base/melee_especial/alcance
dos 6 heróis (ver HERO_ROSTERS em MatchConfig.gd) — o slot "especial" de
cada herói ficou de fora de propósito (já nasce tanque, ver comentário
dele mais abaixo). Valores arredondados pra cima (round-half-up).

+30% DE VIDA SÓ NO melee_base (2026-08-29, pedido do usuário: "os base tão
morrendo muito rápido"). Foi de propósito que o elite NÃO acompanhou — o
porrada é quem abre a formação (ver TOWER_REINFORCEMENT_SLOT_ORDER em
tower_system.gd) e precisa aguentar a primeira troca de golpes; deixar o
elite parado no HP antigo é o que separa as duas classes na leitura ("o da
frente segura, o elite mata"). Atingidos: orc_grunt 9->12, zombie 9->12,
ent 12->16, skeleton_cursed 8->10, slime_padrao 10->13, swordsman_1_3 9->12.
```

<a id="bloco-5"></a>
## `bloco-5`

```
skeleton/swordsman/beholder/arcane_beholder acima ficaram FORA do
ajuste de +30% HP de 2026-08-27 (ver bloco abaixo): não pertencem a
nenhum slot de HERO_ROSTERS (MatchConfig.gd) — são fallback de torre
sem dono, nunca aparecem numa partida normal.
--- Exército do Orc (time azul) — mais agressivo: mais ataque, menos HP.
Arte própria por tropa (ver TROOP_TYPE_BODY_SCENES), sem render_as/tint
de placeholder — GAME_DESIGN.md seção 11 (Rascunho A, 2026-08-20).

"fury" (2026-08-30, pedido do usuário: "o nosso orc está muito, muito
fraco... o vampiro engole eles, os infernais e os slimes também"). O
diagnóstico não era número, era IDENTIDADE: o Orc era o único dos
quatro exércitos cujas tropas não faziam NADA de próprio — o Vampiro
suga vida/invoca/atravessa, o Infernal queima em todas as 4 unidades,
o Slime divide/corrói/gruda/devora, e o Orc tinha só HP e ataque. O
buff das torres (TOWER_SUPPORT_STATS) nem é dele: é o fallback
genérico que Natureza e Reino Humano também usam.

FÚRIA é a marca da casa, e vale pras 4 tropas: cada golpe RECEBIDO
acende um stack (ver FURY_STATUS/_gain_fury em troop_combat.gd) — quem
apanha bate mais forte e mais rápido, e a fúria esfria sozinha se ele
passar FURY_DURATION sem levar nada. É incondicional igual sugar vida e
queimar (não depende de ter torre no alcance na hora certa), e casa com
as duas torres de suporte que o usuário já gosta em vez de substituí-
las: o escudo do Bastião mantém o orc vivo pra acumular (escudo
bloqueado TAMBÉM dá stack, ver _damage_group), e o %dano do Brutamontes
multiplica em cima da fúria em vez de somar num ataque base 1.

É por isso que o campo mora na TROPA e não no herói: o dia em que uma
unidade orc nova entrar no roster, ela nasce furiosa só de ter a chave.
```

<a id="bloco-6"></a>
## `bloco-6`

```
Gnoll (nome de arte certo é este, não "orc_berserker" — o ID antigo
ficou, só a fluff mudou, 2026-08-22): garra de lobisomem. combo_length
3 = a cada 3 garradas normais, a 3ª vem reforçada (ver
COMBO_FINISHER_DAMAGE_MULT e X-Slash em _resolve_pending_melee_impacts,
troop_system.gd).
```

<a id="bloco-7"></a>
## `bloco-7`

```
Gnoll de Pedra (antigo "orc_shaman" — nome de arquivo errado, a arte
sempre foi do sprite pack Golem, não orc): tanque bruto e lento, pula e
bate as mãos no chão numa área em vez de golpe single-target. Mesma
mecânica de "alcance" (range 2.0, não avança colado no inimigo), mas
sem "ranged" — o dano só acerta no frame de impacto (ver
TROOP_ATTACK_IMPACT_FRAMES em impact_frames.gd), igual tropa melee, só
que em área (ver "splash" e _resolve_splash_impact em troop_system.gd).
move_speed/attack_interval próprios (mais lento, cooldown maior que o
padrão global) — pedido do usuário 2026-08-21. Desde 2026-08-22 o
"attack_interval" aqui é só o PISO do ciclo: como o Gnoll de Pedra é o
"especial" do orc, quem manda de fato é o respiro de 2s em
TROOP_ATTACK_RECOVERY (bem acima de 1.05).
"boulder_throw" (pedido do usuário 2026-08-22): 2ª skill, alterna com a
Onda Gama a cada golpe (ver "gnoll_skill_turn" em
troop_combat.gd/_resolve_pending_melee_impacts) — arremesso de pedregulho
por cima, ver troop_abilities.gd/_resolve_boulder_throw_impact.
"range" continua 2.0 de propósito (pedido do usuário 2026-08-22): é o
alcance de ENGAJAMENTO/marcha (ts._troop_range, quem decide quando ele
para de andar — ver ts._troop_is_blocked/_nearest_enemy_in_attack_range),
então ele sempre se posiciona colado igual antes, pra conseguir usar as
DUAS skills. "boulder_range" é só o alcance de MIRA do arremesso — mais
longo, só usado por _farthest_enemy_in_range/_apply_boulder_splash_damage.

REGRESSÃO 2026-09-18 (bug do usuário: "o especial do Orc não solta mais o
pedregulho nem faz a Onda Gama"): em algum momento entre 08-22 e agora,
"ranged": true foi adicionado ao registro do stone_gnoll — contradizendo o
texto acima ("sem ranged") e o backup de pre-split-2026-09-09 (sem a flag).
Com "ranged" true, troop_combat.gd/_troops_fight cai no ramo
reach._is_ranged_troop (linha ~207) em vez do ramo melee — e só o ramo melee
seta "attack_impact_at", que é o único gatilho de
_resolve_pending_melee_impacts (onde vivem boulder_throw/Onda Gama). Ou
seja: com a flag, ele batia dano "mudo" via _fire_beholder_projectiles
genérico, sem projétil de pedregulho e sem onda. Removida a flag —
comportamento volta a ser o documentado (impacto no frame, igual melee, só
que em área).
VIROU ATIRADOR 2026-10-01 (pedido do usuário: "era pro golem se comportar como
ranged... atacar o pedregulho e a gama wave assim que detectar alguém a 3"):
"ranged": true voltou, agora SEM a regressão de cima — troop_combat tem caso
próprio pro "boulder_throw" no ramo de atirador que arma o golpe pelo quadro de
impacto (ver docs/notas/troops__troop_combat.md#golem-ranged). Mira a 3.0
(range 2.0 + ESPECIAL_REACH_BONUS 1.0 dos especiais atiradores). "splash_radius"
2.0 segura o tamanho da área da Onda Gama em volta do alvo igual ao de antes
(sem ele o raio viraria o alcance novo, 3.0). boulder_range 4.0 não mudou.
Skills de NÍVEL do especial (2026-08-31, ver troop_combat/_apply_armor_defense
e troop_abilities/_resolve_splash_impact):
- "stone_shield_level": a partir deste nível o Gnoll ganha 1 carga de escudo
  consumível ("shield") no início de cada virada (ver _grant_level_beat_shields
  em troop_combat.gd) — barra azul no começo da vida, some ao engolir 1 golpe,
  volta cheia na virada seguinte.
- "double_wave_level": a partir deste nível a Onda Gama sai em LEQUE nos dois
  sentidos verticais no mesmo golpe (ver _resolve_splash_impact).
```

<a id="bloco-8"></a>
## `bloco-8`

```
--- Exército do Vampiro/Mortos-Vivos (time vermelho) — suga vida: dano
vira cura pro próprio grupo (ver "lifesteal" e _apply_lifesteal). Arte
própria por tropa (ver TROOP_TYPE_BODY_SCENES), sem render_as/tint —
GAME_DESIGN.md seção 11 (Rascunho A, 2026-08-20).

SUGA-VIDA é a marca da casa e vale pras 4 tropas, igual "fury" pro Orc
(pedido do usuário 2026-08-31: "o certo não seria todas as tropas do
vampire sugar vida? já que por exemplo nos orcs todos têm buff de atk").
Antes só o Vampiro/alcance parecia sugar — o Zumbi não tinha "lifesteal"
nenhum, o Beholder (especial, trocou de time com o Lich em 2026-08-27)
também não, e o Fantasma sugava mas com o pulso VERDE genérico, então
não lia como suga-vida. Agora as 4 tropas (zombie/ghost/vampire/
beholder_vampire) têm a chave e soltam o pulso ROXO do Vampiro (ver
_apply_lifesteal em troop_combat.gd). O Vampiro segue sendo o mais
forte (ratio 1.0 + cura o aliado da frente + cobra verde); os outros
três ficam em 0.5.
"melee_impact_vfx": efeito visual extra no instante do golpe (ver
_resolve_pending_melee_impacts em troop_system.gd) — não muda dano nem
alcance, só o que aparece na tela. Pedido do usuário 2026-08-22.
```

<a id="bloco-9"></a>
## `bloco-9`

```
"backline_raid_chance": ao esbarrar na linha de frente inimiga, chance
de virar espectro (translúcido) e atravessar direto rumo à tropa de
ALCANCE inimiga, em vez de brigar com quem bloqueou (ver "haunting"
em troop_system.gd, pedido do usuário 2026-08-22 — primeira tropa a
atacar por trás da linha inimiga).
```

<a id="bloco-10"></a>
## `bloco-10`

```
"boomerang": a cobra vai até o alvo (só ele, igual um tiro comum) E
VOLTA, acertando MAIS UM inimigo no alcance na volta (não todos — ver
_fire_boomerang_attack em troop_system.gd). "range" 3.0 (era 2.0, +1
grid): sniper, alcance maior que os outros ranged do jogo. Pedido do
usuário 2026-08-22. Projétil próprio (Projectile_Vampire_Alcance.tscn,
ver campo "vampire" em TroopProjectiles.tscn) desde 2026-08-27 — antes
usava o cajado emprestado do Beholder.
"lifesteal"/"lifesteal_target": suga-vida pedido 2026-08-27. Como ele
fica atrás dos melee, a cura vai pro aliado mais à frente na mesma
lane (ver _ally_ahead em troop_combat.gd), não pro próprio esquadrão —
sem ninguém na frente, cura o próprio vampiro (fallback de sempre do
_apply_lifesteal).
Skills de NÍVEL (2026-08-31):
- "blood_bond_level": a partir deste nível, se houver aliado ferido no
  alcance, o Vampiro mantém um FIO fino constante ligado nele, drenando
  "blood_bond_heal" de vida por segundo do aliado — fonte é o próprio
  Vampiro (ele sangra pra curar), ver _tick_vampire_blood_bond em
  troop_combat.gd. Reusa o desenho da corrente de rune_core_drag_effect.gd.
- "decapitate_level": a partir deste nível, ao sofrer dano LETAL uma vez,
  em vez de morrer ele se DIVIDE: a cabeça ("vampire_head", "head_hp" de
  vida) sai voando como drone e o corpo ("vampire_body", "body_hp")
  continua marchando com TAUNT. Cabeça viva no fim da virada = recompõe com
  "recompose_hp" de vida. Ver _decapitate_vampire em troop_abilities.gd.
recompose_hp: vida do Vampiro nível 3 ao se reunificar (ver
_resolve_decapitations) — ~30% do máximo dele no nível 3 (27 de vida real
= 9 base x hp_mult 3), como HP REAL, não fração.
```

<a id="bloco-11"></a>
## `bloco-11`

```
Partes da Decapitação do Vampiro (2026-08-31, ver _decapitate_vampire). Não
nascem de torre nenhuma — só existem quando o Vampiro nível 3 perde a
cabeça. Usam a MESMA cena de corpo (Vampire.tscn), forçadas nas animações
head_*_lvl3 / body_*_lvl3 que o usuário desenhou (ver _animation_for em
troop_visuals.gd).
- cabeça: voa alto, imune a efeito de chão, cada acerto cura o CORPO ("Fome").
- corpo: lento, corpo a corpo, "taunt" puxa o foco dos inimigos perto ("Isca").
```

<a id="bloco-12"></a>
## `bloco-12`

```
"cast_duration": antes de disparar, ele entra em "casting" (ver
_resolve_pending_casts em troop_system.gd) por esse tempo — mostra a
animação casting_*_lvl* (Lich.tscn) em vez de atirar na hora. Alterna
entre 2 skills a cada conjuração, em sequência (ver
LICH_SKILL_ROTATION em troop_combat.gd): Tornado de Fogo / Pilares de
Fogo. Era gelo (Míssil Arcano ciano + Nova de Gelo), retematizado pra
fogo 2026-08-27 — pedido original 2026-08-22. Chegou a ter o Grimório
no meio (3 skills) no mesmo dia, mas o usuário tirou na hora ("skill
antiga, os livros") — a função continua no código, só não é chamada.
cast_duration 0.6 -> 1.1 (2026-08-27, pedido do usuário: "ele tá muito
apressado") — dá tempo do momento de reunir chamas (ver
LICH_CAST_GATHER_SCENE) respirar antes do golpe sair.
Skills de NÍVEL (2026-08-31):
- "ember_aura_level": no nível 1 a LichFireAura (cena, ver Lich.tscn) fica
  ESCONDIDA. A partir deste nível ela liga e vira FUNCIONAL — inimigo dentro
  de "ember_aura_radius" pega "queimando" ("ember_burn_damage" por tique) sem
  o Lich precisar atacar (ver _tick_lich_ember_aura em troop_combat.gd).
- "pyre_level": a partir deste nível, ao atacar, o Lich planta uma FOGUEIRA
  no chão à frente (no alvo) que queima por "pyre_duration" seg e acende
  quem passar por cima (ver _plant_lich_pyre em troop_abilities.gd).
```

<a id="bloco-13"></a>
## `bloco-13`

```
--- Exército Infernal (2026-08-24, virou tema DE VERDADE 2026-08-27) —
a marca da casa é FOGO, e desde 2026-08-27 fogo é o ATRIBUTO BASE do
time inteiro (pedido do usuário: "Orc tem força bruta, Vampiro tem
swarm, o Infernal precisa de uma característica que apareça em TODA
unidade"), não só no Demônio — todas as 4 tropas têm "burn_damage"/
"burn_duration" próprios agora (golpe acende o alvo e ele continua
perdendo vida sozinho depois, ver BURN_STATUS/_apply_burn em
troop_combat.gd; "_apply_attack_burn" lê esses 2 campos pra melee E
à distância, mesma função pros dois). "infernal_ember_aura" (ver
INFERNAL_EMBER_AURA_SCENE em arcane_feint_match.gd, instanciada em
troop_movement._instantiate_troop_body): brasa fraca e constante
pendurada no corpo da tropa, sempre ligada — diferente do
BURN_STATUS (que é dano de verdade na VÍTIMA), isto é só a marca
visual de "eu sou do Infernal", ninguém que carrega toma dano por ela.

"burn_damage"/"burn_duration": vida por tique (a cada
TroopCombat.BURN_TICK_INTERVAL) e por quanto tempo o fogo dura no
nível 1 — cada nível de upgrade soma TroopCombat.BURN_DURATION_PER_LEVEL
segundos em cima. Ossos Amaldiçoados (linha de frente, numeroso) e
Diabrete (agora também no PRÓPRIO tiro, além do bônus em quem já
queima) ganham a versão FRACA (1 dano, queima curta) — eles espalham
fogo em quantidade; o Demônio segue com a versão mais forte (dura mais)
porque ele é quem precisa "abrir" queimaduras longas pro Diabrete
explorar depois.
"melee_impact_vfx" "demon_fire": a labareda que sai da ponta do
tridente no 6º frame (ver "demon" em impact_frames.gd) — nasce no
ATACANTE, não no alvo. "hit_flame" "heavy" (2026-08-27, ver
SKELETON_HIT_FLAME_SCENE/DEMON_HIT_FLAME_SCENE em arcane_feint_match.gd
e o match em _resolve_pending_melee_impacts) é OUTRO efeito, separado:
nasce EM CIMA DO ALVO no instante do golpe conectar — é o estouro do
impacto, não a chama saindo da arma. Os dois convivem.
```

<a id="bloco-14"></a>
## `bloco-14`

```
"burn_ignite_only" (2026-08-27, pedido do usuário: "a torre base tá
overpower aplicando burn" — melee_base do Infernal spawna Ossos
Amaldiçoados, numerosos e baratos, então volume de corpos empilhava/
estourava fogo sozinho, sem precisar de nenhuma tropa "de verdade").
Ossos só ACENDE quem está apagado — golpe em quem já está queimando não
soma stack nem renova prazo (ver _apply_burn em troop_combat.gd). Ele
prepara o alvo pro resto do time fechar o combo, não fecha sozinho.
```

<a id="bloco-15"></a>
## `bloco-15`

```
O Diabrete (2026-08-25) é o CARRASCO do exército Infernal, não mais um
atirador qualquer — os campos abaixo:
1) "burn_damage"/"burn_duration" (2026-08-27): o próprio rojão agora
   acende um pouco sozinho, igual toda tropa Infernal — antes ele só
   reagia a fogo alheio.
2) "burn_bonus_mult"/"burn_refresh": o rojão dele dá dano DOBRADO em quem
   já está queimando e ESTICA a queimadura (ver _troop_damage_roll em
   troop_combat.gd). Ainda mais forte atrás de um Demônio (a queimadura
   longa dele), mas agora funciona sozinho também.
3) "recoil_grids"/"recoil_trigger": covarde — se um inimigo chegar a
   menos de "recoil_trigger" grid, ele dá um pulinho pra trás de
   "recoil_grids" depois de cada tiro (ver _apply_shot_recoil). Nunca
   deixa a linha de frente encostar.
4) "death_blast_*": explode ao morrer — dano e fogo em TODO inimigo a
   "death_blast_radius" grid do corpo (ver ts._explode_dying_troop). É
   por MEMBRO do pelotão, cada diabrete estoura o seu.
```

<a id="bloco-16"></a>
## `bloco-16`

```
Beholder Infernal (2026-08-27): até aqui era só um atirador grandão sem
nenhum gancho de fogo, a única peça do time que não jogava o jogo dos
outros dois. Agora o tiro dele é uma bola de fogo — "fireball_radius" ao
redor de ONDE o disparo caiu (alvo mirado incluso) acende/reacende todo
mundo com "fireball_burn_damage"/"fireball_burn_duration" (ver
_resolve_beholder_vampire_fireball em troop_combat.gd, campo separado
de "burn_damage" de propósito — ele já cobre o alvo principal dentro
da própria função, não precisa do caminho genérico). Ele é quem faz a
queimadura render em ÁREA, o Demônio acende 1x1 e o Diabrete executa
quem já está queimando — os quatro agora puxam pro mesmo tema.
Desde 2026-08-27 ele é o ESPECIAL do Vampiro (trocou de time com o Lich,
ver HERO_ROSTERS em MatchConfig.gd), então ganhou "lifesteal" 2026-08-31
pra fechar a marca da casa dos Mortos-Vivos nas 4 tropas (ver bloco do
roster do Vampiro acima). O fogo/bola de fogo continua — herança do
tempo de Infernal, o usuário manteve.
```

<a id="bloco-17"></a>
## `bloco-17`

```
--- Exército Slime (2026-08-26; identidade reescrita em 2026-09-05) —
UMA TROPA, UM VERBO: a linha de frente SE DIVIDE ao morrer, a elite
CORRÓI, o de alcance QUICA (o tiro salta de corpo em corpo) e o Chefe
ENGOLE — mais a ninhada que ele arremessa. GRUDAR não é de nenhuma
delas: virou trabalho exclusivo das TORRES do Slime (Poça/Catapulta/
Núcleo), que é o que faz as duas metades do herói jogarem coisas
diferentes em vez de duas cópias da mesma.

O que havia antes: as quatro cuspiam goo e/ou ácido em alguma variação,
somando ONZE fontes dos mesmos dois status entre tropas e torres. O
usuário: "não sei distinguir direito o que cada coisa faz... só vejo um
monte de gosma e ácido sendo spammado pelas tropas e torres... a única
que faz algo diferente é a melee base que se multiplica".

"split_on_death"/"split_hp_ratio" (Divisão, só o Slime Padrão — a
marca do slot melee_base, não do exército inteiro; Elite/Distância/
Chefe não têm este campo). Cada membro que morre vira N slimes
menores (ver TroopAbilities._split_dying_troop/_resolve_slime_split).
2026-08-28, pedido do usuário: agora CASCATEIA com o nível do reforço
— nível 1 divide uma vez (2 filhotes), nível 2 divide de novo (4),
nível 3 mais uma vez (8). "slime_generation" no filho conta quantas
vezes JÁ dividiu; só continua enquanto generation < visual_level.

vida E ataque dos filhotes usam a MESMA razão, elevada ao número de
divisões (ver ambos em TroopCombat: _troop_max_hp/_resolve_slime_split
e _troop_attack) — com 0,5 isso conserva o TOTAL do pelotão: 8
filhotes de nível 3 (2^3) valem, somados, a mesma vida/ataque de 1
slime original (8 x 0,5^3 = 1,0). A divisão não gera vida/dano de
graça, só reparte em mais corpos e espalha mais — sem isso, oito
slimes de vida cheia ficaria absurdo.
```

<a id="bloco-18"></a>
## `bloco-18`

```
Removido em 2026-10-01. A Slime Elite aplica "corroido" ao acertar: por 3s,
o alvo recebe 20% a mais de dano. O efeito não tem stacks e não altera
escudos ou armadura.
```

<a id="bloco-19"></a>
## `bloco-19`

```
QUIQUE (2026-09-05, ver slime_ricochet.gd + o .tres de tuning dele): o
tiro acerta o alvo mirado e SALTA pro vizinho mais próximo dele,
perdendo força a cada salto — 1/2/3 saltos por nível. Nenhuma chave
aqui: saltos, raio e decaimento moram no Resource, que é editável pelo
Inspector.

Ela cuspia uma poça de goo em área até esta data ("goo_duration"/
"goo_radius", a Cusparada). Saiu porque era a QUARTA fonte de `grudado`
do mesmo herói contando só as torres — o usuário não conseguia
distinguir tropa de torre em partida ("só vejo um monte de gosma e ácido
sendo spammado"). Hoje: grudar é das TORRES, e cada tropa tem um verbo
só — dividir (Padrão), corroer (Elite), quicar (esta), engolir (Chefe).
```

<a id="bloco-20"></a>
## `bloco-20`

```
Chefe: DUAS skills, e nada mais (faxina de 2026-09-05, pedido do usuário:
"vamos simplificar isso, tira isso de bebe dano dos vizinhos, engole e
arremessa"):

1. NINHADA (ver slime_boss_spit.gd + tuning): o tiro dele É uma slime
   viva arremessada. Do nível 2 pra cima sai mais de uma por rajada, e a
   skin do filhote é a slime daquele nível.
2. SUCÇÃO (ver slime_boss_suction.gd + tuning): ele planta, abre a boca
   (a animação de golpe congela nos quadros de boca escancarada), um
   vórtice puxa os corpos em volta — DOS DOIS TIMES — e ele cospe todos de
   volta em arco. Quem é acertado leva dano; a slime ALIADA cuspida volta
   VIVA onde caiu e continua lutando. O inimigo cuspido não volta.

Saíram nessa mesma faxina: "lifesteal" (cura redundante), "damage_share"/
"damage_share_radius" (passivo invisível: ninguém via o Chefe bebendo o
dano dos vizinhos), "corrosive_spit_*" (corroer virou exclusividade da
Slime Elite, grudar virou exclusividade das torres) e "devour_heal"/
"devour_radius"/"devour_enemy_level" (a boca antiga, que acontecia sozinha
a cada tiro sem gesto nenhum — virou a Sucção). Ele fazia SETE coisas e
não lia como nenhuma.

Nenhum número das duas skills mora aqui: os dois .tres de tuning são
editáveis pelo Inspector.
```

<a id="troop-attack-recovery"></a>
## `TROOP_ATTACK_RECOVERY`

```
RESPIRO do ataque: quantos segundos a tropa fica parada em IDLE depois que
a animação de golpe TERMINA, antes de erguer a arma de novo. Pedido do
usuário 2026-08-22 ("elas grudam no inimigo e ficam em attack pra sempre").

Por que "respiro depois da animação" e não "intervalo entre golpes": o
TROOP_ATTACK_INTERVAL (0.72s) media o ciclo INTEIRO, e a animação de ataque
sozinha já dura de 0,67s (orc, 8 frames) a 1,0s (vampiro/beholder, 12
frames) a 12 fps (SPRITE_FPS) — ou seja, o golpe seguinte começava ANTES de
o anterior terminar, e a tropa literalmente nunca passava um frame em idle.
Era esse o "sempre atacando". Contando o respiro DEPOIS do clipe, toda
tropa ganha a mesma pausa VISÍVEL, não importa se a animação dela tem 8 ou
12 frames.

A chave é o SLOT da torre que gera a tropa (ver HERO_ROSTERS em
scripts/ui/MatchConfig.gd), não o tipo: assim os 6 heróis herdam o mesmo
ritmo de graça, sem repetir número em cada uma das ~30 tropas. Quanto mais
forte o golpe, maior o respiro — é o que separa o peso de um "especial" da
enxurrada da linha de frente.
```

2026-09-16: testado em nível 1 (funcionou) e devolvido pro 3 a pedido do usuário.
