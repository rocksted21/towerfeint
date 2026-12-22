# Notas de `scripts/troops/penance_cross.gd`

<a id="cabecalho"></a>
## `cabecalho`

2026-09-30. Ele tirou o contador "1/3..3/3" da cabeça do Monge/Padre e pediu um visual SÓ quando
o soco da Penitência sai; escolheu a CRUZ DE LUZ entre 3 ideias. Cobrança dele: "tem que aparecer
bem no hit impact do golpe!!! pra sentir o golpe doido".

- Monge (corpo a corpo): nasce em `TroopCombat` no MESMO quadro do `_damage_group` do soco
  grande. Trocou o X de corte do combo, que era a marca antiga (não se distinguia do combo).
- Padre (distância): o disparo sai com a carga, mas a cruz só nasce quando o tiro CHEGA
  (`TroopRangedFire._resolve_penance_impact` embrulha o impacto normal).
- Consagrado pelo Líder: continua com a marca própria (`religious_leader.empowered_*`), sem cruz.
- Desenho: clarão branco (`light_01`) nos primeiros 30%, cruz dourada (cor = `tint_color`)
  entrando `cross_punch` vezes maior e assentando em 8% da vida, raios curtos, some até alpha 0.
  Números no grupo "Cruz de luz" do `monk_penance_tuning.tres`.
- Online: `record_penance_cross` -> "pcross" -> `show_at` no cliente. Não testado em 2 máquinas.

### 2026-10-01 — menor e com partículas
Ele achou a cruz "muito grande e sem efeito" e pediu um aparecer legal EM CIMA da tropa, com
partículas como os hits. Virou cena: `scenes/effects/PenanceCrossFX.tscn` (script = este).
- No ponto do golpe: "Estrelas" (star_06, 9, explode e freia) + anel de onda deitado (0,3 s).
- Cruz pixel (contorno 1px) nasce `cross_lift_cells` acima (em cima da cabeça), salta
  0 -> `cross_punch` -> 1 em `POP_SECONDS`, sobe 1/3 de célula e some até alpha 0. Raios saíram.
- "Brilho" (circle_05, 7) sobe de onde a cruz está.
- Números antigos: cross_seconds 0.5, cross_cells 1.3, cross_punch 1.7, cross_lift_cells 0.45.
  Novos: 0.65 / 0.55 / 1.5 / 0.8. Partícula se ajusta no Inspector da cena.
- Cena via `load` (não preload): ela aponta pro script, preload dos dois lados vira ciclo.
