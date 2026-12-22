# Notas de `scripts/towers/vampire_tower.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
vampire_tower.gd — módulos do Vampiro e a implementação histórica do Núcleo
de Runas, tirados de tower_system.gd no split de 2026-08-24
(o arquivo tinha passado de 2200 linhas, ver REFACTOR_NOTES.md).
⚠ DONO ATUAL (troca de 2026-08-27, confirmada 2026-09-08): a torre
ESPECIAL deste arquivo — o Núcleo de Runas (_infernal_special_fire /
_rune_core_capture / INFERNAL_SPECIAL_STATS) — é do **INFERNAL (Zarak)**,
NÃO do Vampiro. Quem despacha é tower_combat.gd:
    if hero == "infernal" and slot == "especial":
        core.vampire._infernal_special_fire(cell, owner)
A especial da VELARA é o Olho do Beholder, que mora em infernal_tower.gd
(VAMPIRE_BEHOLDER_*). Os dois arquivos e todos os prefixos de const
ficaram com o nome do dono ANTIGO — as duas torres trocaram de exército e
só o despacho mudou. Não confie no nome do arquivo nem no prefixo da
const: confira o branch de `hero` em tower_combat.gd.

`core` é a referência de volta pro TowerSystem (a fachada que junta os 4
módulos + o core, ver tower_system.gd) — usado sempre que este arquivo
precisa chamar algo que mora no core ou em outro módulo (ex.:
core._tower_level, core._fire_tower_projectile, core.support._apply_
weapon_buff). `game` é a referência de volta pro Node2D da partida —
mesmo padrão de sempre (troops, tower_nodes, etc. viram `game.<nome>`,
tropa/combate viram `game.troop_system.<nome>`). Chamadas a funções
deste PRÓPRIO arquivo continuam diretas, sem `core.`.
```

<a id="vampire-marker-series"></a>
## `_vampire_marker_series`

```
Mesma busca acima, mas coleta uma SÉRIE numerada (tiro1, tiro2, ... até
faltar um número) em vez de um nome único — pra achar de uma vez todos os
pontos de disparo do núcleo de runas, sem precisar saber de antemão
quantos a cena daquele nível tem (3/5/7, ver game.INFERNAL_SPECIAL_STATS).
Varre TODOS os filhos do nível procurando "<prefixo><número>" (ex.:
"tiro1", "tiro3", "tiro5") e devolve as posições ordenadas pelo número —
NÃO para no primeiro furo. A Torre_Infernal_Especial nível 1 só tem tiro1/
tiro3/tiro5 (sem tiro2/tiro4) e um while sequencial simples parava em
tiro2 ausente, achando 1 marcador em vez de 3 (bug 2026-08-21).
```

<a id="vampire-grave-fire"></a>
## `_vampire_grave_fire`

```
Cria uma tropa "renascendo": nasce parada em spawn_pos tocando a animação
de morte DE TRÁS PRA FRENTE (ver game.troop_system._update_troop_visual_node), e só depois
caminha até target_lane antes de virar uma tropa comum (bloco "intro" em
game.troop_system._move_troops/game.troop_system._troops_fight). Usado pelo Chamado dos Mortos
(_vampire_grave_fire) e pelo reviver do núcleo de runas
(_vampire_try_revive) — as duas variantes do vampiro que fazem um morto se
levantar em vez de nascer já de pé.
```

<a id="spawn-pos"></a>
## `spawn_pos`

```
O morto-vivo nasce no marcador "Zombie" (Area2D torre1/NivelX/Zombie que o
usuário desenha na cena) — posição CHEIA do nó. game.troop_system._spawn_
reviving_troop transforma o Y em lane INICIAL, então o zumbi surge na
altura do marcador e desce (devagar, ver walk_in) até a lane da torre —
efeito de "saindo da cova". Sem o nó, cai na célula da torre.
```

<a id="audio-manager"></a>
## `audio_manager`

```
Bug 2026-08-21: essa era a única das 4 torres do vampiro que nunca
chamava o AudioManager — as outras três (_vampire_mist_fire/
_infernal_special_fire/_vampire_ranged_fire) tocam "disparo" a cada
rajada, esta ficou muda desde que ganhou identidade própria. Sem
projétil de verdade (o zumbi nasce direto em cima da torre, ver
game.troop_system._spawn_reviving_troop), então é só o som mesmo, sem play_tower_impact.
```

<a id="vampire-cannon-aim-time"></a>
## `VAMPIRE_CANNON_AIM_TIME`

```
Canhão em cima do túmulo (Torre_Vampire_MeleeBase, nó "canhao" dentro do
nível atual — ver _vampire_cannon_node — boca no Area2D "Tiro1"). Pedido do usuário
2026-08-27: a torre do túmulo, além de erguer o morto-vivo, agora tem um
canhão que GIRA no próprio eixo até o inimigo mais perto (sem limite de
alcance desde 2026-09-07) e cospe UMA bala reta pela linha em que o cano
parou — a bala atravessa o campo e só some ao sair da tela.

NÃO é teleguiado: a direção da bala é a linha cano->boca no instante em que
ela sai (ver _vampire_launch_cannon_ball) e não muda mais — se a tropa
desviar, a bala erra, de propósito. Sem nenhum inimigo em campo, o cano não
gira e nada dispara nesta batida. O "pra onde o cano aponta" é lido do próprio
marcador Tiro1 (vetor pivô->Tiro1), então se o usuário mover a boca na cena
a mira acompanha sozinha — nenhum ângulo de arte fica chumbado no código.

Sequência quando um inimigo entra no alcance: gira o cano pra mirar -> toca
a animação do canhão do 1º frame -> a bala só sai quando a animação chega no
4º frame (VAMPIRE_CANNON_FIRE_FRAME), calculado pela duração real dos frames
(core._sprite_frame_start_time) pra continuar certo se a arte/velocidade
mudar depois.
```

<a id="vampire-cannon-cooldown"></a>
## `VAMPIRE_CANNON_COOLDOWN`

```
Cooldown SÓ do canhão (2026-08-27): ele deixou de disparar junto do spawn de
zumbi e ganhou ritmo próprio, bem mais rápido que o cooldown_mult 4.0/3.2/
2.6 da torre (VAMPIRE_GRAVE_STATS). Igual em todos os níveis por enquanto —
virar tabela por nível aqui se precisar. Tocado por
TowerSystem._update_vampire_cannons.
```

<a id="scan-from"></a>
## `scan_from`

```
Régua da escolha de alvo: a BORDA DA ZONA VIRADA PRA LANE, não o canhão
cru. O pé da torre para na fileira 1 na zona NORTE (colada na lane) mas na
fileira 7 na zona SUL — 1 fileira mais longe da lane que o norte, porque a
6 é reserva do nível 3. Medir pelo canhão fazia a torre do sul alcançar 1
grid a menos que a do norte (queixa do usuário 2026-08-27: "no norte
acerta 3 reto + 2 diagonal, no sul só 2 + 1"). Agora as duas zonas medem
da fileira da zona mais perto da lane — norte não muda (o canhão já está
nela), sul sobe 1. Sem mexer no número do alcance. Fora das zonas largas
(mapa clássico/torre neutra) cai no canhão cru.
```

<a id="distance"></a>
## `distance`

```
SEM alcance (pedido do usuário 2026-09-07): o canhão não usa mais o
quadrado padrão da torre (core._tower_reaches) pra filtrar alvo — a
bala viaja até sair da tela, então mirar só no que está a 2-3 grids
desperdiçava o tiro. Agora ele gira pro inimigo MAIS PERTO do campo
inteiro; `scan_from` (borda da zona virada pra lane) continua sendo a
régua dessa escolha pra norte e sul empatarem.
```

<a id="bloco-10"></a>
## `bloco-10`

```
2) Toca a animação do canhão do 1º frame e 3) só dispara no 4º frame.
ONLINE (2026-09-07): o giro do cano é decisão de SIMULAÇÃO, que só roda no
host — sem gravar, o cliente via a bala sair na direção certa de um cano
apontado pro lado errado. Gravado no MESMO instante em que a animação
toca (depois do tween de mira), pra o ângulo que viaja ser o final.
```

<a id="vampire-cannon-spread-deg"></a>
## `VAMPIRE_CANNON_SPREAD_DEG`

```
Ângulos (em radianos, relativos ao rumo reto) de cada bola da salva por
nível: nível 1 = 1 bola reta; nível 2 = 3 bolas (a reta + uma pra cada lado
a 30°); nível 3 = 5 bolas no MESMO arco de ±30° (reta, ±15°, ±30°). A do
meio é sempre a reta. Pedido do usuário 2026-08-27 (era ±45°, ficou aberto
demais).
```

<a id="bloco-12"></a>
## `bloco-12`

```
ONLINE (2026-09-07): o cliente não simula combate, então sem isto a bala
simplesmente não existia pra ele — e agora que ela atravessa o campo
inteiro, era o tiro mais visível do jogo faltando do outro lado. Vai o
RUMO, não um ponto de chegada: ela não tem alcance (ver
NetMatch.record_straight_shot). Uma gravação por bola da salva.
```

<a id="vampire-grave-hit-frame"></a>
## `VAMPIRE_GRAVE_HIT_FRAME`

```
Golpe da mão fantasma (2026-08-22, pedido do usuário: "o ataque da torre do
zumbi também causa dano"): a lápide não é mais só invocação, bate no
inimigo mais perto dela dentro do alcance padrão da torre. Usa a
MESMA cena configurada em level_N_projectile_scene da própria torre
(tower.gd/get_projectile_scene, ver _fire_tower_projectile) — o usuário
desenhou Fantasma_Lapide.tscn: um fantasma que golpeia de cima pra baixo.
Reposicionado 2026-08-22 (pedido do usuário: "ele some no meio da
bagunça perto do alvo, vamos fazer ele spawnar em cima da torre mesmo,
parado, e atacar com um projétil"): o fantasma agora nasce PARADO na
própria torre (não mais em cima do inimigo, longe da câmera do jogador) e,
no golpe de verdade, lança uma bolinha de partícula
(game.VAMPIRE_GRAVE_BOLT_SCENE, ver _launch_vampire_grave_bolt) até o
alvo — só ela carrega o dano agora, o tapa do fantasma é puramente
visual. O golpe acontece quando a ANIMAÇÃO chega no frame de verdade (7º
frame, índice VAMPIRE_GRAVE_HIT_FRAME), não no instante em que a rajada
dispara — calculado pela duração real dos frames anteriores em vez de um
tempo fixo, pra continuar certo se o usuário reeditar a arte/velocidade
depois.
```

<a id="launch-vampire-grave-bolt"></a>
## `_launch_vampire_grave_bolt`

```
Bolinha de ectoplasma (game.VAMPIRE_GRAVE_BOLT_SCENE, Particles2D puro,
sem sprite) que sai da própria torre — onde o fantasma bateu — até o
inimigo, carregando o dano da lápide (ver _vampire_grave_strike acima).
Mesmo padrão de voo/impacto de _vampire_mist_strike (elite do vampiro).
```

<a id="vampire-mist-trigger-rect"></a>
## `_vampire_mist_trigger_rect` (APAGADA em 2026-09-28)

```
Era o retângulo do alcance PADRÃO do melee_especial (core._tower_range_rect),
e _vampire_mist_fire escolhia os alvos com `rect.has_point`. Saiu porque o
retângulo NÃO passa pela regra de 2026-09-28 "toda torre só ataca a própria
lane" (TowerGeometry._in_own_lane) — as outras elites passam, via
_tower_reaches. Com a névoa guiada o erro ficaria VISÍVEL: o fio sairia do
caixão e atravessaria pra lane do outro lado.

Hoje o alvo é escolhido com core._tower_reaches(cell, pos): o mesmo anel da
elite + só a própria lane. É o mesmo teste que pinta o tapete laranja do
hover (TowerGeometry._tower_reaches_for_overlay), então o que a torre mostra
e o que ela acerta voltam a ser a mesma área.
```

<a id="nevoa-guiada"></a>
## NÉVOA GUIADA (`_vampire_cultist_ritual`, 2026-09-28)

```
Pedido do usuário: a elite do Vampiro tinha duas coisas — a mordida da
névoa no caixão e a leva de esqueletos. Ficou só a névoa: um fio segue cada
inimigo e a salva completa o teto de 2/4/6 tiros no teste atual com pontos aleatórios no
alcance (elite_max_targets), mesmo quando não há inimigos.

Sequência com tuning/vampire_mist_tuning.tres ligado:
  1. Caixão abre, cultista reza, NevoaVerde do caixão acende (igual antes).
  2. Sai um fio de névoa por alvo vivo (VampireMistVolley.launch), da
     posição da NevoaVerde; tiros que faltam até o teto do leque seguem para
     pontos aleatórios do alcance (EliteVolley.fill). `launch_delay` no .tres
     atrasa a saída (0 = junto com a névoa do caixão).
  3. O fio teleguiado persegue o alvo; na chegada fere uma vez (com a célula
     da torre, então passa pela régua da elite e pelo painel de dano), mostra
     MissileImpactEffect e esconde o sprite do projétil. Os tiros em ponto
     voam em linha reta, acertam a área no pouso e mostram o mesmo impacto.
  4. O caixão fica aberto até o último fio sair e depois fechado pelo mesmo
     tempo que ficou aberto, antes de aceitar outra salva.

O que saiu NESSE modo: a mordida no caixão (VAMPIRE_MIST_DAMAGE_PER_PULSE) e
os esqueletos. A salva cheia continua ativa: sem inimigos, o caixão abre e
atira para pontos aleatórios. Desligar `enabled` no .tres volta aos
projéteis-esqueleto, mantendo a salva cheia.
```

<a id="vampire-mist-fire"></a>
## `_vampire_mist_fire`

```
melee_especial do vampiro ("Caixão elite" -> Emboscada, ver
game.VAMPIRE_MIST_STATS): pulsa numa área quadrada fixa (ver
_vampire_mist_trigger_rect — não usa o range genérico de
melee_especial). O bônus de dano nos aliados foi REMOVIDO (pedido do
usuário 2026-08-27: "não vai ter") — a torre agora só afeta inimigo. Com
névoa guiada ativa, o ritual do cultista abre o caixão e solta fios contra
alvos distintos, completando a salva em pontos aleatórios; com o tuning
desligado, usa a mordida e os projéteis-esqueleto.
```

<a id="enemies"></a>
## `enemies`

```
Alvos guardados como Dictionaries (tipo-referência), não índices — o
ritual do cultista só golpeia depois de um atraso (a reza, ver
_vampire_cultist_ritual), e game.troops pode ter sido reindexado nesse
meio-tempo (mesmo bug 2026-08-23 já documentado em _infernal_special_fire).
```

<a id="vampire-cultist-pray-animation"></a>
## `VAMPIRE_CULTIST_PRAY_ANIMATION`

```
Sequência inteira do Caixão elite (pedido do usuário 2026-08-27, ver
Torre_Vampire_MeleeEspecial.tscn: "Cultista" AnimatedSprite2D + 3
TileMapLayer de caixão (Fechado/Aberto/Vazio) + CPUParticles2D
"NevoaVerde", todos dentro de torre1/NivelX):
  1. TELEGRAPH (aqui, imediato): cultista reza (down_pray), caixão
     fechado -> aberto, névoa verde acende, e É NESTE EXATO INSTANTE que
     o odor bate: todo inimigo na névoa fica ENJOADO (marcha lenta, ver
     TroopCombat.NAUSEA_STATUS). Substitui o recuo de 1 grid de 2026-08-27
     (queixa do usuário 2026-08-30: empurrar de volta anulava o avanço da
     lane inteira sem contrapartida). O timing continua o mesmo — casado
     com a abertura do caixão, não com o fim da reza.
  2. Só quando a reza TERMINA (duração real da animação, não um tempo
     fixo) é que a segunda metade dispara (_vampire_unleash_cultist): o
     caixão troca aberto -> vazio e uma LEVA de projéteis-esqueleto sai de
     "Tiro1", cada tiro guiado contra um inimigo DISTINTO. Tiros que sobram
     caem em pontos do alcance e acertam a área no pouso (ver
     _vampire_launch_skeleton_wave/_vampire_launch_skeleton). Os projéteis
     nunca entram em game.troops: não são alvos, não atacam e não seguram a
resolução da virada. O nível 1/2/3 seleciona a aparência do projétil,
sem criar HP ou grupo de combate. A reza e cada disparo escalonado carregam
o `beat` de origem; callback atrasado de uma virada anterior é descartado e
projétil em voo se desfaz na mudança de `beat`, sem ferir tropas da rodada
seguinte.
Sem os nós na cena (Nivel2/Nivel3 ainda não têm o Cultista/caixão
desenhados, ver a .tscn), cada etapa visual vira no-op graciosamente.
```

<a id="vampire-mist-damage-per-pulse"></a>
## `VAMPIRE_MIST_DAMAGE_PER_PULSE`

```
Dano garantido do PRÓPRIO baforão a cada abertura do caixão (2026-08-30,
pedido do usuário: "a névoa tem que dar um dano"). Fixo por nível e
pequeno de propósito; o dano principal vem dos projéteis-esqueleto
(VAMPIRE_MIST_STATS.damage 3/6/10). A mordida evita que a nuvem seja só
atraso + lentidão. Mesma filosofia do tique fixo da área do caixão
arremessado (VAMPIRE_COFFIN_DAMAGE_PER_TICK).
```

<a id="vampire-skeleton-launch-stagger"></a>
## `VAMPIRE_SKELETON_LAUNCH_STAGGER`

```
APAGADA em 2026-09-18. Era 0.12s fixo entre um esqueleto e o próximo, e a
leva era "1 esqueleto por NÍVEL da torre" (1/2/3).

Duas coisas mudaram no dia em que as 4 elites foram padronizadas:
- a quantidade virou o TETO DO LEQUE (elite_max_targets, 3/6/9), igual às
  outras três elites. Antes o caixão MORDIA até 9 na névoa e só perseguia
  3 — a névoa e a leva discordavam.
- o passo virou EliteFanCadence.step_for: fração da recarga em vez de
  segundos fixos, então 3 e 9 esqueletos levam o mesmo tempo total e a
  salva nunca atropela a seguinte.

A arte do esqueleto só tem 3 degraus, então o 4º alvo em diante repete o 3
(clampi em skeleton_level).
```

<a id="vampire-show-coffin"></a>
## `_vampire_show_coffin`

```
Garante a regra dos 3 nós de caixão (pedido do usuário 2026-08-27: "qnd
um tiver visível todos os outros ficam invisível") — só 1 dos três
(Caixao_Fechado/Caixao_Aberto/Caixao_Vazio) fica visível por vez, sempre,
em vez de cada chamador ter que lembrar de apagar os outros dois na mão.
```

<a id="mist-bite"></a>
## `mist_bite`

```
NO INSTANTE em que o caixão abre, o odor bate: TODO inimigo capturado no
telegraph que ainda esteja vivo fica enjoado (marcha lenta enquanto o
fedor gruda, ver TroopCombat.NAUSEA_STATUS). Substitui o recuo de 1 grid
de 2026-08-27 — empurrar de volta anulava esforço de lane inteiro sem
contrapartida (queixa do usuário 2026-08-30). Junto vem a mordida fixa da
própria nuvem (ver VAMPIRE_MIST_DAMAGE_PER_PULSE) — passa pelo
_apply_tower_hit pra pegar o painel de dano igual a qualquer dano de
torre e já limpar quem morreu.
```

<a id="vampire-unleash-cultist"></a>
## `_vampire_unleash_cultist`

```
Segunda metade da rajada — o caixão continua ABERTO daqui em diante (não
troca mais aqui, ver _vampire_launch_skeleton_wave): pedido do usuário
2026-08-27, "quando o caixão estiver no node aberto, ele vai ficar nesse
node até todos os esqueletos forem arremessados, só aí fica vazio".
```

<a id="vampire-launch-skeleton-wave"></a>
## `_vampire_launch_skeleton_wave`

```
A leva inteira da rajada usa o teto do nível (2/4/6 no teste atual). Cada alvo vivo
capturado recebe no máximo um projétil; os tiros restantes são enviados a
pontos aleatórios do alcance pela salva cheia (EliteVolley). Alvo mais
perto primeiro (recalculado AQUI, não no momento em que o telegraph começou
— a reza levou tempo, os inimigos andaram). Os projéteis saem escalonados
por EliteFanCadence.step_for e usam o esqueleto animado só como aparência;
nenhum deles vira entrada em game.troops. O caixão só troca pra vazio
DEPOIS do último disparo sair; sem alvo vivo, a salva de pontos ainda sai
quando a salva cheia está habilitada.
```

<a id="vampire-launch-skeleton"></a>
## `_vampire_launch_skeleton`

```
Um nó animado em `VampireSkeletonProjectile.tscn` sai de "Tiro1" e persegue
a posição atual do alvo como projétil. Ele aplica dano ao contato e gera o
efeito de osso, mas nunca cria Dictionary em `game.troops`; por isso outras
torres e tropas não podem escolhê-lo como alvo e ele não interfere na
passagem de turno. O host resolve o impacto, e `NetMatch.record_projectile`
envia o voo visual ao cliente. Para os tiros que sobram na salva cheia,
`launch_ground` voa até o ponto sorteado e chama `EliteVolley.ground_hit`
no pouso. `level` (1/2/3) muda apenas o sprite.
```

<a id="vampire-coffin-tower-cap"></a>
## `VAMPIRE_COFFIN_TOWER_CAP`

```
alcance do vampiro ("Caixão arremessado", ver game.VAMPIRE_RANGED_STATS):
o caixão mira o grid do alvo de maior HP no alcance e alterna o pouso entre
o grid dele e 2 grids à frente. Cai fechado e fica plantado; depois abre e
aplica a pancada e a lentidão somente à tropa escolhida. Teto de caixões vivos
por TORRE (2026-08-27: era por
lane, trocado a pedido do usuário) é VAMPIRE_COFFIN_TOWER_CAP — 2 para
nível 1/2; nível 3 furava pra 4 (2 marcadores "tiroN" físicos), mas caiu
pra 3 (nerf 2026-08-27, "muito forte" com 4). O pouso SEMPRE alterna entre
o grid do alvo e 2 grids à frente dele (_vampire_coffin_landing_x) — não
empilha tudo no mesmo grid nem só afasta cada vez mais.
```

<a id="vampire-coffin-damage-per-tick"></a>
## `VAMPIRE_COFFIN_DAMAGE_PER_TICK`

```
Dano de impacto do caixão. NÍVEL 1 é a base (era fixo pra todos até
2026-09-08 — "24+ de dano num caixão só matava pelotão inteiro", pedido do
usuário 2026-08-27); a partir de 2026-09-08 o nível do caixão engrossa a
névoa: nível 2 dá +50%, nível 3 dá +100% sobre esta base (pedido do usuário).
OBS: com a base em 1 e o dano por tique sendo inteiro, nível 2 (1,5) e nível
3 (2) arredondam pro mesmo 2 — pra separá-los de verdade a base precisa subir.

2026-09-11 — A PANCADA MUDOU DE LUGAR (pedido do usuário: "fazer o caixão
causar dano direto em vez de não causar dano"). O caixão de TORRE esmaga na
queda, uma vez, com o dano da régua do arquétipo alcance; os tiques seguintes
não tiram vida, só renovam a lentidão. Em 2026-09-16, dano e lentidão foram
limitados à tropa selecionada: a névoa visual não afeta tropas vizinhas. A
arte, o voo, o quique, a abertura e o teto por torre continuam iguais.

Por que mudou: o caixão era a única torre do jogo cujo dano NUNCA passava por
_tower_damage — o tique chamava _damage_group direto lá no
projectile_caixao_vampire.gd, com 1-2 de dano fixo. Ou seja, a torre de
ALCANCE do vampiro ignorava a régua inteira, e a identidade do arquétipo
("agulha": tiro raro e forte, um golpe) não existia nela: era uma zona de DOT.

Os números daqui viraram FALLBACK: `impact_damage` é montado como
(dano por tique x mult do nível) x nº de tiques, o total que o caixão dava
antes, e só vale quando a régua está desligada. Com a régua ligada quem manda
é alcance_damage_l1..l4.

O caixão do ULTIMATE da Velara não mudou: ele não passa impact_damage nem
tower_cell, então segue batendo em tique, cru, como barricada.
```

<a id="active"></a>
## `active`

```
Teto de caixões vivos por TORRE (não por lane): o caixão agora fica
plantado batendo em área por alguns tiques (ver
projectile_caixao_vampire.gd), então sem este teto a mesma torre
entulharia o mapa de caixões abertos sobrepostos.
```

<a id="target-pos"></a>
## `target_pos`

```
Y do pouso = a ALTURA REAL do alvo, não game.ORIGIN.y + lane*CELL. Na cena2
(campo único, ver wide_central_lane) `target.lane` é um id só pra faixa
inteira (FIELD_LANE) e a altura de verdade é o wide_offset 0..1 dentro dela,
somado por game._troop_visual_row — sem isso, TODO caixão pousava na borda
de cima do campo, até FIELD_SPAN (3 grids) acima de onde a tropa marcha
(queixa do usuário 2026-09-09: "cai num lugar nada a ver, não acerta
ninguém"). O X continua sendo o do grid `landing_x` pra casar com a área de
dano por COLUNA do caixão (ver projectile_caixao_vampire._deal_aoe_tick).
```

<a id="shot-positions"></a>
## `shot_positions`

```
Sai do(s) marcador(es) "tiroN" que o usuário desenha na cena de cada
nível (ver _vampire_marker_series). Nível 3 tem "tiro1" e "tiro2", mas
só UM atira por rajada, alternando — junto com o cooldown de 1s do
nível 3 (ver game.VAMPIRE_RANGED_STATS), isso faz cada marcador disparar a
cada 2s, intercalados por 1s (pedido do usuário). Sem marcador nenhum,
cai no centro da torre pra nunca ficar sem projétil.
```

<a id="vampire-coffin-landing-x"></a>
## `_vampire_coffin_landing_x`

```
SEMPRE alterna entre 2 pousos por torre: o grid do alvo, ou 2 grids adiante
dele (na direção de onde o alvo veio) — pedido do usuário 2026-08-27, era
só "empurra 2 grids se o único caixão vivo cair na mesma lane", o que
deixava tudo empilhado no mesmo grid sempre que havia >1 caixão vivo
(nível 3) ou quando o alvo mudava de lane.

O pouso "+2 grids" NÃO PODE furar o alcance da torre — bug 2026-08-27
(pedido do usuário: "a torre tá atirando muito mais longe" que o overlay
laranja): o alvo escolhido já está dentro do alcance, mas empurrar 2 grids
pra FORA dele podia jogar o caixão bem além do círculo. Se isso acontecer,
pousa 2 grids pra TRÁS (rumo à torre) em vez de pra frente — ainda dá um
pouso diferente do 1º, sem nunca sair do alcance real.
```

<a id="forward-pos"></a>
## `forward_pos`

```
Mesma correção do pouso em _vampire_ranged_fire: a checagem de alcance do
"+2 grids" tem que medir contra a altura REAL do alvo (wide_offset), senão
no campo único ela testa um ponto na borda de cima do campo e o resultado
forward/back sai errado.
```

<a id="vampire-coffin-tick-count"></a>
## `_vampire_coffin_tick_count`

```
Quantos tiques de área cada caixão dá — varia por SCENE, não só por nível:
nível 1 (Projectile_Torre_Vamp1) e nível 2 (Vamp2) têm cena única por
nível; nível 3 dispara de 2 marcadores com cenas DIFERENTES por tiro (ver
_vampire_marker_series/get_projectile_scene_for_shot em tower.gd) —
shot_index 0 é Vamp3A (4 tiques, igual ao nível 2), shot_index 1 é Vamp3B
(3 tiques, igual ao nível 1). Pedido do usuário 2026-08-27.
```

<a id="vampire-special-fire"></a>
## `_infernal_special_fire`

```
especial do infernal ("Núcleo de runas", ver game.INFERNAL_SPECIAL_STATS): dispara
uma rajada de N caixões, um de cada marcador "tiroN" desenhado na cena
(ver _vampire_marker_series), escalonados visualmente a
game.INFERNAL_SPECIAL_SHOT_STAGGER — o dano é aplicado na hora, só o VOO do
projétil é que fica staggered (mesmo truque de game.troop_system._fire_beholder_projectiles).
Cada tiro mira um inimigo DIFERENTE no alcance — bug 2026-08-22 (pedido do
usuário, comparando com a Entrada da Caverna do orc: "MUITO mais forte"):
antes ciclava pela lista de alvos (shot_index % enemy_indices.size()),
então com só 1 inimigo no alcance a rajada inteira (3/5/7 tiros) caía nele
sozinho — 42 de dano em 1,3s no nível 3. Agora dispara no MÁXIMO 1 tiro por
inimigo distinto; com menos inimigos que tiros, sobra tiro sem sair (a
torre não "desperdiça" dano empilhando no mesmo grupo). Termina tentando um
_vampire_try_revive — mesma batida, porque o usuário quer os dois no mesmo
cooldown.
```

<a id="target-troops"></a>
## `target_troops`

```
Pega os Dictionaries dos alvos JÁ AQUI, todos de uma vez, antes de
qualquer tiro sair — bug 2026-08-23 ("Invalid access of index...
on Array[Dictionary]"): o tiro do shot_index 0 (sem atraso, ver
is_zero_approx abaixo) chama _vampire_launch_special_shot NA HORA,
que pode matar um grupo e chamar _set_troops (troca game.troops por
um array novo, mais curto). Reindexar game.troops[target_index]
DEPOIS disso, pros tiros seguintes da mesma rajada, usava um índice
que não existe mais no array trocado. Guardando os Dictionaries
(tipo-referência em GDScript) antes do loop, cada tiro usa o alvo
certo mesmo que o array por trás já tenha mudado.
```

<a id="bloco-36"></a>
## `bloco-36`

```
Regra atualizada em 2026-09-22: os tiros mantêm a mira e o dano normal. Só
quando um tiro do Núcleo mata, o tentáculo pode buscar aquele cadáver e
revivê-lo para o dono da torre. Conversões por torre limitadas ao nível dela
(1/2/3 no nível 1/2/3). Só cadáveres de inimigos nível 1 ou 2 são elegíveis;
nível 1 tem preferência se houver mais de um cadáver elegível daquele
disparo. Não existe captura de inimigo vivo.
```

<a id="vampire-launch-special-shot"></a>
## `_vampire_launch_special_shot`

```
Um "tiro" da rajada do núcleo de runas: dispara o projétil E aplica o dano
juntos, só quando a vez desse tiro chega (ver o launch_delay escalonado em
_infernal_special_fire) — é isso que faz virar uma cascata de verdade
(impacto visual + barra de vida caindo no mesmo instante, um caixão de
cada vez), em vez de todo o dano cair de uma vez enquanto só o voo dos
projéteis ficava espalhado.
```

<a id="bloco-38"></a>
## `bloco-38`

```
2026-08-26: o dano deste tiro deixou de sair aqui e passou a viajar com
o caixão (ver `on_hit` em core._fire_tower_projectile). O escalonamento
entre os tiros da rajada continua igual — o que muda é que agora cada
barra de vida cai quando O SEU caixão encosta, não quando ele sai.
```

<a id="rune-husk-hp"></a>
## `RUNE_HUSK_HP`

```
Agarra o grupo: o time vira JÁ o do dono (ninguém mais mira nele), vira 1
membro INVULNERÁVEL durante o ritual (um caixão em voo ou um inimigo de
passagem não pode matá-lo no meio do reboque — HP volta ao normal na
soltura, ver troop_movement._move_troops), e entra no estado de movimento
"rune_captured" que o reboca até o marcador "revive", segura RUNE_HOLD_DUR e
devolve marchando, corrompido. O tentáculo (rune_core_drag_effect.gd)
desenha a corrente seguindo o CORPO real.
```

<a id="vampire-ranged-play-attack"></a>
## `vampire-ranged-play-attack`

```
2026-09-22: a torre de ALCANCE (arte nova do PixelLab, "Coveiro" — vampiro
coveiro com pá, gerado nesta sessão a partir de arte_ideias/vamp_alcance_n1/)
trocou o caixão estático (t1/t1_2/caixaN/tN, Torre_Vampire_Alcance*.tscn
antigos) por um corpo AnimatedSprite2D único ("Coveiro" dentro de cada
NivelX), com animações "idle" (respiração) e "attack" (enfia a pá e
arremessa pra frente). Segue o MESMO padrão do braço da catapulta do Slime
(slime_tower.gd._play_catapult_arm/_on_catapult_arm_finished) — toca
"attack" quando a torre realmente vai atirar (best_index >= 0, ANTES do
teto de caixões vivos, senão a torre "golpeia" sem soltar caixão quando o
teto está cheio) e volta pro "idle" sozinha via animation_finished.

O caixão (Projectile_Torre_Vamp1/2/3A/3B) continua exatamente igual — só o
CORPO da torre ganhou animação; o projétil nunca foi tocado.

N1/N2 usam a mesma receita de ataque (v3, "digging... then hurling
overhead"). N3 teve retrabalho grande: o arco de pedra atrás da cabeça
brigava com qualquer golpe "por cima" — a pá sumia ou virava borrão em 6
tentativas (v3 comum, PRO de 20 gerações incluído). Resolvido trocando de
motor: animate_image_pixminimax direto na rotação sul (não é "animação de
character" do PixelLab, é animação de imagem solta), com
first_frame=last_frame=rotação sul pra fechar o ciclo, 12 quadros gerados
(13 total). Ver arte_ideias/vamp_alcance_n1/ids.md pra ids/receita completa.

Quadros de cada nível foram RENORMALIZADOS pra um canvas único por nível
(idle e attack looks o MESMO canvas), ancorados pelos PÉS e centralizados —
os jobs de animação do PixelLab crescem o canvas conforme o movimento
("silhouette growth"), então idle/attack nasceram em tamanhos diferentes;
sem essa renormalização o personagem "pularia" ao trocar de animação.
Script de referência: arte_ideias/vamp_alcance_n1 (scripts inline da sessão,
não versionados — refazer se precisar).

N1 REFEITO MENOR (2026-09-22, ele: "está muito grande"): o N1 em tela 52
(39fc859f, 47x49) ficava quase do tamanho do N2 (52x54). Novo N1 = "Vamp
Alcance Coveiro N1 p40 a" (772be082-02a8-4e05-85f8-43367815bd94, tela 40,
38x36 de conteúdo; sem lápide) — idle 9q + attack 11q ("digs... hurls
overhead", end_frame = rotação sul). Montado por
tools/monta_torre_vamp_coveiro.py (versionado; só troca o bloco de quadros e
o position do "Coveiro"/"tiro1" na cena, chão fixo em y=27 do Nivel1). O N1
antigo ficou em arte_ideias/vamp_alcance_n1/backup_N1_tumulo52/.

Posições (sprite.position do "Coveiro", marcador "tiroN") foram calculadas a
partir do "chão" aproximado do art antigo (~y=24 dentro de Nivel1), NUNCA
visto rodando no editor (ver feedback_no_game_testing) — conferir e ajustar
o Y na mão se o personagem parecer flutuar ou afundar no grid.
```
