# Notas de `scripts/heroes/hero_skill_frames.gd`

<a id="cabecalho"></a>
## `cabecalho`

2026-09-28, pedido dele depois das poses de OBRA (martelo): "faltou fazer as
animações das skills". Planejado junto, uma por herói, SÓ DE LADO (west):

| herói | skill | gerações | como |
| --- | --- | --- | --- |
| Gorlas | TAMBOR | 2 | `skill_drum_in_v2` (puxa o tambor, 4q + ref) + `skill_drum_walk` (marcha tocando, 8q, start=end = último quadro da 1ª → laço) |
| Velara | ENCANTO | 1 (+1 refeita) | `skill_charm_v2`: braços pra cima, explosão rosa, volta à pose (end = rotação) |
| Zarak | CHAMADO | 1 | `skill_call`: ergue o cajado e crava no chão, 12q, volta à pose |
| Lumali | FUSÃO | 1 | `skill_fuse`: incha e cospe gosma, 12q, volta à pose (o inchaço saiu fraco) |

O 1º tambor começava num quadro do ANDAR e não criou o tambor; refeito da pose
parada, como o martelo. A 1ª Velara saiu sutil ("calmo" de novo) e foi refeita.

Como entra no jogo: o herói em campo é o CORPO-CENA (`hero_lane_body.gd`, o
AnimatedSprite2D com o `<herói>_frames.tres`). No nascimento, `install` põe
`skill_in_side` (entrada 1x, só o tambor) e `skill_side` (laço depois da
entrada; sem entrada, toca 1x e para no último quadro, que é a pose parada) no
SpriteFrames. `hero_lane_unit._drive_pose` pede o modo "skill" quando
`HeroSkills.casting` (encanto/chamado/fusão) e a skill inteira do TAMBOR;
sem a folha, volta pro "attack" de antes. Pose de skill força o LADO.

Folhas: `<herói>_skill.png` (1 linha), montadas casando o pé do 1º quadro com o
quadro 0 do attack lateral; a célula alarga POR IGUAL se o desenho vazar (o
AnimatedSprite centraliza). Números (célula, quadros, entrada) na const `ART`.
A folha carrega no nascimento do corpo em campo (pequena; regra 8 do CLAUDE.md —
se der engasgo no LG, pré-carregar na tela de load).
