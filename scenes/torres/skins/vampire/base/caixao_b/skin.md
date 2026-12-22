# Caixão B — caixão de MADEIRA com cruz dourada (a padrão é o sarcófago de pedra, família C)

PixelLab v3 (2026-09-16): N1 5f6703e7-def3-4852-bbb9-3ce1a14b90eb (tela 36),
N2 "B N2 b" 4ff3d32a-c728-4caf-ba8b-04a1529dc811 (44, velas em cima),
N3 "B N3 a" ba139e31-eece-4bea-bb6a-70cf55eafd54 (52, filigrana + veludo).

Ataque: N1/N3 `attack_open` (tampa abre pro lado, morcegos saem — no N1 quase
não aparecem, o morcego é o projétil mesmo); N2 `attack_open2` (tampa inteira
em duas bandas, re-rolada porque a primeira subia como "orelhas"). Sem o
segundo golpe do N3 — só a padrão intercala.

SENTIDO (GAMEDESIGN_torres §9): `attack_up` = north, `attack_left` = west
(abertura pra esquerda), `attack_right` = west espelhado, nos 3 níveis
(subpastas `up/ left/` em `pronto_B_N*`).

Contato depois da poda de quadros parados (o montador imprime): **N1 attack =
3, N1 attack_left/right = 3**; todo o resto 4. A padrão usa 4/4/4 +
`attack_left/right@2 = 3` em `tuning/vampire_coffin_tuning.tres` — na troca
de skin, o `contact_frame_by_anim` tem que virar
`{"attack@1": 3, "attack_left@1": 3, "attack_right@1": 3}`.

Projétil: o mesmo morcego da padrão, folha copiada em `arte/NivelN/morcego.png`.
Quadros 16 cores em `arte_ideias/vamp_caixao_n1/pronto_B_N{1,2,3}/`.
Gerador: `tools/monta_torre_vamp_base.py <pasta> <nivel> caixao_b`.
