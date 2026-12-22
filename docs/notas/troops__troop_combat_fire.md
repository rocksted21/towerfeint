# Notas de `scripts/troops/troop_combat_fire.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
troop_combat_fire.gd — FOGO E DOT tirado de troop_combat.gd no split de
2026-08-31. Aqui mora o status "queimando" (DOT do Demônio/Lich/Forja):
acender/empilhar (_apply_burn), o estouro do 4º stack infernal
(_explode_burn_stack), o pulo pro vizinho (_spread_burn_stack), a sobrevida
do Diabrete (_extend_burn), o fogo-no-golpe (_apply_attack_burn) e o passo
por frame do fogo E da poça de gosma (_tick_burning_troops / _tick_goo_troops).

`combat` é a referência de volta pro TroopCombat — helpers que ficaram lá:
_troop_stats, _troop_buff_entry, _find_status_entry, _group_count,
_has_status, _shares_combat_band, _combat_distance, _prune_expired_status,
_damage_group, _spawn_burn_explosion_vfx, e as consts GOO_* (a poça é
compartilhada com _troop_attack_cycle/_apply_goo, então não migrou). `game`/
`ts` iguais aos outros módulos; tudo `var` sem tipo (TroopCombat referencia
as consts daqui por apelido, anotar o tipo fecharia ciclo de parse).
```

<a id="burn-status"></a>
## `BURN_STATUS`

```
--- Fogo (dano ao longo do tempo) ---------------------------------------
Primeiro DOT do jogo (2026-08-24, pedido do usuário junto com a tropa
Infernal): quem é atingido pelo tridente do Demônio continua perdendo
vida sozinho por alguns segundos, com o corpo em chamas na tela (ver
BURNING_EFFECT_SCENE/_sync_burning_effect em troop_visuals.gd).

Mora aqui, e não numa habilidade em troop_abilities.gd, de propósito: é
um STATUS genérico como "medo"/"preso"/"amaldicoado" — qualquer torre ou
tropa futura acende fogo chamando _apply_burn, sem saber nada do
Demônio. O dano passa por _damage_group igual a qualquer outro, então
armadura e maldição do Infernal continuam valendo em cima da queimadura.
```

<a id="burn-max-stacks"></a>
## `BURN_MAX_STACKS`

```
STACKS de fogo (2026-08-27, pedido do usuário: "3 stacks de fogo pra
cada inimigo, dá aquela vibe que tá tudo pegando fogo"). Cada nova
aplicação de queimadura em cima de quem JÁ está queimando soma 1 stack
(até o teto abaixo) em vez de só estender o prazo — o dano do tique
agora escala com o stack (ver _tick_burning_troops) e o visual muda por
stack também (ver BurningEffect.tscn/burning_effect.gd, 3 grupos de
partícula — Stack1/Stack2/Stack3 —, escolhidos por set_stack()).
```

<a id="burn-spread-radius"></a>
## `BURN_SPREAD_RADIUS`

```
Ao empilhar pra 2 ou 3 (não no 1, senão TODO golpe que acende fogo pela
primeira vez já espalharia), a queimadura PULA pra um vizinho aliado de
quem está pegando fogo — 1 salto por degrau de stack, então até 2
vizinhos diferentes pegam fogo no caminho de alguém chegar a 3 stacks.
Raio pequeno de propósito: é "o cara do lado pegou fogo também", não uma
explosão em área.
```

<a id="burn-explosion-radius"></a>
## `BURN_EXPLOSION_RADIUS`

```
Estouro do 4º stack (2026-08-27, pedido do usuário: "3 stacks de fogo já
empilha o máximo, e no 4º estoura"). Só queimadura de origem INFERNAL
estoura (ver `is_infernal`/entry["infernal"] abaixo) — o mesmo status
"queimando" é usado pelo Lich do Vampiro (míssil/pilar de fogo em
troop_abilities.gd) e esse nunca deve estourar, é fogo de outro exército
emprestando o sistema. 1 grid de raio: pega quem está bem colado, não o
pelotão inteiro.
```

<a id="apply-burn"></a>
## `_apply_burn`

> **REGRA ÚNICA DO ZARAK (2026-09-25, pedidos do usuário "uma coisa só, sem
> distinção, por golpe" e "tira a explosão!!!").** Todo golpe de fogo das 4
> tropas (Ossos, Demônio, Diabrete, Lich — míssil, pilar e pira) = +1 brasa
> (até 3) e renova o fogo; o fogo tira vida a cada 0.5s (dano × brasas).
> Duração e dano ÚNICOS: 3s no nível 1, +1s por nível, 1 de vida por tique
> por brasa (tuning/burn_tuning.tres, TroopCombatFire.zarak_burn_duration /
> zarak_burn_damage; o pilar do Lich deixou de ser 2) — vale também pro fogo da explosão de
> morte do Diabrete. SEM estouro: saíram _explode_burn_stack,
> BURN_EXPLOSION_RADIUS, _spawn_burn_explosion_vfx e a entrada
> BURN_EXPLOSION_SCENE (a CENA BurnExplosion.tscn ficou no disco, o usuário
> quer usar em outra coisa). Saíram também o pulo pro vizinho, o "só acende"
> do Ossos, a Aura de Brasa do Lich, a sobrevida do Diabrete (burn_refresh /
> _extend_burn) e os "burn_duration" por tropa. O parâmetro allow_explosion
> ficou na assinatura de _apply_burn, sem efeito.
> O texto abaixo é histórico.


```
Acende (ou empilha) o fogo num grupo. Primeira aplicação: acende normal,
1 stack. Reaplicar em cima de quem JÁ está queimando ESTENDE o prazo,
mantém o tique mais forte dos dois (mesma regra de sempre) E soma 1
stack até BURN_MAX_STACKS — a partir do 2º stack, espalha pra um vizinho
(ver _spread_burn_stack abaixo). `is_infernal` marca a origem como
Infernal (ver BURN_EXPLOSION_RADIUS acima) — quem já está em 3 stacks e
leva uma aplicação infernal estoura em vez de só renovar o prazo (ver
_explode_burn_stack). `allow_explosion` (2026-08-27, bugfix): só quem
chama de FORA de uma explosão pode causar outra. O próprio estouro acende
os vizinhos chamando esta função de novo com allow_explosion=false — sem
isto, um vizinho que já estivesse em 3 stacks explodia NA HORA dentro do
estouro que acabou de acendê-lo, que podia acender outro vizinho que
também explodia, e por aí vai: cascata síncrona de explosões (reportado
pelo usuário como "várias explosões, uma na posição 0,0" — a reentrância
mexia no MESMO alvo duas vezes ao mesmo tempo e corrompia o estado no
meio do caminho). Agora um vizinho aceso por um estouro só pode estourar
no PRÓXIMO golpe que levar, nunca na mesma cascata.
```

<a id="bloco-7"></a>
## `bloco-7`

```
"ignite_only" (ver "burn_ignite_only" em troop_registry.gd, Ossos
Amaldiçoados): só acende quem está APAGADO. Golpe em quem já está
queimando (stacks > 0) não faz NADA — nem soma stack, nem renova
prazo. Impede que tropa numerosa/barata empilhe ou detone fogo sozinha
só no volume de golpes.
```

<a id="explode-burn-stack"></a>
## `_explode_burn_stack`

```
O estouro em si (2026-08-27): quem já tinha 3 stacks de fogo infernal e
tomou o 4º explode. O dano do estouro é TODO o dano que a queimadura
ainda ia causar até expirar — os tiques restantes (já escalados pelos 3
stacks) somados de uma vez, não um número novo inventado — e depois os
stacks são ZERADOS (a unidade volta a queimar do zero, não fica com "4
permanente" acumulando pra sempre). O estouro também ACENDE (1 stack novo,
infernal, então pode encadear) todo ALIADO do alvo a até
BURN_EXPLOSION_RADIUS — mesma banda de combate, atravessa lane — com o
MESMO dano do estouro, não fração dele: é uma explosão, não uma divisão de
bolo.
```

<a id="buffs"></a>
## `buffs`

```
Remove o status ANTES de causar dano: se o estouro matar o grupo não
sobra "troop" pra remover status de, e se algo reacender o alvo no
mesmo golpe (ex.: um vizinho também explodindo do lado) ele reacende
do zero, não herda o "infernal"/stacks de antes do estouro.
```

<a id="spread-burn-stack"></a>
## `_spread_burn_stack`

```
O "pulo" da queimadura pro vizinho mais próximo (ver BURN_SPREAD_RADIUS/
BURN_MAX_STACKS acima) — sempre um ALIADO de quem está pegando fogo
(mesmo time, mesma banda de combate), nunca já pegando fogo (senão dois
stacks empilhando no mesmo alvo "espalhariam" pra ele mesmo). Acende com
1 stack só, mesmos dano/duração da aplicação que causou o pulo — o novo
alvo não herda o stack de quem propagou.
```

<a id="extend-burn"></a>
## `_extend_burn`

```
Sobrevida do fogo de quem JÁ está queimando (ver "burn_refresh" do
Diabrete em troop_registry.gd). Diferente de _apply_burn, isto NÃO acende
fogo nenhum: em quem não está queimando não faz nada — o Diabrete não
carrega chama própria, ele só assopra a dos outros.
```

<a id="apply-attack-burn"></a>
## `_apply_attack_burn`

```
Fogo do golpe de quem tem "burn_damage" (ver troop_registry.gd) — melee
OU à distância, mesma função pros dois desde 2026-08-27 (Ossos
Amaldiçoados e Diabrete passaram a acender fogo neles também, "fogo em
toda unidade" virou o atributo BASE do exército Infernal, não só do
Demônio). Nenhuma tropa sem esses campos entra aqui.
```

<a id="tick-burning-troops"></a>
## `_tick_burning_troops`

```
Um passo do fogo em TODOS os grupos queimando. Roda a cada frame no
começo de _troops_fight (fora do laço principal de briga de propósito:
fogo continua comendo quem está com medo, congelado ou sem inimigo por
perto — não depende de estar lutando).
```

<a id="tick-goo-troops"></a>
## `_tick_goo_troops`

```
Um passo da poça em TODOS os grupos grudados — irmã de _tick_burning_troops,
mesmo esqueleto (loop + while pra não perder tique de frame longo), sem
stack e com dano fixo (GOO_DOT_DAMAGE) em vez de escalar. Fica AQUI
também no início de _troops_fight, pelo mesmo motivo do fogo: a gosma
continua corroendo quem está com medo/congelado/sem inimigo por perto.
As consts GOO_* seguem em troop_combat.gd (compartilhadas com
_troop_attack_cycle/_apply_goo) — lidas por `combat.`.
```
