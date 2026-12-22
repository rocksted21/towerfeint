# ENTRADA TRIUNFAL do ULT — `scripts/heroes/hero_ult_entry.gd` (2026-10-04)

<a id="cabecalho"></a>
## `cabecalho`

─── DE ONDE VEIO ───
Pedido dele, mexendo nos ultimates: "o herói já tá lá" quando o card some — ele só descia
andando da casa até a lane (0,25-1,1 s). Ele quis uma entrada de filme: o herói sai de
onde está, chega triunfal na lane e faz a pose do ULT. A espera do card que ele reclamou
antes ("travado 1-2 s") era espera SEM serventia; espera que é show pode existir.
Escolhido o SALTO (o olho segue o arco da casa até a lane, então a lane escolhida fica
óbvia — sumir/aparecer perderia isso). Primeiro só o Gorlas, pra ele testar.

─── O QUE ACONTECE ───
1. Agacha no lugar (`crouch_seconds`, quadros 0-4 de `orc_ult_jump.png`).
2. Voa em arco até a coluna de pouso (`air_seconds`, altura `jump_height_px`), parado no
   último quadro do salto; sombra no chão encolhendo no alto.
3. Pouso de super-herói (`orc_ult_land.png`, `land_seconds`): tremor de tela
   (`land_shake_px`, pelo `Camera2D.offset`, que ninguém mais usa) + GroundSlamEffect no pé.
4. Golpe de entrada (`orc_ult_cast.png`, `cast_seconds`); em `cast_hit_at` sai o anel e o
   efeito do herói. Depois ele vira a tropa de sempre e vai brigar.
Total padrão ≈ 2,7 s. Enquanto isso ele está em `intro = "walking_in"`: não briga, não é
alvo de briga (igual à descida antiga). Torre ainda pode atirar nele.

─── COMO A MARCHA ANDA SÓ NO VOO ───
A descida antiga é o `walking_in` do TroopMovement (lerp de x/lane pela duração). `begin()`
estica a duração pra entrada inteira e grava `intro_move_from/to` (frações da duração): o
TroopMovement só anda nessa janela (`tm`). Sem as chaves, nada muda pra ninguém.

─── ONLINE ───
`ult_entry_at` (relógio de animação) e `ult_entry_alias` viajam no retrato; pose, arco,
sombra, tremor, poeira e anel saem LOCAIS dos dois lados pelo mesmo relógio. Só a REGRA
(BERRO) roda no host; a ARRANCADA já viaja no retrato (`win_rush`) e o rastro aparece no
cliente. Nada testado em 2 máquinas.

─── ONDE MORA ───
- Módulo: `scripts/heroes/hero_ult_entry.gd` (preload, sem class_name; não cita as classes
  do herói em campo porque elas preloadam ele). Tuning `tuning/hero_ult_entry_tuning.tres`
  (`enabled` desliga tudo e volta a descida andando).
- Ganchos: `HeroLaneUnit.deploy(..., ult_entry)` (só o ULT normal passa true — skill e
  herói-em-campo também usam deploy e NÃO saltam), `_drive_pose` (a pose é da entrada),
  `tick` (tremor), `entry.clear` junto de cada `body.despawn`;
  `HeroLaneBody.spawn` (instala as poses) e `sync_entry`; `TroopMovement` walking_in (`tm`);
  `TroopWinRush.grant`; `HeroUltimateSystem` passa `true` nos 2 deploys do ULT.
- Folhas: `scenes/herois/Orc/spritesnovos/orc_ult_{jump,land,cast}.png`, 1 linha, célula 68,
  alinhadas pelo pé com o quadro 0 do attack lateral (20,11,48,57). Herói sem as 3 folhas em
  `ART` desce andando como antes. PNG novo precisa do import do editor (até lá `available`
  dá false e ele desce andando — sem erro).

─── PIXELLAB (Gorlas, 0ffa71b3, v3 west, 1 geração cada) ───
- `ult_salto` 8q: agacha, puxa o machado, decola; usados os quadros 0-6 (6 = no ar).
- `ult_pouso` 8q: começa do quadro 6 do salto e termina no quadro 0 dele (pose parada);
  tela 68x72 cortada 2 px em cima/embaixo; usados 1-8.
- `ult_berro` 12q: rugido com bafo, termina na pose (end = rotação). Saiu menos exagerado que
  o pedido (não ergue o machado bem alto) — refazer se ele achar fraco.
Prévia: `arte_ideias/gorlas_entrada_ult.gif` (Python, sem o shader/escala do jogo).

<a id="berro"></a>
## `berro`

BERRO (Gorlas): no pico do golpe, toda aliada viva da MESMA lane (faixa do pouso — o
`home_band` dele só nasce no fim da descida, então vale `intro_target_wide_offset`) ganha a
ARRANCADA por `berro_rush_seconds` (corre 1,5x e não pega briga nova). Atirador fica de fora
por padrão (`berro_includes_ranged`), como na ARRANCADA normal. Ideia de 2026-10-04: o ULT de
cada herói vira uma entrada com golpe próprio que ajuda a ATACAR (nunca apagar o exército do
outro) — Zarak mantém dano (meteoro), ele confirmou.

<a id="os-sete"></a>
## `os-sete` (2026-10-05)

Os outros 6 heróis ganharam a entrada (mesma receita do Gorlas) e o golpe PADRÃO de cada
um — ver docs/notas/heroes__ult_strikes.md. Aqui ficou só a cola:
- `ART` tem os 7; `STRIKES` liga o efeito ao módulo (`ult_strike_<golpe>.gd`). BERRO
  continua aqui embaixo.
- Tempo por herói: `cast_seconds(alias)` (a REVOADA é mais longa) e `hit_at(alias)`
  (instante do golpe na pose, um por golpe no .tres). `total_seconds(alias)`/`phase` usam o
  alias que viaja no retrato.
- `hidden()` (REVOADA): corpo invisível e barra escondida enquanto ela é morcego.
- DIVISÃO: amassa-e-estica pelo `HeroLaneBody.sync_entry(..., squash)`; o pé fica no chão.
- METEORO: o golpe sai no POUSO (`_on_land`) e não na pose; rastro de labaredas no voo.
- Anel do golpe com a cor de cada herói (`<golpe>_ring_color`).

Folhas (PixelLab v3 west, 1 geração cada, 17 no total — o pouso da Lumali é o salto ao
contrário): montadas por `tools/monta_ult_entry.py`, que cola cada quadro na célula do
corpo-cena do herói (68; Velara 64; Lumali 56) com o PÉ no mesmo ponto do quadro 0 da
linha lateral do idle. Quadros usados: salto 0-7 (0-6 na Velara e na Lumali; o último
fica parado no ar), pouso 1-8, golpe inteiro (13). Personagens: Zarak 6b432493, Velara
4168862b, Lumali 92c4012b, Vossan e3a8d459, Mykora 5da78385, Aldran D2 3f529a2c (grupos
`ult_salto`, `ult_pouso`, `ult_<golpe>`). Prévias fora do jogo: arte_ideias/ult_entradas/.
Sem o import do editor as folhas não existem pro jogo e o herói desce andando, sem erro.
