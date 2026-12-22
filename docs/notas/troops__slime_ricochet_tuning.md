# Notas de `scripts/troops/slime_ricochet_tuning.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
slime_ricochet_tuning.gd — números do Quique do Slime à Distância (ver
slime_ricochet.gd), num Resource editável pelo Inspector em vez de const
espalhada pelo script (regra do projeto: valor de tuning vira .tres — mesmo
padrão de SkeletonReanimateTuning / TroopVisualTuning).
Instância padrão em res://tuning/slime_ricochet_tuning.tres.

POR QUE ESTA SKILL EXISTE (2026-09-05): o slot de ALCANCE do Slime cuspia
uma poça de gosma em área — exatamente o que a Poça Pegajosa, a Catapulta e
o Núcleo já faziam, cada um do seu jeito. Eram 7 fontes do mesmo status
`grudado` no mesmo herói, e o usuário não conseguia distinguir nada em
partida ("só vejo um monte de gosma e ácido sendo spammado"). A regra nova
é: GRUDAR é das TORRES, tropa nenhuma do Slime aplica goo. Cada tropa ficou
com um verbo só — dividir (melee_base), corroer (melee_especial), QUICAR
(alcance) e engolir (especial).

O quique é o oposto de área: a Catapulta castiga aglomeração em CÍRCULO, o
Alcance castiga em LINHA, saltando de corpo em corpo. Duas leituras
diferentes pro mesmo problema, em vez de duas cópias do mesmo splat.
```

<a id="bounces-by-level"></a>
## `bounces_by_level`

```
Quantos saltos EXTRAS depois do acerto no alvo mirado, por visual_level
(índice 0 = nível 1). O primeiro acerto nunca conta aqui: nível 1 acerta o
alvo e quica uma vez, nível 3 acerta o alvo e quica três.
É o único ganho de nível da tropa que muda a MECÂNICA — o resto (dano,
vida) continua vindo de TROOP_LEVEL_STATS como em qualquer outra.
```

<a id="bloco-3"></a>
## `bloco-3`

```
Quanto do dano sobra a cada salto (0.6 = o primeiro quique tira 60% do
golpe, o segundo 36%, o terceiro ~22%). Menor que 1 de propósito: sem o
decaimento, um pelotão colado transformaria cada tiro do nível 3 em quatro
golpes cheios e a tropa mais barata do herói viraria a mais forte.
```

<a id="bloco-4"></a>
## `bloco-4`

```
Distância MÁXIMA de um salto, em grids (medida por
TroopCombat._combat_distance, que trabalha em grid, não em pixel). É o que
faz o quique premiar aglomeração: contra inimigos espalhados a cadeia morre
no primeiro salto e o tiro rende igual a qualquer outro.
```

<a id="bloco-5"></a>
## `bloco-5`

```
Tempo de voo de CADA salto, em segundos. Bem mais curto que o
RANGED_PROJECTILE_TRAVEL_TIME do tiro normal (ver arcane_feint_match.gd):
o primeiro tiro é um arremesso, os saltos são um repique — se cada quique
demorasse o tempo de um arremesso, a cadeia do nível 3 levaria quase 2
segundos pra terminar e ninguém ligaria um estouro ao outro.
```
