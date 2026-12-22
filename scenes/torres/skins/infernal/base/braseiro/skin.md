# Braseiro — pilar de basalto com fogo na cabeça e chicote de brasa

PixelLab v3 (2026-09-16): N1 "Infernal Base A braseiro" f8e04abf-14d9-4a16-b926-bc759473ee42 (tela 36),
N2 "A N2a" cc04a67f-c913-40c6-bf0e-481ce97e01ef (44, cintas de ferro + chifrinhos),
N3 "A N3a" be7898be-4918-442c-bada-25903d227384 (52, coroa de chifres).

Ataque `attack_whip`. SENTIDO (GAMEDESIGN_torres §9): `attack_up` = north,
`attack_left` = west, `attack_right` = south-west espelhado.
**Exceção N3: `attack_left` = south-west SEM espelhar** (o west mudava o corpo, reprovado).

Sem `Projetil_NivelN`: o chicote da base Infernal é desenhado em código
(`scripts/effects/demon_tail_leash.gd`, nó `Tiro1/AtaqueProprio`), que só
toca `attack` e volta pro `idle` — sem quadro de contato. As direções estão
nas cenas mas o `demon_tail_leash` ainda não escolhe lado.

Pé em y = 0, eixo x = 0; `Tiro1` a ~45% da altura (ajustar no Inspector).
Quadros 16 cores em `arte_ideias/infernal_base_bracos/escolhidas/red16/A_N{1,2,3}/`.
Gerador: `tools/monta_torre_infernal_base.py <red16> <nivel> braseiro`.
