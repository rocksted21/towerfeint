# Vampiro ALCANCE N1 — ideias sem caixão (2026-09-16)
v3, tela 56, selective outline, low detail. Caixão só como projétil.
| ideia | character_id |
|---|---|
| Coveiro A (pá em pé ao lado) | 5d3980df-9ca7-4e8e-8f24-5dde53834348 |
| Coveiro B (apoiado na pá) | a994f326-ff30-4a99-9679-80ce8cc9d254 |
| Coveiro C (pá no ombro) | 39bb47f6-0be3-4a55-bf02-d412636e34f9 |
| Igor A (corrente no chão) | 81d4aa76-49c1-469b-93b0-0e901d77c9f2 |
| Igor B (candelabro + corrente) | 9c0f6a8c-073d-4b3a-840f-0e4ef56d0e6f |
| Igor C (em cima do pilar) | 034222b6-73b0-47b6-ab6d-41a7337aace6 |
cov_N2a | b3049eb6-cd53-4360-9a14-e3a6bee378b2
cov_N2b | 4de59b62-1101-47b6-92b4-e52e653be175
cov_N3a | 1b7877b0-50e2-487d-b808-b8183fb4137a
cov_N3b | 6f2f5250-f310-4959-a355-bbea49761739
igor_N2a | e6d7d8fc-6db9-47f9-9610-fea1d775b3d7
igor_N2b | 960b9b9e-3161-41b8-9f1b-6767417b7a88
igor_N3a | e694b5b5-26d8-4307-9a6b-a174ae07f905
igor_N3b | c4519ed6-7605-4bd7-a68c-afc9a1bdd3f4
cov_N2c | 755ad2e5-7c12-4382-ad44-3a85ebbcee7b
cov_N2d | 04237b04-3b44-4721-842d-ea6e0e110f6c
cov_N2e | da7c3980-9327-4349-b926-578de3f7d326
cov_N1p1 | 2fce6111-3512-4adc-960a-2e00dad1471a
cov_N1p2 | 209025cb-653a-4a3a-85ac-6aef0430fb65
cov_N1p3 | 903f9727-003e-4b78-8db3-553f59d5bae7

## ESCOLHIDAS (2026-09-17)
- Coveiro: N1 = cov_N1p3 (903f9727-003e-4b78-8db3-553f59d5bae7, tela 52, pá à DIREITA — espelhar) → N2 = cov_N2d (04237b04-3b44-4721-842d-ea6e0e110f6c, tela 60) → N3 = cov_N3a (1b7877b0-50e2-487d-b808-b8183fb4137a, tela 64)
- Igor: N1 = igor_C (034222b6-73b0-47b6-ab6d-41a7337aace6) → N2 = igor_N2a (e6d7d8fc-6db9-47f9-9610-fea1d775b3d7) → N3 = igor_N3a (e694b5b5-26d8-4307-9a6b-a174ae07f905)
- Lição: N2 em tela 60 com pá mais alta ENCOLHEU o boneco (N2a/N2b); "BIG character ... shovel top only slightly above his head" consertou. N1 em 56 ficou grande demais; 52 serviu.

## Animações (2026-09-17) — v3, south, 8 quadros, em anim/<rotulo>/
- cov1/cov2: `idle` + `attack2` (refeito com end_frame = rotação sul pra VOLTAR à pose; o `attack` antigo terminava com a pá deitada). cov3: `idle` + `attack`.
- igor1/2/3: `idle` + `attack`.
- cov1 idle tem um pingo AZUL no peito — sai na redução a 16 cores ou trocar à mão.
- Prévia de tudo: animacoes_todas.gif
tum_N1a | c0a4acb6-52bd-4140-b644-63eb62a464de
tum_N1b | a364e34d-0653-4905-891c-7dd7f7e1ce3b
tum_N1c | a641b9a0-445a-49b6-ba10-5e305b1ebf59

## TÚMULO (2026-09-21) — escolhido tum_N1b como N1; caixão continua SÓ projétil
tum_N2a (tela 72) | 68135fcf-cc81-4078-8440-2abf3fe0e3aa
tum_N2b (tela 72) | 2dcaf31f-8488-4aaf-8f01-f0856cc51e5f
tum_N3a (tela 80) | 6e88714f-2121-4bb6-b2ef-d9f0759c1d6f

## Teto de largura 64 (2026-09-21) — N1 tela 52, N2 tela 60, N3 tela 64
tum_N1_52  (44x47) | f7ccadad-71e0-432a-b6fe-6e6ecbf3a960
tum_N2_60b (55x56) | 849f8a7e-dcfe-4737-aff4-74a8e0f6d4ac
tum_N2v1   (52x58) | 2923fe28-a0c4-4bea-9adc-0ff4f217fad1
tum_N2v2   (52x54) | 02596c69-9970-4336-b7ea-6a8131b7b0d2
tum_N2v3   (60x56) | 2f66dc21-d0d5-4e2c-9061-e15514260616
tum_N3c1   (60x58) | 58d79e2c-db08-4c72-a9e0-c0d96d58334e  (cruz de pedra)
tum_N3c2   (64x60) | 745e9f1e-2c3e-4095-810c-c778742728a6  (grade + 2 lapides)
tum_N3c3   (64x64) | 0630067b-3be9-4d99-8606-32d34df0c3dc  (arco de mausoleu)
APAGADOS: tum_N2a/N2b (72), tum_N3a (80, boneco encolheu), tum_N3b/c (76) — grandes demais

## ESCOLHIDAS TÚMULO (2026-09-21)
- PADRÃO: N1 = tum_N1_52 (f7ccadad) | N2 = tum_N2v2 (02596c69) | N3 = tum_N3c3 (0630067b)
- SKIN (loja, cristal): N1 = a escolher | N2 = tum_N2v3 (2f66dc21) | N3 = tum_N3c2 (745e9f1e)
- Candidatas de N1 da SKIN (tela 52, lanterna dourada + grama + grade):
  s1 | 6e1d0f7f-58a7-4c40-86ec-18debf6065af
  s2 | 125217c1-a0be-41d2-8553-069d6966cbb7
  s3 | ce9072a4-df45-4b21-a6ac-a8aa316c1624
- SKIN N1 escolhido: s2 (125217c1-a0be-41d2-8553-069d6966cbb7, 48x49)
  CONJUNTO FINAL -> padrao: f7ccadad / 02596c69 / 0630067b | skin: 125217c1 / 2f66dc21 / 745e9f1e

## Animações (2026-09-22) — v3, south, 8 quadros, em anim/<rotulo>/
- tumb1/2/3 (padrão N1/N2/N3): idle + attack (pá enterrando, end_frame = rotação sul).
- tumbskin1/2/3 (skin N1/N2/N3): só idle por ora.
- Prévia por nível: tumb{1,2,3}_combo.gif, tumbskin{1,2,3}_combo.gif

## Ataque refeito (2026-09-22) — "enfia e arremessa" num golpe só, 10 quadros
tumb1/2/3 attack2 (10f) substitui o attack antigo (apagado — pá torta, terreno bugado). end_frame = rotação sul.
tumbskin3 idle2 (8f) substitui idle (apagado — balanço grande demais, parecia remo).

## N1 refeito + N3 ataque de frente (2026-09-22)
- N1 PADRÃO trocou de f7ccadad (apagado, lápide colada na pá bugava anim) para
  tum_N1_52v2 = 39fc859f-5153-4bed-9092-e5160d1f0e90 (52x52, lápide isolada atrás/esquerda) — idle + attack2 ok
- N3 attack2 (side, ruim) apagado; novo attack3 em 0630067b mira a câmera (arremesso de frente)
- CONJUNTO FINAL PADRÃO agora: 39fc859f (N1) / 02596c69 (N2) / 0630067b (N3)

## Ataques da SKIN feitos (2026-09-22)
tumbskin1/2 attack2 (10f, golpe padrão) | tumbskin3 attack3 (10f, arremesso de frente pra câmera)
CONJUNTOS FINAIS COMPLETOS (idle+attack nos 3 níveis, prontos pra integrar):
- PADRÃO: N1=39fc859f | N2=02596c69 | N3=0630067b
- SKIN:   N1=125217c1 | N2=2f66dc21 | N3=745e9f1e
Próximo passo: baixar spritesheets e integrar em scenes/torres/Torre_Vampire_Alcance*.tscn
(hoje usa tile_00x.png estáticos + Projectile_Torre_Vamp1 pro caixão — manter o projétil).

## N3 padrão: ataque finalmente resolvido (2026-09-22)
attack3/4a/4b/4c/5 apagados (pá sumia/virava borrão — o arco de pedra atrás da cabeça
brigava com o gesto "por cima"; até o modo PRO de 20 gerações falhou do mesmo jeito).
attack6 (v3, 8f, golpe CONTIDO na altura do peito, sem passar por cima da cabeça) funcionou.
CONJUNTO FINAL PADRÃO: N1=39fc859f(idle+attack2) N2=02596c69(idle+attack2) N3=0630067b(idle+attack6)

## N3 ataque: resolvido de vez no PixMiniMax (2026-09-22)
attack6 (v3, contido) e attack7 (v3, exagerado - virou borrão branco) descartados.
Solução: animate_image_pixminimax direto na rotação sul (não é animação "de character",
é imagem solta), first_frame=last_frame=rotação sul pra fechar o ciclo, 12 quadros.
job 30226eee-c1c0-4ece-aa41-21f386cbce1a — frames salvos em pixmini2_f0..12.png,
gif tumb3_pixminimax_loop.gif. Pá nunca some, estocada nítida, terra voando, volta à pose.
PRÓXIMO: usar esses 13 frames como o "attack" oficial do N3 padrão (converter/registrar
como sprite sheet pro tower.tscn) em vez de uma animação anexada ao character do PixelLab.

## INTEGRAÇÃO NA CENA (2026-09-22) — feita, nunca vista rodando no editor
Trocado o caixão estático (tile_001/002/003 antigos, ficam órfãos na pasta,
não apagados) por AnimatedSprite2D "Coveiro" (idle/attack) em:
- scenes/torres/Torre_Vampire_Alcance.tscn (N1)
- scenes/torres/Torre_Vampire_Alcance_Nivel2.tscn (N2)
- scenes/torres/Torre_Vampire_Alcance_Nivel3.tscn (N3)
Arte final em tilesets/torres_recorte/Torre_Vampire_Alcance_NivelN/v3_idle.png
+ v3_attack.png (quadros RENORMALIZADOS: pés ancorados, canvas único por
nível — os frames crus do PixelLab tinham tamanhos diferentes entre
idle/attack por causa do "silhouette growth").
Gatilho do ataque: scripts/towers/vampire_tower.gd::_vampire_ranged_play_attack,
chamado em _vampire_ranged_fire — mesmo padrão do braço da catapulta do Slime.
Nota completa: docs/notas/towers__vampire_tower.md#vampire-ranged-play-attack

SKIN "Lampião" preparada em scenes/torres/skins/vampire/alcance/lampiao/
(Nivel1/2/3.tscn + arte/ + skin.md), mas NÃO registrada no catálogo
(tower_skin_catalog.gd) — preço/nome/cor ficam pro usuário decidir; é só
plugar uma entrada em HERO_SKINS["vampire"]["alcance"].

PENDENTE (avisar sempre): posição Y do personagem e dos marcadores "tiroN"
foi calculada, nunca visto rodando — conferir no editor se o Coveiro
flutua/afunda no grid e ajustar o `position` do nó "Coveiro"/tiroN.

## Limpeza no PixelLab (2026-09-22)
Apagados os 34 personagens de teste desta exploração (Coveiro/Igor da sessão
2026-09-16/17 + todas as variações de N1/N2/N3 rejeitadas). Só sobraram os 6
do conjunto final:
- padrão: 39fc859f (N1) / 02596c69 (N2) / 0630067b (N3)
- skin:   125217c1 (N1) / 2f66dc21 (N2) / 745e9f1e (N3)

## N1 em tela 40 (2026-09-22) — "muito grande" em 52
p40 a (38x36, pá no ombro) | 772be082-02a8-4e05-85f8-43367815bd94  <- ESCOLHIDO, em jogo
p40 b (26x36, sem pá)      | ba0cc369-5a85-4edf-b60a-e902cee304da
p40 c (26x38, cartola)     | 77b85323-2df3-4b5b-ba27-abe02b5531b5
