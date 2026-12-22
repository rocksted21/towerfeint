# Notas de `scripts/troops/slime_boss_spit_tuning.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
slime_boss_spit_tuning.gd — números da Ninhada do Slime Chefe (ver
slime_boss_spit.gd), num Resource editável pelo Inspector em vez de const
no script (regra do projeto: valor de tuning vira .tres — mesmo padrão de
SkeletonReanimateTuning / SlimeRicochetTuning).
Instância padrão em res://tuning/slime_boss_spit_tuning.tres.

PEDIDO DO USUÁRIO (2026-09-05): "fazer ele disparar projeteis de slimes...
sim, projeteis mesmo e nao tropa... ele atirando uma slimezinha como
projetil... ai qnt mais nivel ele subir ele dispara mais ou muda a skin do
projetil pra uma slime mais evoluida". Os dois: a QUANTIDADE vem de
`extra_spawnlings_by_level` aqui, e a SKIN vem do próprio nível lido pela
cena do projétil (ver Projectile_Slime_Filhote.tscn — Slime1/2/3 do mesmo
sheet da tropa).

"Projétil e não tropa" é a parte que importa pro balanço: o que sai da boca
dele bate e some. Quem enche o campo de corpos de verdade continua sendo a
torre Núcleo Gelatinoso (ver SLIME_CORE_TROOP_TYPE em tower_stats.gd) — se
o Chefe também parisse tropa, as duas coisas virariam a mesma.
```

<a id="bloco-2"></a>
## `bloco-2`

```
Segundos entre um arremesso e o próximo dentro da MESMA rajada. Sem isso os
três saem no mesmo frame e leem como um projétil gordo em vez de três
filhotes — mesmo motivo do RANGED_GROUP_PROJECTILE_STAGGER da cascata de
pelotão (ver arcane_feint_match.gd).
```

<a id="bloco-3"></a>
## `bloco-3`

```
Até onde os extras procuram um alvo PRÓPRIO, em grids ALÉM do alcance de
ataque do Chefe. Eles preferem espalhar a rajada por inimigos diferentes (é
o que faz a ninhada parecer uma ninhada); só quando não sobra mais ninguém é
que dobram no mesmo alvo do tiro principal.
```
