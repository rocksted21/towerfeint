# Skins de torre

Uma skin = uma pasta fechada: `skins/<herói>/<tipo>/<skin>/`
(`slime/base/pote_b`). Tudo que a skin precisa mora dentro dela:

| arquivo | o que é |
|---|---|
| `Nivel1.tscn` `Nivel2.tscn` `Nivel3.tscn` | root = nó `NivelN`, filhos diretos — MESMA estrutura das cenas `_NivelN.tscn` de hoje (o que `TowerLevelArt.ensure_level` pendura em `torre1`). O N1 também é assim: sem `tower.gd`, sem `torre1`. |
| `Projetil_NivelN.tscn` | o projétil daquele nível (a torre padrão aponta pros dela em `level_N_projectile_scene`; a skin traz os seus). |
| `arte/NivelN/*.png` | folhas da skin. Não vai pra `tilesets/torres_recorte`. |
| `skin.md` | ids do PixelLab, quadro de contato por nível/animação, o que difere da padrão. |
| `tuning/skins/<heroi>_<tipo>_<skin>_*_tuning.tres` | o tuning DA SKIN (contato por nível e por direção, `attack_anim_*`), mesmo script do padrão — a troca de skin carrega este no lugar do `tuning/<torre>_tuning.tres`. |

A **padrão** normalmente continua sendo a cena principal (`scenes/torres/Torre_<Heroi>_<Tipo>*.tscn`)
e a arte em `tilesets/torres_recorte/`. Uma exceção é a Porrada Orc: o Totem
gratuito fica numa pasta de skin e a Porrada paga reaproveita a cena principal.
Trocar de skin = pendurar o `NivelN` da pasta no lugar do padrão e usar o
`Projetil_NivelN` dela; o **quadro de contato** é por
skin: a troca precisa instanciar `OrcBruteSwing.new(<tuning da skin>)` em vez
do tuning do padrão (ver `slime_tower.gd::head_throw`).

Sentido (GAMEDESIGN_torres.md §9): toda skin traz `attack_up/left/right` quando
a arte permitiu; nível sem a direção cai no `attack` sozinho.

Gerador (Slime base): `tools/monta_torre_slime_base.py <red16> <cabeca> <nivel> <skin>`.
Gerador (Infernal base): `tools/monta_torre_infernal_base.py <red16> <nivel> <skin>` — sem projétil (chicote em código).
