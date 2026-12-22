# Notas de `scripts/troops/troop_beholder.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
troop_beholder.gd — os tiros do BEHOLDER (quebra de troop_abilities.gd,
2026-09-09). De onde sai o disparo, o kamehameha, a rajada de olhos e o
piscar de cada um, o despacho por tipo de projétil e a reserva de vaga de
lança no alvo (pra duas lanças não empilharem no mesmo corpo).
```

<a id="entry-spear"></a>
## `entry_spear`

```
BUG 2026-09-04 (o jogo fechava na 2ª lança, "Trying to assign
invalid previously freed instance"): tipar esta var como Node2D
ANTES de checar is_instance_valid quebra na própria atribuição
quando a referência já foi liberada (mesmo aviso já registrado no
comentário de _troop_marker_position, "is_instance_valid ANTES do
'as Node2D'"). Sem tipo aqui, valida, só DEPOIS usa como Node2D.
```

<a id="beholder-shot-origin"></a>
## `_beholder_shot_origin`

```
Origem da explosão ocular do Beholder Infernal — reescrita do zero,
ISOLADA de _troop_marker_position (usuário 2026-08-25: os ajustes em cima
do helper genérico não resolveram, pediu pra refazer olhando só pro Tiro1
deste corpo). Sem cache, sem depender de nada calculado em outro frame:
pega o nó "Tiro1" AGORA, direto do corpo visual atual desta tropa,
espelha o X se o sprite estiver de costas (sprite.flip_h — Tiro1 é nó
IRMÃO da AnimatedSprite2D em Beholder.tscn, então nunca gira sozinho
quando só o desenho vira de lado). print() de propósito: se ainda sair do
lugar errado, o Output do Godot mostra as 3 posições pra comparar sem
precisar adivinhar de novo.
```

<a id="beholder-kamehameha-origin"></a>
## `_beholder_kamehameha_origin`

```
Origem do kamehameha do Beholder Infernal (TROPA) — Area2D "Tiro_posicao_
up_down" (pedido do usuário 2026-08-25, isolada de _beholder_shot_origin/
Tiro1 que a Explosão Ocular usa: cada skill sai de um ponto diferente do
corpo). Mesmo espelhamento em X que _beholder_shot_origin (sprite.flip_h
— o marcador é nó IRMÃO da AnimatedSprite2D, não gira sozinho com o
desenho).
```

<a id="beholder-troop-kamehameha-script"></a>
## `BEHOLDER_TROOP_KAMEHAMEHA_SCRIPT`

```
Kamehameha do Beholder Infernal (TROPA) — refeito do ZERO 2026-08-25
(pedido do usuário: "refaça a skill do kamehameha, não reaproveite nada
anterior"), script/visual próprios (ver beholder_troop_kamehameha.gd),
sem nenhuma peça compartilhada com a Torre Vampire Especial. O dano de
verdade é resolvido por quem chama (troop_combat.gd), igual a qualquer
outro tiro à distância — este método só cuida do visual voando até o
alvo.
```

<a id="beholder-eye-shot-script"></a>
## `BEHOLDER_EYE_SHOT_SCRIPT`

```
"Explosão Ocular" do Beholder Infernal (TROPA) — segunda skill,
alternando com o kamehameha acima (ver "beholder_vampire_skill_turn" em
troop_combat.gd). Trocou o campo antimagia (usuário não gostou, pediu
dano de verdade em 2026-08-25). Uma bola de energia sai do Tiro1 e VIAJA
bem devagar (4x mais
lenta que a 1ª versão — pedido do usuário: "tá rápido demais"), piscando
no caminho: cada piscada estoura uma explosão QUE ACERTA A TODOS os
inimigos perto da posição atual dela naquele instante (não só o alvo
mirado no disparo) — pedido do usuário: "a cada piscada ele causa uma
explosão pegando a todos no caminho". Sem golpe único de chegada: são só
as piscadas, espaçadas ao longo do voo (a última cai um pouco ANTES da
bola sumir, pra não brigar com o queue_free do fim do voo). Visual 100%
em código (ver beholder_eye_shot.gd/beholder_eye_burst.gd), inspirado nas
cores reais do olho da tropa (anéis creme/marrom/vermelho + cruz acesa no
centro, referência do usuário).
```

<a id="blink-beholder-eye"></a>
## `_blink_beholder_eye`

```
Uma piscada da bola de energia em voo (ver acima) — revê a fonte do zero
(o Beholder pode ter morrido enquanto ela viajava) e acerta QUALQUER
inimigo perto da posição ATUAL dela, não um alvo fixo — é assim que ela
"pega todo mundo no caminho" em vez de só o alvo original.
```

<a id="stats"></a>
## `stats`

```
Fogo (ver "fireball_*" em troop_registry.gd) — a Explosão Ocular é
a OUTRA skill do Beholder Infernal, além do kamehameha (ver
"beholder_vampire_skill_turn" em troop_combat.gd); sem isto ela
nunca acendia nada, só o kamehameha acendia. Mesmos campos, cada
piscada acende quem pegou.
```

<a id="troop-projectile-scene"></a>
## `_troop_projectile_scene`

```
Devolve a cena de projétil desta tropa: primeiro pergunta ao autoload
TroopProjectiles (ver scripts/troops/troop_projectiles.gd — editável no
Inspector, sem editar código); sem nada lá, pergunta ao script de
comportamento dela (ver _troop_behavior); sem script, ou script sem
opinião sobre isto (get_projectile_scene() devolve null por padrão),
cai no cajado do Beholder de sempre — carregado uma vez só, cacheado por
tipo depois da primeira vez.
```

<a id="fire-beholder-projectiles"></a>
## `_fire_beholder_projectiles`

```
`on_hit` (2026-08-26, pedido do usuário: "o dano só pode ser aplicado
quando o projétil colidir"): o golpe do disparo, entregue como Callable em
vez de aplicado por quem chama na linha seguinte. O grupo lança um projétil
POR MEMBRO, mas o golpe é um só — quem carrega o `on_hit` é o PRIMEIRO
projétil da cascata, o que chega antes. Sem cena de projétil configurada,
o golpe sai na hora em vez de sumir (mesma regra de
TowerSystem._resolve_projectile_hit).
```

<a id="projectile-scene"></a>
## `projectile_scene`

```
Cada membro do grupo lança seu próprio projétil. O intervalo é curto para
formar uma cascata legível sem acumular muitos projéteis em voo de uma vez.
scene_override (2026-08-25, ver "ranged_projectile_override" em
troop_combat.gd): o ataque voador do Diabrete nível 3 usa uma cena
diferente do rojão comum sem mexer em _troop_projectile_scene — essa
continua valendo pra QUALQUER outro disparo do jogo.
```

<a id="source-position"></a>
## `source_position`

```
O projétil sai do marcador "Tiro1" (Area2D) quando a cena da tropa o
define; sem marcador, cai no centro do corpo. _flip_aware_marker_position
espelha o X do Tiro1 do Caçador Orc (Vector2(-17, 4)) quando flip_h está
ligado. A mesma origem é usada no bumerangue do Vampiro se a cena ganhar
esse marcador.
```

<a id="launch-beholder-projectile"></a>
## `_launch_beholder_projectile`

```
`travel_time`: OPCIONAL (2026-09-05, nasceu pro Quique do Slime à Distância —
ver slime_ricochet.gd). <= 0 mantém o RANGED_PROJECTILE_TRAVEL_TIME de
sempre, que é o caso de todo mundo; quem passa um valor está dizendo "este
voo tem outro ritmo" (o salto do quique é um repique, não um arremesso).
```

<a id="continue-ricochet"></a>
## `_continue_ricochet`

```
O ricochete genérico reutiliza o mesmo nó de projétil e, para a partida
online, registra o trecho novo a partir do primeiro alvo. O cliente toca
esse trecho em linha reta com o mesmo tempo do host, sem tentar adivinhar a
decisão de alvo autoritativa.
```

<a id="bloco-14"></a>
## `bloco-14`

```
z_index 0 pros projéteis de TROPA do Slime (Alcance/Chefe, 2026-08-30,
pedido do usuário: "diminua a zindex... pra ficarem abaixo das tropas
e em cima do chão") — mesmo critério de tower_system._fire_tower_
projectile: checa o SCRIPT (projectile_slime.gd é comum às cenas do
Slime), 1 continua o padrão pra qualquer outra tropa à distância.
```

<a id="bloco-15"></a>
## `bloco-15`

```
`level` no evento de rede (2026-09-05): o cliente instancia a mesma cena,
e projétil que muda de cara por nível (skin do filhote do Slime Chefe,
número desenhado no rojão do Diabrete) aparecia sempre como nível 1 lá.
Ver net_match.record_projectile / NetVfxReplay._replay_projectile.
```

<a id="bloco-16"></a>
## `bloco-16`

```
Projétil com voo PRÓPRIO (o rojão serpenteante do Diabrete, ver
projectile_imp_rojao.gd, 2026-08-25): entrega o trajeto e a
autodestruição pra própria cena em vez do tween reto daqui. Qualquer
projétil futuro que queira curva/arco é só ter este método — nenhum
caso especial por tropa mora neste arquivo.
Projétil que expõe `level` desenha o nível do pelotão (hoje só o rojão
do Diabrete) — os outros nem têm a propriedade e seguem iguais.
```

<a id="bloco-17"></a>
## `bloco-17`

```
Lança do Caçador Orc (ver projectile_spear.gd/embed_in_target,
2026-09-04, pedido do usuário: "fazer a spear se prender no inimigo
como se tivesse cravado nele"): opt-in por método, só a cena da lança
tem isto hoje — qualquer outro projétil de tropa ignora a chamada.
Passa a Dictionary do alvo POR REFERÊNCIA (mesmo truque do rojão
serpenteante logo abaixo) pra a lança seguir a posição atual dele
enquanto crava, não um ponto morto no chão.
```

<a id="bloco-18"></a>
## `bloco-18`

```
Correção 2026-08-25 (usuário: "ainda está atravessando o inimigo
sem explodir" — mesmo com só 1 inimigo por perto): o rojão é LENTO
(~1,3s de voo, ver TRAVEL_TIME_MULT) e antes viajava até um
Vector2 CONGELADO no instante do disparo; se o alvo continuava
marchando durante o voo (o dano cheio já sai instantâneo no
disparo, então nada o impede de seguir andando), o rojão chegava
no lugar onde o alvo ESTAVA, cruzando por cima da posição atual
dele sem nunca "encostar" — parecia perfurar mesmo sem nenhum
dano extra rolando. Agora entrega a Dictionary do alvo (por
REFERÊNCIA) + troop_system, pra o próprio rojão perseguir a
posição ATUAL dele a cada frame e pousar assim que encostar de
verdade (ver launch_serpentine/_process em projectile_imp_rojao.gd).
2026-08-26: o rojão é o projétil mais lento do jogo (~1,3s) e era o
caso mais gritante do dano adiantado — a explicação logo acima
("o dano cheio já sai instantâneo no disparo") descrevia justamente
o bug que esta correção fecha. Agora o golpe entra no `landed`,
quando ele encosta de verdade.
```

<a id="bloco-19"></a>
## `bloco-19`

```
Bola em arco (ver Projectile_infernal_alcance.tscn/projectile_infernal_alcance.gd
— usada no ataque voador do Diabrete nível 3, 2026-08-25): API PRÓPRIA,
nasceu pra torre (infernal_tower.gd), não pra tropa — launch() em vez
de launch_serpentine, e um SINAL "landed" em vez de play_impact()
(a cena já se autodestrói sozinha ao emitir). Conecta aqui só pra
pendurar o estouro/som do Diabrete na chegada.
```

<a id="bloco-20"></a>
## `bloco-20`

```
ARCO/SERPENTEIO opt-in (2026-08-30, mesmo mecanismo e mesmo motivo de
tower_system._fire_tower_projectile — "eles estão indo todos retos
igual uma tábua"): metadata/travel_arc_height e/ou travel_wobble_
amplitude na raiz da cena do projétil. Sem nenhuma das duas, cai no
tween reto de sempre.
```

<a id="projectile-flight-z-index"></a>
## `_projectile_flight_z_index`

```
z do projétil DURANTE o voo. A camada dos corpos (game.troop_body_layer) é
z_index 2, então quem voa em 1 passa ATRÁS das tropas — foi o que escondeu a
lança do Caçador Orc a partida inteira (2026-09-14, ver flight_z_index em
projectile_spear.gd). Projétil que expõe a propriedade `flight_z_index` manda
no próprio z; o resto continua exatamente como estava — 0 pros projéteis de
TROPA do Slime (ver bloco-14), 1 pra todo o resto.
```
