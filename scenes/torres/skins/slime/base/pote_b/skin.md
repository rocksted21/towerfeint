# Pote B — slime dentro do pote, a cabeça PULA pro inimigo

PixelLab v3 (2026-09-16): N1 caf1e202-f237-433c-bf46-e00d874e1b24 (tela 36),
N2 5360431c-f462-4ef6-8127-3926a447a02c (44), N3 2b1c030b-d17d-41a5-af15-a1c2c8841bdb (52).

Ataque `attack_head_leap`: a cabeça afunda no pote, os braços empurram o aro e
ela salta pra fora; o pote fica vazio no ÚLTIMO quadro. Contato sul **8/5/7**.

## Sentido (§9, 2026-09-17) — tuning: `tuning/skins/slime_base_pote_b_throw_tuning.tres`

| nível | up | left | right |
|---|---|---|---|
| 1 | north (grupo `attack_north_try2`, prompt "SHOOTS straight UP… over the far rim") q7 | south-west q4 | south-west espelhado q4 |
| 2 | north q6 (a cabeça PAIRA em cima do pote até o fim: `LIMPA_CABECA_DIR` apaga ela nos q6-8) | — | — |
| 3 | north try2 q6 | south-west q6 | south-west espelhado q6 |

- **west nunca serve** nesta skin: a cabeça se inclina pra fora do pote e não
  sai. Sempre south-west.
- **N2 sem left/right**: west e south-west deixam a cabeça pendurada no aro
  até o último quadro, sem como apagar limpo. A cena não tem `attack_left/right`
  e o código cai no `attack` (regra do §9). Se quiser, gerar de novo com o
  prompt do N3 ("flies away out of frame; the last frames show the jar EMPTY").
- O north "normal" (prompt do Pote C) não solta a cabeça no N1 — usar o try2.

Projétil: cabeça recortada do quadro do pulo (N1/N2). O N3 nunca mostra a
cabeça inteira fora do pote — usa a cabeça do Pote C N3 (mesmo slime de coroa).
