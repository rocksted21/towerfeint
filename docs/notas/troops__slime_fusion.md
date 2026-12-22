# slime_fusion.gd

<a id="cabecalho"></a>
## Cabeçalho

```
FUSÃO do Slime (Lumali), 2026-09-25 — substituiu a DIVISÃO.

Por quê: a Divisão só valia pro Slime base (e a Cria), injusto com as outras
três; e dava corpo NOVO ao morrer — num 1x1 de slime, perder a briga soltava
duas crias que pontuavam 2 no núcleo. Perder valia mais que ganhar.

Regra: toda tropa com "slime_fusion" (as 4 do exército + a Cria da Rainha),
ao zerar a vida no funil de dano (_damage_group), procura a slime aliada VIVA
mais próxima na MESMA lane, até `radius_cells`. Achou:
- ela ganha `hp_ratio` da vida MÁXIMA da morta, como vida E vida máxima
  (variant_hp_scale), com teto de `max_hp_growth` × a vida original dela
  (guardada em fusion_base_max_hp na 1ª fusão);
- a vida entra NA HORA (funil de dano, determinístico); o resto é visual
  e vem com a gosma (ver #visual).
Não achou: só morre. Nunca nasce corpo novo, então não existe ponto extra.

A Divisão por instância (variante CISÃO da torre especial, tower_variants.gd)
continua existindo — é da torre, não do herói.
```

<a id="tuning"></a>
## Tuning

```
res://tuning/slime_fusion_tuning.tres — enabled, radius_cells (3), hp_ratio
(0.25), max_hp_growth (1.5x), scale_per_fusion (0.12), max_scale (1.4),
gulp_seconds (0.3).
```

Nerf inicial (2026-10-01): reduziu pela metade a vida transferida e baixou o
teto de vida máxima de 2x para 1.5x. O crescimento, a gosma e o alcance visual
continuam iguais. Slime comum (13 HP) agora transfere 3 HP; uma aliada comum
pode chegar a 20 HP máximos em vez de 26.

<a id="visual"></a>
## Visual (scenes/effects/SlimeFusionBlob.tscn + slime_fusion_blob.gd)

```
Pedido do usuário 2026-09-25: "efeito visual da slime morrendo e indo pra
próxima aliada". Uma bolota de gosma (mesma folha verde do tiro do Slime de
alcance) brota do corpo morto, voa em arco (`blob_arc_height`, `blob_seconds`)
PERSEGUINDO a aliada, pingando no caminho (Rastro + Pingos, gradiente até
alpha 0). Na chegada: a aliada cresce `scale_per_fusion` (fusion_scale em
troop_visuals.gd, teto `max_scale`), incha `gulp_seconds` (devour_bulge_until),
número de cura + pulso de cura. Se a aliada morrer no voo, a gosma cai no
último ponto e some.
```

<a id="online"></a>
## Online

```
Host simula; cliente recebe vida/fúria/tamanho (fusion_scale,
devour_bulge_until) no retrato da tropa. A gosma vai como
record_ultimate_travel ("utrv"): no cliente voa em linha reta pelo tween do
replay, sem arco e sem perseguir; o script sai cedo sem launch().
```
