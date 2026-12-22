# Lanterna — lanterna de ferro com cara de fogo e chicote de corrente

PixelLab v3 (2026-09-16): N1 "Infernal Base C lanterna" aebb5fb7-08c2-4cab-9e55-80fd6f7ca03d (tela 36),
N2 "C N2b" b1444a93-eced-4140-bb9b-39a07aece188 (44, chifres + correntes),
N3 "C N3b" 2a67141d-b7a2-4712-b1e3-718d03ef01ba (52, cabeça de chama).

Ataque: N1 `attack_whip_v2` (o 1º perdia a alça da lanterna), N2/N3 `attack_whip`.
SENTIDO (GAMEDESIGN_torres §9): `attack_up` = north, `attack_left` = west,
`attack_right` = south-west espelhado, nos 3 níveis.

Sem `Projetil_NivelN`: o chicote da base Infernal é desenhado em código
(`scripts/effects/demon_tail_leash.gd`, nó `Tiro1/AtaqueProprio`), que só
toca `attack` e volta pro `idle` — sem quadro de contato. As direções estão
nas cenas mas o `demon_tail_leash` ainda não escolhe lado.

Pé em y = 0, eixo x = 0; `Tiro1` a ~45% da altura (ajustar no Inspector).
Quadros 16 cores em `arte_ideias/infernal_base_bracos/escolhidas/red16/C_N{1,2,3}/`.
Gerador: `tools/monta_torre_infernal_base.py <red16> <nivel> lanterna`.
