# Notas de `scripts/troops/troop_support_skills.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
troop_support_skills.gd — as habilidades de APOIO da tropa (quebra de
troop_abilities.gd, 2026-09-09). O bumerangue que vai e volta curando, a
cobra de cura que procura o aliado mais ferido, a cura do pelotão e o
respingo de gosma no alvo.
```

<a id="fire-boomerang-attack"></a>
## `_fire_boomerang_attack`

```
Cobra do Vampiro (alcance) — "boomerang" (ver troop_registry.gd, "range"
3.0 = sniper, 1 grid a mais que os outros ranged), pedido do usuário
2026-08-22: a IDA acerta só o alvo mirado, igual um tiro comum, e suga
vida. A VOLTA (2026-08-30) não causa mais dano em ninguém — a cobra vira
VERDE e viaja do alvo até o aliado que recebeu a cura, pra deixar visível
pro jogador quem foi curado.

nível 3 (pedido do usuário 2026-08-30): a volta vira TRÊS cobras verdes,
cada uma cura um aliado DIFERENTE à frente na lane com o valor CHEIO da
suga-vida (3x cura total). Com menos de 3 aliados à frente, as cobras que
sobram vão pro aliado mais ferido (única situação em que repete alvo).
Sem nenhum aliado à frente, cura o próprio Vampiro.
```

<a id="resolve-return"></a>
## `resolve_return`

```
A cura (suga-vida) NÃO entra junto com o dano da ida — ela espera a
cobra verde chegar no aliado (pedido do usuário 2026-08-30: "cura só
quando realmente bater no aliado"; a barra de vida em cima de toda tropa
deixava esquisito o aliado curar antes de a cobra tocar nele). Este
resolver roda no instante da virada: aplica a cura e devolve a posição
de cada aliado curado, uma por cobra verde.
```

<a id="begin-boomerang-return"></a>
## `_begin_boomerang_return`

```
Perna de VOLTA da Cobra do Vampiro: aplica a cura (via resolve_return) e
manda uma cobra VERDE pra cima de cada aliado curado. nível 1/2 = uma
cobra (reaproveita o projétil da ida); nível 3 = três, as extras nascem
no ponto da virada. Puramente visual — o dano já saiu na ida.
```

<a id="splash-goo-at-target"></a>
## `_splash_goo_at_target`

```
Poça de gosma em volta de onde o tiro caiu: gruda TODO inimigo no raio. O
alvo mirado já levou o dano cheio antes disto (ver
TroopRangedFire._resolve_ranged_impact) — aqui não sai dano nenhum, só
lentidão. Mede a distância a partir do ALVO, não do atirador: a poça é onde
a gosma pousou.

O SLIME À DISTÂNCIA NÃO USA MAIS ISTO (2026-09-05): a Cusparada dele virou o
Quique (ver slime_ricochet.gd), porque grudar já era o trabalho de três
torres do próprio herói e o campo virava um borrão verde só. Quem chega aqui
era a variante ATOLEIRO da torre de DISTÂNCIA (2026-09-02 a 2026-09-18,
quando ela saiu do catálogo), que punha "goo_duration" na
INSTÂNCIA da tropa sem ela ser Slime — daí o fallback em troop.get() abaixo,
que continua sendo o único caminho vivo desta função.
```

<a id="bloco-6"></a>
## `bloco-6`

```
A BOCA ANTIGA DO CHEFE saiu em 2026-09-05, inteira: engolir filhote ferido
pra se curar (_slime_devour_ally) e engolir inimigo pra cuspir o corpo
(_slime_devour_enemy/_slime_spit_body). O usuário: "vamos simplificar isso,
tira isso de bebe dano dos vizinhos, engole e arremessa".

Nada disso se perdeu — virou skill de verdade, com gesto próprio, em
slime_boss_suction.gd: o Chefe abre a boca, PUXA os corpos em volta (aliados
e inimigos) e cospe todos de volta em arco, e a slime aliada cuspida volta
viva pro campo. O que era um efeito colateral invisível de cada tiro virou o
momento que se vê acontecer.

O Chefe hoje tem DUAS skills e nada mais: a Ninhada (slime_boss_spit.gd, o
tiro dele é uma slime arremessada) e a Sucção.
```

<a id="heal-group"></a>
## `_heal_group`

```
Cura simples de um grupo, do membro mais ferido pro menos — mesma regra
de repartição do suga-vida do Vampiro (ver TroopCombat._apply_lifesteal),
sem passar do HP máximo de ninguém. Separada porque a boca do Chefe cura
por um valor fixo, não por uma fração do dano causado.
```

<a id="boomerang-ricochet"></a>
## Bumerangue com RICOCHETE

```
Quando a Cobra do Vampiro tem a variante RICOCHETE, a ida acerta o alvo
normal da própria faixa e o mesmo projétil segue para um inimigo da faixa
oposta. Depois do segundo impacto, ela faz a volta verde de cura de sempre.
O host registra os trechos de ricochete e de cura para o replay visual do
cliente.
```
