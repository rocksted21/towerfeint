# Slime — ideias de torre NÍVEL 1 (2026-09-16)

Geradas com `create_character` v3 (2 gerações cada), `selective outline`,
`low detail`, `low top-down`. Cada pasta tem `cru/` (8 direções como vieram do
PixelLab) e `tratado/` (as mesmas depois de `tools/pixelart/despixellab.py`).
`folha_*.png` = south tratado ampliado + a peça em 1:1 dentro da caixa reservada,
ao lado de torre de outro herói que já está no jogo.

O que cada torre faz (código atual, `scripts/towers/slime_tower.gd`):
- **base** GRUDA — gosma em todo inimigo até 2 grids, dano zero, deixa lento.
- **elite** CORRÓI — ácido em até 3 de uma vez até 2 grids, dano + "corroído".
- **alcance** ESMAGA — 2 bolas por ciclo no grupo de mais vida, até 5 grids, estouro em área.
- **especial** PARE — sem tiro; bota uma cria a cada ~3,6s.

Pra evoluir uma: `create_character_state` no id dela (nível 2/3).

| tipo | nº | nome | id PixelLab | tela |
|---|---|---|---|---|
| base | 01 | Bunker de Sacos | 71887dcc-623a-49be-bedb-9b504f33f2fa | 48 |
| alcance | 01 | Morteiro em Pernas de Pau | d33a60f3-a157-4633-a9fc-3351e29218b1 | 64 |
| especial | 01 | Forno Chocadeira | 5c101243-5ed5-43f5-8244-e7f8916171ac | 64 |
| base | 02 | Paliçada Grudenta | 88ddfe6c-7dea-46ba-95ff-64599efeb83c | 32 |
| elite | 01 | Cúpula de Cobre | d9cde127-8590-4a33-8771-d6fdf8533843 | 32 |
| alcance | 02 | Chaminé Gêiser | 7dfa89ee-7484-4d5f-8174-75fd4db2467c | 48 |
| base | 03 | Iglu de Gelatina | b74ab94a-faec-41bc-842b-70536b74b837 | 32 |
| elite | 02 | Colar de Bicos | 5ce785e0-2bd9-45d4-a0c3-9db1cdda5c9e | 32 |
| especial | 02 | Ninho em Tripé | cd13e235-7c8f-492f-a02f-77749997a495 | 64 |
| elite | 03 | Torreão com Mata-cães | 77971958-8797-4c15-9bb9-377d2104a7c9 | 32 |
| alcance | 03 | Torre de Mola | 625f2ac4-00af-4afc-a506-b6c4713acfe5 | 48 |
| especial | 03 | Palafita Berçário | c713e892-c665-4507-9db5-5d11b9b4732f | 64 |

## Tamanho: o v3 IGNORA "ocupa metade da tela"

Lote 1 (base 01, alcance 01, especial 01) pediu por texto "about half the frame
height" e a peça veio enchendo ~90% da tela: a base 01 saiu 42 px de largura
(não cabe na caixa de 32) e a alcance 01 saiu 60 px de altura. A partir do lote 2
a TELA é escolhida pelo tamanho do nível 1 em 1:1 (base/elite 32, alcance 48,
especial 64) e o texto cuida só da proporção (baixa / atarracada / alta / larga).
As três do lote 1 ficaram como ideia de conceito — se alguma for escolhida, dá
pra tentar o nível 1 dela por `create_character_state` com tamanho menor (não testado).

## O que saiu diferente do pedido (olhando as peças tratadas)

- **base 01** Bunker de Sacos 42×38 — lote de teste, passa da caixa de 32.
- **base 02** Paliçada Grudenta 28×20 — em 32 px as estacas somem; lê como montinho.
- **base 03** Iglu de Gelatina 30×25 — saiu como pedido.
- **elite 01** Cúpula de Cobre 26×28 — ganhou pezinhos embaixo.
- **elite 02** Colar de Bicos 29×30 — topo aberto, lembra braseiro.
- **elite 03** Torreão com Mata-cães 26×26 — a aba de madeira quase não aparece em 32 px.
- **alcance 01** Morteiro 39×60 — lote de teste; o cano apontou pra câmera (parece luneta).
- **alcance 02** Chaminé Gêiser 22×46 — as 3 pernas viraram porta em arco, sem vão embaixo.
- **alcance 03** Torre de Mola 28×45 — os pés viraram garrinhas curtas, sem vão embaixo.
- **especial 01** Forno Chocadeira 50×54 — lote de teste; lê como pote em pernas.
- **especial 02** Ninho em Tripé 50×56 — tripé e ovos claros, mas mais alto que largo.
- **especial 03** Palafita Berçário 47×45 — saiu na diagonal; a mais larga das três.

Custo: 12 × 2 = 24 gerações. Todos os 8 quadros de cada uma passaram pelo
despixellab (preto puro na borda 0%, 19-23 cores).
