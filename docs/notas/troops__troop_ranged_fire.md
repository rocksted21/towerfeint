# Notas de `scripts/troops/troop_ranged_fire.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
troop_ranged_fire.gd — o disparo à distância genérico de tropa e a
CHEGADA do projétil, tirados de troop_combat.gd no split de 2026-08-31 (o
arquivo tinha passado de 2600 linhas). Aqui mora: o atraso de frame do
rojão (Diabrete nível 1/2), o ciclo "voando" do Diabrete nível 3, o corpo
único de disparo (_fire_ranged_shot_now), a cena de tiro por nível do
Slime, e todo o pacote de impacto que viaja com o projétil e entra na
colisão (dano, suga-vida, fogo, poça de gosma, zona de explosão do
Diabrete nível 3, bola de fogo do Beholder Infernal). Também o coice do
disparo (Diabrete) — a investida do Caçador Orc (recuo+corrida antes do
arremesso) é puro teatro de animação, mora em
troop_visuals.gd/_hunter_charge_offset, não aqui.

As habilidades ESPECIAIS de verdade (cascata de projéteis, kamehameha,
cobra do Vampiro) continuam em troop_abilities.gd — este módulo só
dispara o tiro comum e resolve o que ele carrega na chegada.

`game` é a partida (Node2D); `ts` é a fachada TroopSystem. As chamadas de
volta pros helpers que ficaram em troop_combat.gd (grupo, dano, status,
geometria) passam por `ts.combat.` — mesma convenção cruzada dos outros
módulos. Repasse de 1 linha em troop_combat.gd só pras 6 funções que o
_troops_fight ainda chama direto.
```

<a id="imp-recoil-slide-duration"></a>
## `IMP_RECOIL_SLIDE_DURATION`

```
Recuo real do Diabrete depois de cada tiro (ver "recoil_grids"/
"recoil_trigger" em troop_registry.gd, pedido do usuário 2026-08-25).
Só recua se alguém realmente ENCOSTOU (inimigo a menos de
"recoil_trigger" grid) — sem essa condição ele ia andando de ré o mapa
inteiro atirando, nunca chegava a lugar nenhum.

Reaproveita as mesmas chaves "knockback_*" genéricas que ts._move_troops
já sabe deslizar (mesmo mecanismo do Míssil Arcano do Lich e da cacetada
da arma) — a diferença é que aqui quem desliza é o PRÓPRIO atirador, e o
empurrão não é dano de ninguém: nada de "hurt"/"preso" junto, ele salta
por vontade própria.
```

<a id="imp-flight-cycle-duration"></a>
## `IMP_FLIGHT_CYCLE_DURATION`

```
Duração do ciclo da animação "voando" pro jogo (ver "imp_flying" e
ts._update_troop_visual_node) — um número ESCOLHIDO pra sincronizar a
lógica com o desenho, mesma convenção de LICH_MISSILE_RING_FRAME/
cast_duration (troop_abilities.gd), não lido direto do SpriteFrames.
Calibrado nos 8 quadros a 15fps de "voando_side"/"up_voando" (ver
Imp.tscn) — "down_voando" só tem 4 quadros na mesma velocidade, então
voando de frente/costas o ciclo real passa mais rápido que o game
contabiliza; se não for proposital, vale completar aquela arte pra 8
quadros também um dia.
```

<a id="imp-impact-zone-radius"></a>
## `IMP_IMPACT_ZONE_RADIUS`

```
Zona de explosão do ataque voador (nível 3) — pedido do usuário
2026-08-25. O alvo mirado já levou o golpe CHEIO (antes de chamar isto);
aqui é só o estouro nos VIZINHOS dele, mesma convenção de raio da
explosão de morte do próprio Diabrete (ver
TroopAbilities._resolve_death_blast) — reaproveita _combat_distance
contra a posição do ALVO (não do atirador): a zona nasce onde o rojão
pousou, não onde ele saiu.
```

<a id="resolve-pending-ranged-fires"></a>
## `_resolve_pending_ranged_fires`

```
Disparo com atraso de frame (ver "ranged_fire_at" em _troops_fight,
pedido do usuário 2026-08-25): revalida o alvo do ZERO por
_attack_target_index — o mesmo que o ciclo normal de ataque usa (respeita
a mira "mais vida" da arma do Orc, não só "mais perto") — porque quem
estava mirado no início do gesto pode ter morrido ou saído do alcance até
o rojão sair de verdade. É o MESMO corpo de disparo do "else" imediato
naquele laço, só adiado.
```

<a id="scene-override"></a>
## `scene_override`

```
Cena diferente pra este disparo (hoje só o ataque voador do
Diabrete nível 3, ver "ranged_projectile_override" em
_resolve_pending_imp_flights) — lida e limpa AQUI, senão o
próximo tiro normal desta mesma tropa herdaria a cena errada.
```

<a id="resolve-pending-imp-flights"></a>
## `_resolve_pending_imp_flights`

```
Estado voador do Diabrete nível 3 (ver "imp_flying"/"imp_flying_started"
em _troops_fight). Quando o ciclo de "voando" termina, vira o ataque
NORMAL de sempre — mesmo corpo de disparo (_fire_ranged_shot_now) e mesmo
atraso de frame (_troop_attack_impact_delay/"imp" em
TROOP_ATTACK_IMPACT_FRAMES) do nível 1/2. "imp_landed_at" é só um carimbo
de tempo pro visual (ts._update_troop_visual_node/_imp_flight_offset em
troop_visuals.gd segurar a altura durante o golpe e só então descer) —
não afeta lógica nenhuma daqui pra baixo.
```

<a id="bloco-8"></a>
## `bloco-8`

```
Guardado no Dictionary, não passado direto: quem de fato dispara é
_resolve_pending_ranged_fires, mais tarde (ver
"ranged_projectile_override" lá) — pedido do usuário 2026-08-25
pra usar Projectile_Infernal_alcance_lvl3.tscn em vez do rojão comum
neste ataque (só ele "pousa" antes de atirar).
```

<a id="fire-ranged-shot-now"></a>
## `_fire_ranged_shot_now`

```
Corpo de verdade de um disparo à distância genérico — reaproveitado
pelos dois atrasos acima (rojão do nível 1/2 no frame 4, ataque voador do
nível 3 no início do 2º ciclo). Índice, não Dictionary: revalida tudo do
zero (o atacante pode ter morrido nesse meio-tempo também).
```

<a id="bloco-10"></a>
## `bloco-10`

```
Cena por NÍVEL do Slime à Distância/Chefe (2026-08-30) — os sprites de
cada nível são elementos diferentes de verdade (gelo/elétrico/sangue no
Alcance, simples/terra/ar no Chefe), então o projétil muda junto. Só
entra quando ninguém acima já escolheu uma cena (scene_override nulo) —
o ataque voador do Diabrete continua tendo prioridade sobre isto se um
dia os dois se cruzarem. A MECÂNICA (Cusparada/goo, absorção do Chefe)
não muda em nenhum nível — só o visual do tiro.
```

<a id="bloco-11"></a>
## `bloco-11`

```
Todo o pacote de IMPACTO (dano, suga-vida, poça de gosma, zona de
explosão do Diabrete nível 3) viaja com o projétil e entra na chegada —
ver _resolve_ranged_impact e `on_hit` em ts._fire_beholder_projectiles
(2026-08-26). O que fica AQUI é só o que é do atirador: o coice do
disparo e a boca do Chefe Slime.
```

<a id="bloco-12"></a>
## `bloco-12`

```
NINHADA do Slime Chefe (2026-09-05, ver slime_boss_spit.gd): o tiro acima
já é UM filhote arremessado; do nível 2 pra cima saem outros atrás,
cada um atrás de um alvo próprio e com uma fatia do golpe. Não faz nada
pra nenhuma outra tropa.
```

<a id="slime-ranged-projectile-override"></a>
## `_slime_ranged_projectile_override`

```
Cena do tiro por NÍVEL do Slime à Distância (gelo/elétrico/sangue) e do
Chefe (simples/terra/ar) — 2026-08-30, ver comentário em
_fire_ranged_shot_now. Nível 1 devolve null nos dois (cai no campo
normal de TroopProjectiles, sem override nenhum — é o padrão de sempre);
só 2 e 3 têm cena própria.
```

<a id="bloco-14"></a>
## `bloco-14`

```
"sangue": não é mais uma cusparada, é uma MORDIDA que
viaja — pedido do usuário 2026-08-30 ("continua ranged,
vamos fazer uma mordida saindo de projétil"). A
Cusparada (goo/slow) continua idêntica nos 3 níveis; só
a forma do tiro lê como presas em vez de gosma.
```

<a id="bloco-15"></a>
## `bloco-15`

```
NÍVEL NENHUM cai fora daqui desde 2026-09-05: o Chefe cospe
FILHOTE (a mesma cena nos três, com a skin escolhida pelo nível
lá dentro — ver slime_boss_spit.projectile_scene_for e
Projectile_Slime_Filhote.tscn). As bolotas por nível
(ChefeTerra/ChefeAr) saíram do tiro normal; a "ChefeAr" ainda é o
corpo cuspido pela SUCÇÃO é a cena da própria tropa engolida
(ver slime_boss_suction.gd), não uma bolota.
```

<a id="resolve-ranged-impact"></a>
## `_resolve_ranged_impact`

```
Chegada de um disparo à distância: o golpe cheio no alvo mirado + os
efeitos que nascem ONDE ele caiu. Roda como `on_hit` do primeiro projétil
da cascata (ver ts._fire_beholder_projectiles) — até 2026-08-26 tudo isto
saía no instante do arremesso, com o projétil ainda no ar.
```

<a id="bloco-17"></a>
## `bloco-17`

```
QUIQUE do Slime à Distância (ver slime_ricochet.gd): o alvo mirado acabou
de levar o golpe cheio; daqui a bola SALTA pro vizinho mais próximo dele,
perdendo força a cada salto, tantas vezes quanto o nível permitir. Passa a
cena do tiro que chegou pra o salto continuar com o mesmo corpo na tela.
```

<a id="bloco-18"></a>
## `bloco-18`

```
Golpe cheio de sempre já saiu acima — daqui pra baixo é só o EXTRA do
Diabrete nível 3: estoura numa zona ao redor do alvo (ver
IMP_IMPACT_ZONE_RADIUS). Revê o alvo por ÍNDICE (não pela Dictionary
`enemy` acima, que pode ter acabado de morrer do golpe cheio) só pra
saber ONDE ficou a explosão — não depende do alvo principal continuar
vivo. Nível 1/2 (rojão) não tem mais nenhum EXTRA aqui — pedido do
usuário 2026-08-25: tirou o "perfurar e acertar mais um inimigo" de
vez (três tentativas no mesmo dia, nenhuma convenceu na prática — ver
histórico no git). O rojão nível 1/2 já estoura sozinho no alvo ao
chegar (ImpPierceBurst + ImpDeathBlast, ver projectile_imp_rojao.gd
_land()), isso continua intacto.
```

<a id="resolve-beholder-infernal-fireball"></a>
## `_resolve_beholder_vampire_fireball`

```
Bola de fogo do Beholder Infernal (ver "fireball_*" em troop_registry.gd,
2026-08-27) — roda na COLISÃO do tiro dele, mesmo contrato de
_resolve_imp_impact_zone acima: acende o alvo mirado E todo inimigo em
"fireball_radius" grid de onde o tiro caiu, sem dano extra (o dano cheio
já saiu em _resolve_ranged_impact) — só a chama, que o Diabrete depois
executa dobrado.
```

<a id="bloco-20"></a>
## `bloco-20`

```
Estoura visualmente onde o tiro caiu mesmo se o alvo mirado morreu no
golpe cheio (mesma posição, `x`/`lane` continuam no dict) — a área
ainda acende quem sobrou ao redor, então o estouro precisa aparecer
de qualquer jeito.
```

<a id="cover-shield-target"></a>
## `cover-shield-target`

```
COBERTURA (variante da torre DISTANCIA, 2026-09-18): quem ela blinda.

O aliado vivo mais PROXIMO a frente dela (ts._allies_ahead ja devolve
em ordem de distancia) que esteja na MESMA faixa — no campo largo o
escudo nao atravessa o grid, porque quem esta na outra metade nao e a
linha de frente dela. {} quando nao ha ninguem: ai a vez do aliado
nem e gasta e o tiro segue no inimigo.

O escudo e o buff "shield" de sempre (o do Escudo de Pedra do Gnoll):
engole um golpe INTEIRO em _apply_armor_defense, tem aura propria
(SHIELD_AURA_SCENE) e barra no render, e derrete no acido da elite do
Slime. Teto de 2 cargas: a variante RENOVA protecao, nao empilha
vidas.

O disparo em si e o projetil normal da tropa, so mirado no aliado —
sem dano, sem suga-vida, sem fogo. Visualmente e o mesmo tiro, que e
o ponto: o jogador ve a tropa atirando no proprio time e entende a
troca.
```

<a id="resolve-variant-ricochet"></a>
## `_resolve_variant_ricochet`

```
RICOCHETE mantém o disparo inicial no alvo que a tropa já escolheu na sua
faixa. No campo largo, o impacto busca o inimigo vivo mais próximo no
sub-trilho oposto da mesma lane; nos mapas normais, busca outra lane. Sem
alvo válido na faixa oposta, o projétil termina no alvo inicial.

O callback aplica dano reduzido quando o mesmo projétil chega ao segundo
alvo. Mesmo se o primeiro alvo morrer no impacto, o salto ainda parte da
posição dele. Vampire conserva a cura de retorno do bumerangue e não soma
suga-vida direta do golpe ricocheteado.
```
