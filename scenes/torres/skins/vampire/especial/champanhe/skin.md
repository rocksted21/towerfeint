# Vampire / Especial / CHAMPANHE (2026-09-22)

Skin da Banheira de Sangue: jacuzzi de mármore branco com espuma DOURADA de
champanhe no lugar do sangue, balde de gelo com a garrafa ao lado. Registrada
no catálogo como `champanhe` (700 cristais, cor f2d16b).

## ids do PixelLab
- N1 = `99bf8fb6-40b3-466b-8036-7ca4cd5935bb` ("Banheira SKIN Champanhe B", tela 56)
  - idle `champanhe_n1_idle` (5q), transborda `champanhe_n1_transborda` (9q)
- N2/N3: NÃO EXISTEM ainda — `TowerLevelArt.ensure_skin_level` cai no N1 da
  skin quando a cena do nível não existe. Gerar e rodar o montador com 2/3.

## Montagem
`python3 tools/monta_torre_vamp_banheira.py <idle> <attack> 1 champanhe`
— escreve `Nivel1.tscn` (root = nó de nível, Medidor/Sangue/Tiro1 filhos
diretos) e `arte/Nivel1/v3_*.png`. A BACIA é medida pelos pixels DOURADOS
(`SKINS["champanhe"]["liquido"]`) e o Medidor recebe `blood_color`/`crest_color`
em ouro.

## O que difere da padrão
Só a arte e as cores do Medidor. Pendente: os FIOS que voam da tropa pra
banheira continuam vermelhos (são sangue da tropa — pode ficar assim mesmo).

## Vitrine
`TowerSkinArenaRig` ganhou o kind "tub": enche o Medidor em 1,6s, toca o
"attack" (ela se joga) e a tropa apanha no quadro de contato do
`vampire_blood_tub_swing_tuning.tres`.
