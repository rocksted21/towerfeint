# Torres do Orc — 12 ideias de nível 1 (2026-09-16)

`create_character` v3, selective outline, low detail, low top-down. 2 gerações
cada = 24. Cada pasta tem `cru/` (as 8 direções como vieram) e `tratado/`
(despixellab). Pasta com `.gdignore`: o Godot não importa nada daqui.

Pra evoluir uma ideia: `create_character_state` com o `character_id` abaixo.

| tipo | ideia | tela | arte (sul) | character_id |
|---|---|---|---|---|
| base | 1 estacas | 64 | 40×57 | f5935f7a-ef83-4d81-af94-d4c661a5a379 |
| base | 2 casco | 64 | 55×48 | 67d2305a-99d0-405e-898c-3f15e320418a |
| base | 3 tenda | 64 | 58×60 | 484a952e-ae0b-46ce-b5c3-703845ea3961 |
| elite | 1 toco coroa | 48 | 38×43 | ecc1ed71-bb92-4e1f-bd3b-852b16d5301f |
| elite | 2 pedra presas | 48 | 44×42 | 7f6456ae-acad-4f5f-b861-41de33535063 |
| elite | **ESCOLHIDA (2026-09-16): Ferreiro C (bigorna + martelo)** | 48 | 42×44 | b3e613f3-d197-405d-8ff1-6e25df038130 — em jogo, ver docs/notas/towers__orc_brute_swing.md. Ferreiros A/B/D/E/F: d6973dac…, 8b2051e5…, cecc1cb7…, b7c72f05…, 599da7ca… |
| elite | 3 poste armas | 48 | 42×40 | a20f91a0-27ff-4585-b725-55dbb99af893 |
| alcance | 1 vigia palafitas | 64 | 43×56 | 9f0e1a66-d4d3-4635-8672-21251793610b |
| alcance | 2 catapulta vertical | 64 | 42×63 | 546103aa-5504-48bf-9692-3e653e030f11 |
| alcance | 3 estilingue | 64 | 42×61 | 2ddf200b-3735-4c54-985c-ad2250c7d7b0 |
| especial | 1 gancho | 64 | 52×52 | 92b98524-61c0-4d12-acee-f8dcdd09d03a |
| especial | 2 jaula | 64 | 53×58 | 9da06f6f-1dfc-47f6-b7ea-867e00c133cb |
| especial | 3 armadilha | 64 | 50×61 | 894408de-7fb3-4f62-b547-e7b8d179ddcf |

## o que se aprendeu gerando

- **O v3 ignora "ocupa X% da tela".** A arte enche 80-95% da tela pedida. O
  tamanho só se controla pelo `size`.
- A base foi em tela 64 e saiu maior que a caixa 32×64. Elite em 48 também
  passa (38-44 de largura). Ideia escolhida da base/elite precisa de tela
  menor ao refazer.
- Viés de criatura, mesmo com "NO face/arms/legs": a elite 2 virou golem de
  pedra, o poste da elite 3 ganhou cara, o estilingue virou árvore com boca,
  a armadilha da especial virou uma bocarra com dentes.
- A especial pediu "média, mais larga que alta" e saiu mais alta que larga
  nas três.
- O despixellab achata pra 23 cores: a pedra cinza do estilingue foi pro verde.
