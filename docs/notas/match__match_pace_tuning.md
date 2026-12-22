# match_pace_tuning

2026-09-16. Partida de 20 viradas ia dar ~10 min; meta é cortar ~30%.
Primeiro passo: tropa 0.68 → 0.9 célula/s (travessia 15s → 11s).

A torre de alcance daria menos tiros por travessia, então a cadência de
todas as torres sobe na mesma proporção (0.9 / 0.68 ≈ 1.32). O divisor é
aplicado no fim de `TowerState._tower_stats`, então pega todo ramo.

Não escalado: tropas com `move_speed` próprio no troop_registry
(vampire_body 0.6; stone_gnoll perdeu o 0.5 e anda no padrão) e relógios de torre que não leem
`_tower_stats` (ex.: puxada da caverna do Orc).
