# Notas de `scripts/towers/tower_action_pair_row.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
tower_action_pair_row.gd — o par AÇÃO REAL + MENTIR pra torre INIMIGA
(Profanar) e NEUTRA / neutra-capturada (Capturar), no mesmo molde de
EVOLUIR + MENTIR do menu de upgrade (ver TowerUpgradeIconRow).

2026-09-08, pedido do usuário: "vamos padronizar os botões — na torre
inimiga tem profanar, faz o mesmo; na neutra igual". Antes eram botões de
TEXTO ("Profanar 40" / "MENTIR: PROFANAR · 40"); agora são dois botões de
dock lado a lado — a ação real com o seu ícone (acao_profanar /
acao_capturar) e o verbo na tarja, a MENTIR com a máscara.

Reaproveita _dock_button de TowerUpgradeIconRow inteiro (medidas, chip de
preço, tarja) — é o mesmo botão, só muda ícone/palavra/preço/id.
```

<a id="build"></a>
## `build`

```
`data` = {
  "kind": "profane" | "capture",   # decide ícone/palavra da ação real
  "real_price": int,
  "feint_price": int,              # só display; o id do botão é "feint"
  "feint_blocked": bool,
}
`on_press` recebe (id, cell): "profane"/"capture" no botão real, "feint" no
outro (o tipo de blefe é resolvido pelo alvo em order_planning._plan_at,
igual o botão de texto fazia). Devolve a altura ocupada.
```
