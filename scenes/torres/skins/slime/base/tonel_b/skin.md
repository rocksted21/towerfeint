# Tonel B — slime em cima do barril, arremessa a cabeça (igual ao Pote C)

PixelLab v3 (2026-09-16): N1 afb81784-c71c-4d6b-bb46-7aebcb336123 (tela 36),
N2 c6bc88a9-bde0-4971-9cab-b3ddea8b49d0 (44), N3 331af2bf-6b50-4418-8b4c-1b2f00d40310 (52).

Ataque `attack_head_throw`: ergue, agarra a cabeça, arremessa; barril sem
cabeça do quadro 6. Contato sul **6/6/6**. No N3 o v3 desenhou a cabeça caindo
na frente do barril (quadros 6 e 7) — removidos em `DROP_ATK`.

## Sentido (§9, 2026-09-17) — tuning: `tuning/skins/slime_base_tonel_b_throw_tuning.tres`

| nível | up | left | right |
|---|---|---|---|
| 1 | north q5 | west q5 | south-west espelhado q6 |
| 2 | north q5 | west q6 | south-west espelhado q6 |
| 3 | north q6 | west q6 | south-west espelhado q6 |

- O north de costas (prompt "back view throw… away from the viewer") funciona
  nos 3 níveis, mas sempre DESENHA a cabeça caindo na frente do barril no
  quadro 6 — `DROP_DIR` tira esse quadro.
- left = west (vira pra esquerda, cabeça sai pela esquerda), como no Pote C.
