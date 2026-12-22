# elite_volley.gd

## cabecalho

2026-09-28 — a janela de CONSTRUIR (que dizia "TORRE ATK EM AREA") saiu, então
a elite passou a MOSTRAR que é de área: a salva sai sempre cheia (2/4/6 pelo
nível, `elite_max_targets_*`; teste de balanceamento em 2026-10-01), com ou sem inimigo. Cada inimigo no alcance
leva um tiro certo; o resto cai em ponto aleatório da PRÓPRIA lane
(`_built_tower_range_cells`) e fere quem estiver a `elite_ground_hit_radius`
grids dele. Chave: `elite_full_volley` em tower_baseline_tuning.tres.

Por herói: Orc (cutelo), Slime (cusparada + ácido), Religiosos (vela) usam
`fill` + `ground_hit`; Infernal completa as células da Fornalha com
`random_cell` (a poça faz o dano); a névoa guiada do Vampiro usa `fill` e o
fio acerta a área ao chegar no ponto. Com o tuning de névoa desligado, o
projétil-esqueleto mantém esse mesmo comportamento de salva cheia.
