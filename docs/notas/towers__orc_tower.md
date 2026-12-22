# Notas de `scripts/towers/orc_tower.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
orc_tower.gd — as habilidades do Orc (arma do Furioso/soco/Caverna que puxa inimigos), tirado de tower_system.gd no split de 2026-08-24
(o arquivo tinha passado de 2200 linhas, ver REFACTOR_NOTES.md).

`core` é a referência de volta pro TowerSystem (a fachada que junta os 4
módulos + o core, ver tower_system.gd) — usado sempre que este arquivo
precisa chamar algo que mora no core ou em outro módulo (ex.:
core._tower_level, core._fire_tower_projectile, core.support._apply_
weapon_buff). `game` é a referência de volta pro Node2D da partida —
mesmo padrão de sempre (troops, tower_nodes, etc. viram `game.<nome>`,
tropa/combate viram `game.troop_system.<nome>`). Chamadas a funções
deste PRÓPRIO arquivo continuam diretas, sem `core.`.
```

<a id="orc-weapon-charge-targets"></a>
## `_orc_weapon_charge_targets`

```
Suporte (melee_base/melee_especial, ver game.TOWER_SUPPORT_STATS): em vez de
mirar inimigo e causar dano, mira tropa ALIADA no alcance e escreve o buff
nela (troop.buffs — a UI de game.status já sabe desenhar esse formato, ver
game.renderer._draw_troop_buff_icons). Reaproveita target_mode do arquétipo: melee_base
e melee_especial são os dois "nearest" (veste/arma um aliado por vez,
balanceamento 2026-08-21 — melee_base era "all"). Quem recebe o buff roda
em rodízio (ver game._pick_round_robin_ally) — "mais perto" sozinho sempre
recaía no mesmo aliado (ele nunca muda de lugar), e virava decoração
enquanto o resto do grupo lutava pelado (queixa 2026-08-21: torre sempre
focando 1 unidade só).
Os `count` aliados (sem arma, já filtrados por quem chama) mais próximos
da torre, ordenados por distância — usado só pela torre elite do Orc (ver
game.ORC_WEAPON_CHARGE_STATS "charges") pra armar vários de uma vez no
nível 2/3, em vez do rodízio de 1-por-vez que o resto do jogo usa.
```

<a id="orc-brute-punch"></a>
## `_orc_brute_punch`

```
Brutamontes do Orc (2026-08-22, pedido do usuário: "só Orc e Vampire" —
ver game.ORC_BRUTE_STATS): EXTRA por cima do buff de arma de sempre —
soca o inimigo mais perto dentro do mesmo alcance do arquétipo, empurra
e atrasa o próximo golpe dele (_apply_tower_stagger, que já existia sem
chamador desde o pivô de suporte de 2026-08-20). Natureza/ReinoHumano/
Slime (mesmo TOWER_SUPPORT_STATS.melee_especial genérico) NÃO chamam
isto — só entram aqui hero == "orc".

2026-09-16: o disparo dos projéteis saiu pra _orc_brute_punch_release e
espera o frame de contato da varrida do cutelo (arte nova do nível 1),
ver docs/notas/towers__orc_brute_swing.md.
```

<a id="orc-cave-trigger-rect"></a>
## `_orc_cave_trigger_rect`

```
Retângulo de captura da caverna: o alcance PADRÃO do arquétipo "especial"
(4 grids em volta do footprint, ver core._tower_range_rect) — não um raio a
partir de "ENTRADA_CAVE" (esse marcador é só PRA ONDE a tropa capturada
caminha, ver _orc_cave_fire/_tower_root_marker_position).

Até 2026-08-30 tinha margem própria (ORC_CAVE_MARGIN + VERTICAL_REACH_BONUS);
a padronização de alcance apagou as duas — a caverna já era "footprint
esticado", que virou a regra de TODA torre, então ela só passou a ler a
mesma função que todo mundo.
```

<a id="bloco-5"></a>
## `bloco-5`

```
Trilha que a tropa agarrada percorre até sumir: o Path2D que o usuário
desenhou dentro do avental de chão ("terreno") em Torre_Orc_Especial.tscn.
Toda a tradução curva-do-editor -> espaço de célula mora em
scripts/towers/orc_cave_path.gd (módulo próprio desde 2026-09-08) — aqui
ficou só o puxão em si.

Antes de 2026-09-08 a trilha era uma fileira de Area2D ("caminho",
"caminho2", "caminho3", "entrada") sob um par de aventais
("terreno_sul"/"terreno_norte"). O usuário apagou o par, deixou um "terreno"
só, e os markers viraram o Path2D — a curva agora se vê inteira no editor
em vez de existir só na cabeça do código.
```

<a id="orc-cave-fire"></a>
## `_orc_cave_fire`

```
especial do orc ("Entrada da Caverna"): escolhe o grupo inimigo mais perto
da boca da caverna dentre os que estão dentro do retângulo de captura
(footprint + margem, ver _orc_cave_trigger_rect) e puxa **1 unidade** dele
pra "entrar" — o resto do trabalho (caminhar até a boca e sumir) é todo de
game.troop_system._move_troops (bloco "outro == entering_cave"), igual ao
"walking_in" da _vampire_grave_fire só que ao contrário. Sem alvo no
alcance, não faz nada nesta rajada (mesmo comportamento de
_vampire_ranged_fire/_infernal_special_fire — o cooldown já reseta de
qualquer jeito, ver _update_tower_attacks).
Bug 2026-08-22: cada item de game.troops é o PELOTÃO inteiro (ver
game.troop_system._group_count/"members"), não uma unidade — marcar
troop["outro"] no dicionário do grupo puxava todo mundo de uma vez pra
caverna. Agora, se o grupo tiver mais de 1 membro, separa uma cópia com
só 1 membro (corpo visual próprio) pra puxar e devolve o resto intacto
na formação; só puxa o dicionário inteiro quando o grupo já tem 1 unidade.
```

<a id="pulls"></a>
## `pulls` / `charges`

```
Reescrito 2026-09-18 (pedido do usuário: "é pra puxar durante o turno
inteiro, não repetir a partida toda"). Virou CARGA POR VIRADA em vez de
cooldown de disparo: game.ORC_CAVE_STATS[nível].charges = quantas vezes
a torre pode puxar NA MESMA virada (1/2/3). _orc_cave_fire guarda, por
célula, quantas cargas já usou nesta virada (_cave_charge_state,
chaveado por game.beat — zera sozinho quando o beat muda). A 1ª carga
sai assim que um alvo aparece no alcance, sem esperar nada; a 2ª/3ª (se
o nível tiver) só liberam ORC_CAVE_SECOND_PULL_DELAY depois da anterior,
senão as tropas caminham coladas pra boca e encavalam uma na outra
(mesmo motivo do respiro antigo, pedido do usuário 2026-08-24). Cada
puxão reescolhe o alvo na hora (quem já está sendo puxado é ignorado,
ver o filtro "outro" em _orc_cave_pull_one).
O despacho genérico (_update_tower_attacks) só entra em jogo pra dizer
DE QUANTO EM QUANTO TEMPO checar (ORC_CAVE_SCAN_INTERVAL, 0.5s, ver
tower_state.gd#bloco-19b) — não é mais o cooldown que decide se pode
puxar; quem decide é o estado de carga acima.
```

<a id="tower-node-for-path"></a>
## `tower_node_for_path`

```
"mouth" = a portinha da caverna: o ÚLTIMO ponto da trilha desenhada na
cena (ver OrcCavePath.mouth_position), senão o centro da célula (a antiga
"ENTRADA_CAVE" foi apagada da cena 2026-08-30). Usado pro puff, pra
escolher o inimigo mais perto e pra ancorar a provocação.
```

<a id="suction"></a>
## `suction`

```
Puff de poeira/pedra na boca — a pista visual IMEDIATA de que a caverna
agarrou alguém (pedido do usuário 2026-08-28), antes mesmo da tropa
começar a andar pra dentro. O rastro que segue o inimigo puxado até
sumir é outro efeito, pendurado no CORPO dele — ver _sync_pull_trail em
troop_visuals.gd, disparado sozinho pelo campo "outro" abaixo.
```

<a id="from-cell"></a>
## `from_cell`

```
A tropa não é puxada em linha reta: ela ANDA pela trilha (Path2D) que o
usuário desenhou no avental — passa pelo lado da caverna, cruza a frente
da portinha e some lá dentro. `outro_curve` é essa trilha já em espaço de
célula, começando de onde a tropa está (ver orc_cave_path.gd); tendo mais
de uma trilha na cena, pega a que começa mais perto dela.

Cena sem Path2D nenhum (ou torre de outro tema reaproveitando o
especial): cai numa reta de 2 pontos até a boca, que é o puxão de antes.
```

<a id="last-point"></a>
## `last_point`

```
_move_troops amostra a curva com sample_baked(dist), que anda em
VELOCIDADE CONSTANTE por ela — igual a um PathFollow2D. O "outro_path"
antigo (lista de pontos + Catmull-Rom no braço) não existe mais: era ele
que acelerava nos trechos curtos perto da portinha e fazia a tropa andar
errática na frente da caverna.
```

<a id="taunt"></a>
## `taunt`

```
Sem write-back por índice de propósito: "pulled" é a MESMA referência que
já está em game.troops (seja o próprio grupo original de 1 membro, seja
o separado que _split_single_member já appendou) — Dictionary em
GDScript é tipo-referência, então as chaves "outro"/etc. acima já
mudaram o registro de verdade sem precisar reatribuir por target_index
(que, depois do split, nem aponta mais pro "pulled" certo).
```

<a id="orc-bastion-fire"></a>
## `_orc_bastion_fire`

```
--- Bastião do Orc (melee_base) --------------------------------------
MUDANÇA DE PLANOS (2026-09-02, pedido do usuário): o escudo virou a
identidade de ATAQUE da torre — ricocheteia entre inimigos "igual ao
Capitão América" — e o armor virou um EXTRA que sai JUNTO, na mesma
rajada, não mais alternado por fase (o sistema de "tower_bastion_phase"
que existia antes foi removido, não é mais lido em lugar nenhum):
  - Nível 1 e 2: 1 escudo (ataque, ricocheteia) + 1 armor (defesa).
  - Nível 3: 2 escudos independentes (cada um com sua própria corrente de
    ricochete, mirando inimigos diferentes quando dá) + 1 armor.
Cada projétil nasce de um node Area2D específico da cena, marcado no
nível certo (torre1/NivelX/<nome>) — não mais do centro da célula:
  - "Shield" -> primeiro escudo, todo nível.
  - "Shield2" -> segundo escudo, só nível 3.
  - "Armor" -> o buff de armadura, todo nível.
Ver _orc_bastion_node_origin. Torre sem o node esperado cai no centro da
célula (game._cell_to_pos), pra nunca ficar muda por causa de arte
faltando.
```

<a id="orc-bastion-node-origin"></a>
## `_orc_bastion_node_origin`

```
Resolve a posição de onde um projétil desta torre deve nascer: o node
Area2D "node_name" (Shield/Shield2/Armor) dentro do nível atual da cena
(torre1/Nivel<level>/<node_name>, ver Torre_Orc_MeleeBase.tscn). Cai no
centro da célula se a torre não tiver esse node — cena antiga sem os
marcadores, ou nível fora do 1-3.
```

<a id="orc-bastion-shield"></a>
## `_orc_bastion_shield`

```
Ato de DEFESA: veste UM aliado (o do rodízio, ver
TowerSupport._pick_round_robin_ally) e joga nele o projétil de suporte da
cena, saindo do node "Armor" — sem ricochete, sem dano. Devolve false
quando não havia aliado no alcance (a torre segue tentando o(s)
escudo(s) mesmo assim, ver _orc_bastion_fire).
```

<a id="orc-bastion-support-scene"></a>
## `_orc_bastion_support_scene`

```
A skin do armor vem do Inspector da torre, UMA POR NÍVEL
(support_projectile_scene_level_1/2/3, ver tower.gd) — cada uma das 3
rajadas tem visual próprio. Nível sem campo preenchido cai no
support_projectile_scene genérico, e esse vazio cai no projétil do nível
(o mesmo do ataque) em vez de não disparar nada.
```

<a id="orc-bastion-attack"></a>
## `_orc_bastion_attack`

```
Ato de ATAQUE: acha o inimigo mais perto no alcance da torre (a partir do
node "shield_node", ver _orc_bastion_node_origin — "Shield" ou "Shield2"),
resolve a cadeia inteira de ricochetes de uma vez (dano aplicado já; o voo
é só o desenho depois) e então anima salto a salto, cada perna nascendo
onde a anterior pousou. "claimed" é COMPARTILHADO entre os dois escudos do
nível 3 (ver _orc_bastion_fire): cada índice que entra na corrente de um é
somado nele, pro outro escudo não mirar o mesmo alvo enquanto houver outro
inimigo disponível.

A cadeia é resolvida ANTES de qualquer dano porque o voo é encadeado por
tween (`on_arrival`): resolver salto a salto durante a animação leria
índices de `game.troops` que já mudaram (grupo morto sai da lista, ver
_set_troops). Devolve false quando não havia inimigo no alcance.
```

<a id="bastion-stats"></a>
## `bastion_stats`

```
O dano do Bastião do Orc vem de game.ORC_BASTION_STATS (2026-08-30) e
só cai no genérico de TOWER_SUPPORT_STATS.melee_base se aquele não
tiver o campo — é o que deixa o Orc bater mais forte sem mexer no
número que Natureza e Reino Humano dividem com ele.
```

<a id="bloco-19"></a>
## `bloco-19`

```
Cada salto parte de ONDE O ESCUDO PAROU, não da torre: só entra na
conta quem está a ORC_BASTION_RICOCHET_RANGE (1 célula) do alvo
anterior. Entre os candidatos o próximo é SORTEADO — pedido do usuário:
"vai ser random, pode ser tanto pra frente ou pra trás", não "sempre o
mais perto".

ATUALIZADO 2026-09-18 (pedido do usuário: "o range mto curto"): o alcance
do salto deixou de ser um flat de 1 célula e virou PackedFloat "ricochet_range"
dentro de ORC_BASTION_STATS — 1 célula no nível 1 (não ricocheteia mesmo,
valor não usado), 2 células no nível 2, 3 células no nível 3. E o sorteio
saiu: agora o próximo salto é o candidato MAIS DISTANTE de onde o escudo
pousou (pedido: "dar preferência a inimigos distantes invés de perto") —
espalha o golpe pelo grupo em vez de morder sempre o vizinho mais próximo.
```

<a id="hop-victims"></a>
## `hop_victims`

```
As VÍTIMAS de cada salto, na mesma ordem das posições. Guardadas como
Dictionary (tipo-referência) e não por índice porque agora cada uma leva
o golpe só quando o escudo POUSA nela (2026-08-26) — até lá game.troops
já pode ter reindexado por causa de um salto anterior.
```

<a id="orc-bastion-shield-scene"></a>
## `_orc_bastion_shield_scene`

```
A cena do escudo de ATAQUE vem do Inspector da torre (ver tower.gd):
"Shield" usa o projétil do nível de sempre (level_1/2/3_projectile_scene);
"Shield2" (só nível 3) usa level_3_projectile_scene_2 — deixa vazio no
Inspector pra ele reaproveitar o mesmo visual do primeiro escudo.
```

<a id="orc-bastion-fly"></a>
## `_orc_bastion_fly`

```
Anima uma perna do voo e agenda a próxima pro momento em que esta pousar
(mesmo encadeamento por `on_arrival` que o escudo genérico já usava, ver
TowerSupport._fire_shield_projectile). Só a primeira perna toca o som de
disparo — o escudo sai da torre uma vez só. "scene_override" segue igual
em toda a corrente (a mesma cena escolhida no Inspector pro escudo que
disparou, ver _orc_bastion_shield_scene).

2026-08-26: o dano do ricochete deixou de cair de uma vez em toda a
corrente ANTES do voo e passou a entrar salto a salto, no pouso de cada
perna — o segundo inimigo da corrente só perde vida depois que o escudo
visivelmente chega nele.
```

<a id="orc-boulder-scene"></a>
## `ORC_BOULDER_SCENE`

```
--- Alcance do Orc (Gnoll de Pedra) -----------------------------------
Pedido do usuário 2026-08-27: "remove o goblin da minha cena e coloca o
Golem (especial da torre do orc)" — a Torre_Orc_Alcance deixou de ter 2
OrcHunter alternando lança e passou a ter 1 StoneGnoll (arte Golem, mesmo
corpo do "especial" de campo, ver troop_registry.gd "orc_shaman") jogando
pedregulho. Mesmo arco de arremesso do golpe de campo dele
(_resolve_boulder_throw_impact em troop_abilities.gd — pedra sobe e desce
em seno, gira no ar), só que mira o INIMIGO MAIS PERTO (não o mais longe:
lá ele intercala com a Onda Gama pra cobrir os dois alcances, aqui é o
único golpe da torre) e o dano/purge são os da torre (core._apply_tower_hit),
não os de tropa. Sem alvo no alcance, não faz nada nesta rajada (mesmo
comportamento de toda outra torre "alcance" — o cooldown reseta de
qualquer jeito, ver _update_tower_attacks).
```

<a id="orc-boulder-marker-name"></a>
## `ORC_BOULDER_MARKER_NAME`

```
Marcador que o usuário desenhou em torre1/NivelX, no lugar exato de onde a
pedra sai. 2026-09-14 (pedido do usuário: "vamos fazer a torre disparar
somente 1 pedregulho usando o Tiro_Esquerda... o 2 eu vou tirar"): eram DOIS
marcadores ("Tiro_Esquerda" e "Tiro_Esquerda2", um pedregulho de cada, os 2
murros da mesma animação do Golem) e virou UM só. O usuário apaga o
"Tiro_Esquerda2" das cenas; o código já não procura por ele, e se o marcador
que sobrou também sumir a pedra nasce no centro da célula.

Nunca foi o par de atirador ALTERNADO de TOWER_SHOOTER_PAIRS (aquilo é pra
corpos DIFERENTES revezando turno; aqui é o MESMO Golem).
```

<a id="orc-boulder-release-frame"></a>
## `ORC_BOULDER_RELEASE_FRAME`

```
"Só lança quando o Golem tiver no sétimo frame de animação" (pedido do
usuário) — index 0-based, então frame 6. As 9 animações "attack_*_lvlN" do
StoneGnoll (ver StoneGnoll.tscn) têm todas 9 frames (0..8); o soco/baque no
chão cai bem nessa vizinhança em todas.
```

<a id="orc-boulder-release-timeout"></a>
## `ORC_BOULDER_RELEASE_TIMEOUT`

```
Se por algum motivo o frame 6 nunca disparar (animação sem esse frame,
sprite sem sprite_frames...), não trava a torre pra sempre sem golpear —
solta na marra depois desse tempo (mais que o suficiente pra qualquer
anim de 9 frames a 15fps terminar, ver "speed" nas animações).
```

<a id="bloco-27"></a>
## `bloco-27`

```
2026-08-31: a Torre_Orc_Alcance voltou a ser SINGLE-TARGET (usuário achou o
dano em área forte demais). O respingo de 1 grid no pouso saiu — só o grupo
mirado leva o golpe. O ataque em área com meio-dano ao redor ficou só com a
TROPA Gnoll de Pedra (ver SPLASH_FALLOFF em troop_abilities.gd).

2026-09-14, o resto do "dano em área": o respingo tinha saído, mas a rajada
continuava sendo DUAS pedras em DOIS alvos distintos (o mais perto e o 2º
mais perto), que na tela lê como splash do mesmo jeito. Pedido do usuário
("tire o splash de dano!! tem q ser single target!!!"): a torre passou a
soltar UMA pedra em UM alvo — o mais perto. Efeito colateral de
balanceamento, de propósito não compensado aqui: o dano TOTAL por rajada
caiu pela metade (cada pedra continua levando o dano cheio da tabela, ver
_orc_boulder_damage_per_rock); se ficar fraca, o ajuste é na tabela de dano
das torres, não em voltar a segunda pedra.
```

<a id="orc-boulder-damage-per-rock"></a>
## `_orc_boulder_damage_per_rock`

```
Balanceamento 2026-08-27 (pedido do usuário: "sim melhor" ao dano CHEIO em
vez de dividir): cada pedregulho leva o dano genérico inteiro de
core._tower_stats(cell) (a mesma tabela de toda torre "alcance", 4/6/6 por
nível — ver TOWER_LEVEL_STATS) — a rajada inteira DOBROU de dano total
(2 alvos, cada um levando o que antes era o golpe único), não fica mais
dividida entre os 2.
```

<a id="orc-boulder-target"></a>
## `_orc_boulder_target`

```
O inimigo MAIS PERTO da torre, dentro do alcance (mesma forma de alcance de
toda torre, core._tower_reaches) e que não esteja sendo puxado pra dentro da
Entrada da Caverna. Devolve {} quando não há ninguém — a rajada inteira é
abortada nesse caso (o cooldown reseta de qualquer jeito, ver
_update_tower_attacks).

Antes de 2026-09-14 isto era _orc_boulder_targets e devolvia DOIS alvos (o
mais perto e o 2º mais perto), um pra cada marcador de tiro — ver bloco-27.
```

<a id="orc-boulder-await-release-frame"></a>
## `_orc_boulder_await_release_frame`

```
Espera o Golem chegar no frame 6 (7º) da animação de ataque que
_play_tower_shooter_attack já disparou, pra só então soltar os pedregulhos
— é o instante em que as duas mãos batem no chão na arte. Sem sprite
válido (torre sem o nó certo), solta na hora, sem esperar nada.
```

<a id="bloco-30"></a>
## `bloco-30`

```
Sendo puxado pra dentro da Entrada da Caverna (ver _orc_cave_pull_one,
troop["outro"] == "entering_cave"): já é dado como perdido, não briga
nem avança (ver troop_combat.gd, mesmo campo) — mirar pedregulho nele
também é bala perdida (reportado pelo usuário 2026-08-31: "a torre de
alcance ainda fica atacando esse enemy sendo que ele já tá
praticamente morto").
```

<a id="land-orc-boulder"></a>
## `_land_orc_boulder`

```
2026-09-14, pedido do usuário: "tira esse efeito de impacto que tá causando no
pedregulho ao atingir o alvo". Saiu daqui o
game.BOULDER_IMPACT_EFFECT_SCENE (res://scenes/Projectiles/
BoulderImpactEffect.tscn) — uma cena só, mas que estoura TRÊS coisas ao mesmo
tempo e por isso parece mais de um efeito: a nuvem de poeira (o CPUParticles2D
"Particles" da cena), um anel de choque desenhado à mão (_ShockRing, dentro de
boulder_impact_effect.gd) e um anel de 7 placas de terra irrompendo em volta
(EarthPillar.tscn, ver PILLAR_COUNT).

A cena continua existindo e NÃO foi mexida: a TROPA Gnoll de Pedra ainda a
usa no arremesso de campo (troop_boulder.gd/_land_boulder_throw). Só a torre
deixou de chamá-la. O som do baque (play_gnoll_boulder_impact) ficou.

Ainda em 2026-09-14, logo depois: "agora faça um efeito de impacto pra esse
projétil, cpu particule simples". Nasceu o
game.ORC_BOULDER_IMPACT_SCENE (res://scenes/Projectiles/OrcBoulderImpact.tscn
+ orc_boulder_impact.gd) — UM CPUParticles2D de terra, gradiente até alpha 0 e
curva de escala encolhendo, todo ajustável no Inspector do nó "Particles". É a
única coisa que a torre estoura no pouso; o efeito antigo (poeira + anel de
choque, já sem as placas) ficou só com a tropa.
```

## orc-bastion-fire — Totem com braços (2026-09-16)

A base melee do Orc virou personagem (PixelLab character v3 "Orc Base A",
totem de madeira com máscara e braços; N1 tela 36, N2 = "A N2 a" tela 44,
N3 = "A N3 c" tela 52). O v3 devolvia um orc de pele verde quando o prompt
tinha "orc"; a saída foi descrever o OBJETO (log pillar, carved mask, iron
bands) sem a palavra.

**O escudo está DESENHADO na arte.** Primeira versão tinha o corpo de mãos
vazias + o escudo como nó `Arma` (cena do projétil), igual ao Ferreiro; ele
reprovou: "a torre fica em idle se mexendo e o escudo parado igual uma pedra".
Refeito no mesmo dia: nosso sprite + tile do escudo do nível (Icons.png
34:20 / 28:20 / 31:20) compostos em `arte_ideias/orc_base_bracos/ref/` e
mandados como `reference_image` do v3 (chars "Totem Escudo N1/N2/N3"), depois
idle (escudo balança com a mão) e ataque (arremessa, mão fica vazia). O N2
(escudo azul-aço) puxou riscos de "energia" nos dois takes — montado tirando
os quadros 3-4 do segundo take. Sem nó `Arma`.

O 1º ataque saiu tímido ("só abrindo os braços, isso não é um atk") — refeito
com 3 takes exagerados por nível (A: ergue acima da cabeça e joga; B: disco;
C: agacha e joga); ele ficou com o A nos 3. Quadro com "energia" (N2 f6, N3 f5)
foi tirado na montagem. Pé do totem 16 px acima do Ferreiro (`PE = 0` no montador;
subiu 1 grid, depois "desce 16 pixel").

`_orc_bastion_fire` toca o "attack" via `OrcBruteSwing` com tuning próprio
(`tuning/orc_totem_throw_tuning.tres`, contato 6/6/5 = quadro em que a mão
aparece vazia; `weapon_node_name` vazio) e só solta escudo + armadura em
`_orc_bastion_release`. Marcadores "Shield"/"Armor" (Area2D) nas mãos.
Montagem: `tools/monta_torre_orc_base.py`. Cena antiga (mesa + manequim) em
`../backup_torres_2026-09-16_base/`. Online: `play_attack(...,
weapon_in_event=false)` — o retrato só toca a animação.
Sondado rodando cena2 (liberado por ele) na 1ª versão; a 2ª passou só no
CompileCheck.

**2026-09-17 — não ficava em idle E parou de fazer som**: mesma causa pros
dois sintomas. `_orc_bastion_fire` não tinha a guarda de "sem alvo, sem
ataque" que `_orc_brute_punch` já tinha. O relógio de ataque
(`tower_attack_clocks`) dispara a torre a cada ~1-1.5s independente de ter
inimigo no alcance; sem a guarda, ela tocava "attack" pro nada sem parar
(nunca descansava em "default" de verdade) E, como `_orc_bastion_attack`
sempre recalcula o alvo na hora do contato e devolve `false` sem tocar som
quando não acha ninguém (linha ~299), toda essa rajada no vazio saía muda —
o que, repetido pra sempre contra uma lane sem inimigo, lia como "a torre
não faz mais som". O som do escudo em si (`TowerSupport._fire_shield_projectile`,
disparo na 1ª perna + impacto no pouso, config em
`AudioManager.tscn::Torres/OrcMeleeBase`) nunca foi tocado — continua
intacto. Corrigido com `if first < 0: return` logo após calcular `first`
em `_orc_bastion_fire`: agora ela só ataca (anima + soa) quando há um
inimigo de verdade no alcance, e descansa em "default" o resto do tempo.

## ENVIAR TORRE — animações de marcha do Totem (2026-09-17)

`transform` / `walk` / `death` nos 3 níveis (v3: transform e death em south,
walk em EAST — virado pra direita, o jogo espelha). O Totem já é personagem
com perna, então `transform` é "prepara pra marchar" (bate o pé, ergue o
escudo) e `walk_attack*` são ALIAS das mesmas AtlasTextures de `attack*`
(`bloco_alias` no montador): mesmo nº de quadros, mesmo contato, zero
crédito. Subpastas `transform/ walk/ death/` em `arr_N*/q16`. Caixa comum
cresceu 2-4 px, pé continua em y=0. Death do v3 "senta e apaga" mais do que
desaba — aceito por ele na tira do N1.

<a id="orc-bastion-stagger"></a>
## `orc_bastion_stagger`

```
STAGGER do escudo do Bastião (2026-09-18, pedido do usuário: causar dano,
tropa entra em hurt, "o shield brilha bastante a cor e para no ar" — e essa
parada tem que travar o inimigo pelo MESMO tempo, virando um hit stop
sincronizado entre projétil e alvo). Números em
tuning/orc_bastion_stagger_tuning.tres (OrcBastionStaggerTuning), por nível
da torre (0.22/0.26/0.3s por padrão) — "Ajuste via Inspector", não const.

REGRA DE ELEGIBILIDADE (pedido do usuário): só trava contra inimigo do MESMO
nível da torre OU MAIS FRACO (troop.visual_level <= tower level). Inimigo de
nível MAIOR não trava — leva só o hurt de cor que já existia antes disto
(damage_flash em troop_combat_damage.gd, incondicional a todo dano). Essa
leitura de "mesmo nível" ficou pro lado permissivo (<=) porque o pedido só
descreveu explicitamente o caso bloqueado ("nível maior não trava"); se a
intenção era travar SÓ no empate exato, trocar o `>` por `!=` em
_orc_bastion_stagger_seconds.

Também só aplica fora de combate: no impacto, `_orc_bastion_stagger_seconds`
consulta `TowerDamage._is_pinned`, que lê o carimbo `engaged_tick` atualizado
durante a briga e mantém uma tolerância curta quando ela termina. Assim o
escudo não congela nem reinicia o ataque de uma tropa em 1x1. A duração é
decidida no impacto e compartilhada pelos dois lados do efeito, pra nunca
dessincronizar:
  - _orc_bastion_land congela o ALVO com TroopHitStop.freeze (mesmo hit stop
    da torre de ALCANCE, ver troops__troop_hit_stop.md) pelo tempo exato.
  - _orc_bastion_shield_glow_hold segura o PROJÉTIL: ele já parou (a viagem
    tween terminou antes deste callback), então só falta NÃO sumir na hora —
    acende o modulate (glow_intensity, a própria cor do escudo, mais
    intensa) e decai de volta ao normal ao longo do MESMO `hold_seconds`,
    liberando (queue_free) exatamente quando o inimigo descongela.

`_fire_shield_projectile` (tower_support.gd) ganhou o parâmetro opcional
`on_landed_visual`: vazio (todo outro chamador — ricochete genérico de
melee_especial, arremesso de armor) mantém o queue_free imediato de sempre;
quando o Bastião do Orc passa um Callable válido, ELE fica dono de liberar o
projétil, e a torre só empurra `hold_seconds` num `.bind()` a mais (a
projeção do próprio nó do escudo chega no callback via o `.bind(projectile)`
que o tower_support.gd aplica por cima).

Vale em TODOS os níveis (inclusive N1, sem ricochete) e em CADA salto da
corrente de ricochete (2026-09-18: "isso vai ficar legal no ricochete tb") —
é por hop, dentro de _orc_bastion_attack/_orc_bastion_fly, então nível 3 com
2 escudos independentes pode travar dois alvos diferentes ao mesmo tempo.
```
