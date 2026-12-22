# HANDOFF 2026-10-01 — XP e NÍVEL DO HERÓI

Resumo pra continuar em outra conta/sessão. Nada foi testado em 2 aparelhos (online).
Visual conferido em FOTO num clone isolado (ele liberou: "realize os testes visuais aqui").

## 1. O que foi feito

### Regra (`scripts/match/hero_xp.gd`, `game.hero_xp`, tuning `tuning/hero_xp_tuning.tres`)
- XP vem de 3 lugares:
  - **virada que passa: +2** (derivado de `game.beat`, a 1ª vale 0);
  - **ATAQUE que acerta a torre: +5** (1x por ataque; quicou no escudo/defesa = nada) — `tower_assault.gd::_paid_hit`;
  - **abate do herói em campo no ULT: +1** — funil `war_hero.gd::note_blow` → `HeroXp.note_blow`.
- Defesa e construção NÃO dão XP (de propósito: tartaruga / ouro separado do herói).
- **Custo do nível, cada um mais caro** (ideia dele): nv2 = 15, nv3 = 20, nv4 = 25 (`level_cost`).
  Só com viradas: nv2 na virada 9; nv3/nv4 só jogando. 1ª rodada era +1 de tudo e o ULT
  "upava quase pro nv4" — por isso a escala nova.
- `enabled = false` volta tudo ao nível pelo relógio antigo (`HeroLaneUnitTuning.level_for_turn`).

### O que o nível faz HOJE
- **Dano do ATAQUE na torre** × 1 / 1,5 / 2 / 2,5 (nv1..nv4) = "mesmo nível, 2 ataques"
  (`attack_mult_by_level`, `tower_assault.gd::_damage`).
- **ULT**: o herói desce na lane no nível do XP (vida/ataque da escada `HeroLanePower`, dano no
  núcleo). Subiu de nível NO MEIO do ULT = fica mais forte na hora (`HeroLanePower.relevel`,
  vida na mesma %). Chave `ult_levels_up_live`.
- **Casa cresce pelo nível** (cabana nv2, forte nv4) — `hero_house_tuning.stage_by_hero_level`.
- Skill, defesa e mana NÃO mudam com o nível (ainda).

### Visual
- **QUADRO na base** (`scripts/heroes/base/hero_level_plate.gd`, desenhado por `hero_house_layer.gd`),
  no lugar da antiga barra de mana da casa: `[selo do nível] + MANA + XP fininha embaixo`
  (ordem vida > mana > XP, de MOBA). Azul em cima, vermelho embaixo. A mana do quadro fica
  SEMPRE à mostra (`mana_always`). Posição: `frame_offset` / `frame_offset_red`.
- **"+N XP" voando** (`scripts/heroes/base/hero_xp_fx.gd`, `game.hero_xp_fx`, z 11): sobe de onde
  o XP saiu (herói no ataque, tropa no abate) e uma bolinha-cometa voa até a barra; a barra só
  enche quando ela pousa. Virada: "+2 XP" ao lado do quadro.
- **LEVEL UP**: coluna de luz + anel no chão + faíscas + "[selo] LEVEL UP!" + som (PROVISÓRIO:
  `sfx_movement_portal3.wav`, trocar no Inspector `level_up_sound`). Letreiro foge do quadro (em
  casa no vão de cima vai pra baixo) e do aviso DESTRUA (em campo foge do meio da tela).
- Selo incha por `draw_set_transform` — NUNCA animar corpo de fonte (vaza atlas de glifo).

### Online
- XP ganho no retrato: `xp_b` / `xp_r` (`net_match.gd`). "+XP" pelo vfx `"xpg"`
  (`net_match.record_xp_gain` → `net_vfx_replay.gd`). LEVEL UP e "+2 XP" da virada saem do
  estado nos dois lados. **Não testado em 2 aparelhos.**

### Arquivos
Novos: `scripts/match/hero_xp.gd`, `scripts/match/hero_xp_tuning.gd`, `tuning/hero_xp_tuning.tres`,
`scripts/heroes/base/hero_level_plate.gd`, `scripts/heroes/base/hero_xp_fx.gd`.
Mexidos: `tower_assault.gd`, `hero_lane_unit.gd` (+`relevel`), `hero_lane_power.gd` (+`relevel`),
`war_hero.gd` (1 gancho), `hero_house_layer.gd`, `hero_house_tuning.gd`, `hero_level_badge.gd`
(`draw_centered`, `side_for`, alpha), `arcane_feint_match.gd` (`hero_xp`, `hero_xp_fx`),
`match_bootstrap.gd`, `net_match.gd`, `net_vfx_replay.gd`.
Notas: `docs/notas/match__hero_xp.md` (#numeros #dano #ult-ao-vivo), `heroes__base__hero_level_plate.md`,
`heroes__base__hero_xp_fx.md`. Backup: `../backups/xp-do-heroi-2026-10-01/`.
Prints: `work/xp_heroi_prints_2026-10-01.png`.

### Bancadas (SÓ no clone de scratch, não estão no projeto)
Clone APFS (`cp -cR new-game-project <scratch>/tf_xp`, `config/name` trocado), varredura
`--headless --editor --quit`, depois: XpLab (mede abates/XP do ULT), XpShot (fotos do quadro,
"+XP", LEVEL UP), XpUlt (ULT com campo cheio + level up forçado no meio). Truque: espelhar as
torres vermelhas pro azul (fora das colunas 5..7) pra ter campo cheio.

### Pendências / avisos
- Outra sessão mexia no projeto ao mesmo tempo (dica de faixa no `match_bootstrap.gd`) — conferir
  diffs antes de editar arquivos compartilhados.
- Tarefa em segundo plano aberta: "Fix duplicate stinger signal on repeated ULT"
  (`scenes/audio/music_manager.gd:317`, erro de sinal repetido com 2 ULTs seguidos).
- Godot zumbi de outra sessão (projeto Duelo Feint, `--headless ... smoke_towers.gd`, PID 26023,
  rodando há 5 dias) — não matei, avisar/matar manualmente.

## 2. Próximo passo — IDEIAS (aprovadas por ele: "gostei de todas")

**REGRA DELE PRA TUDO: o que o nível libera tem que ser MUITO VISÍVEL e INTUITIVO no momento
em que libera** (ex.: o LEVEL UP já existente anunciar "ULT LIBERADO!", "ENCANTO NV3!" etc.,
carta mudando de cara, cadeado sumindo).

### A ideia dele (a principal): a SKILL sobe junto com o nível
Acaba o vai-e-vem de nerf/buff das skills: a força da skill é o nível do herói.
- **Velara — ENCANTO**: hoje encanta qualquer nível (pegava nv3 sempre). Novo: só encanta tropa
  de nível **≤ nível do herói**; nv3 encanta nv3; **nv4 encanta a ESPECIAL**.
- **Zarak — CHAMADO**: mesma lógica (chama tropa até o nível do herói); **no nv4 volta a puxar o
  SPAWN INTEIRO da torre**, como era antes do nerf de 09-29 (`call_single_troop`).
- Os outros heróis no mesmo molde (definir com ele): Gorlas TAMBOR, Lumali FUSÃO, Vossan MÁRTIR.
- **Skill escolhe a LANE**, igual o ULT (mais controle): reaproveitar a escolha de lane do ULT
  pela carta (`scripts/ui/card_hand/card_lane_pick.gd`, chave `lane_pick_enabled`). Ele acha
  melhor — confirmar o fluxo (toque na carta → lanes acendem → toque na lane).

### As minhas (ele gostou)
- **ULT destrava no nv2** (tipo MOBA): 1º LEVEL UP vira "ULT LIBERADO!"; carta do ULT com
  cadeado + "NV2" até lá. IA precisa respeitar também.
- **Skill +1 no nv3** (encaixa na ideia dele): CHAMADO 2 tropas, MÁRTIR levanta com vida cheia
  (`martyr_rise_hp_ratio`), TAMBOR área maior (`drum_radius_cells`), ENCANTO dura mais,
  FUSÃO cresce mais (`fuse_max_scale`).
- **nv4 dá 1 ULT de presente** (sem mana) — há `HeroUltimateSystem.grant_extra_use`.
- **Ousada (deixar por último):** evoluir torre pro nv3 exige herói nv3 (amarra ouro e XP).

### Regras de trabalho que valem aqui
Respostas curtas (3-5 linhas); tuning no `.tres`; módulo novo em vez de inchar arquivo;
comentário longo em `docs/notas/`; backup antes de mexer; não abrir o Godot dele (bancada só
em clone e com liberação); nada de crowd control; nada "roubado"; texto nunca miúdo no celular.

## 3. Continuação Codex — regra ativa aprovada

- XP só por viradas: +3; custos 12/15/18. Nv2 no turno 5, nv3 no 10, nv4 no 16.
- Cinco skills por nível implementadas; tabela em
  `docs/notas/heroes__hero_skill_progression.md`; tuning próprio `.tres`.
- Skill escolhe lane pela carta; selo/regra atual e aviso no LEVEL UP.
- Lumali retoma alvo morto/inválido, na lane escolhida; busca 0,5 s, espera 3 s.
- Gorlas mantém DEF 20%. Novas IAs estratégicas continuam adiadas.
- As sugestões de liberar ULT no nv2, ULT grátis no nv4 e travar torre nv3
  não fazem parte deste pedido de implementação.

## 4. Ajuste após teste no celular — regra de interface atual

- Escolha da SKILL dormente: `tuning/card_hand_tuning.tres` →
  `skill_lane_pick_enabled=false`. SKILL sai com um toque e o herói escolhe
  a lane. ULT mantém carta → lane (`lane_pick_enabled=true`).
- Carta de skill só com nome, ícone e mana; nível e ATÉ1/2/3 removidos.
- `ai_call_max_per_turn=0`: sem teto numérico de CHAMADOS da IA por turno.
  ULT já está ilimitado por mana na configuração atual.
- Progressões, curva de XP e retarget da Lumali continuam implementados.

## 5. ULT GRÁTIS no nv4 + PRÉVIA DO GOLPE na barra (2026-10-01, noite — sem rodar)

- **ULT GRÁTIS**: chegou no nv4 → 1 ULTIMATE sem mana (`hero_xp_tuning.free_ult_level`/`free_ults`).
  Carta acende com GRATIS no lugar dos pips (`card_hand_tuning.ultimate_free_text/_color`); LEVEL UP
  do nv4 ganha a linha "ULT GRATIS!" (`free_ult_text`). Gastou, volta a custar 5. IA solta assim que
  tem 2 inimigos na lane. Módulo `scripts/heroes/hero_ultimate_gift.gd` (`HeroUltimateSystem.free_now`);
  online `ulf_b`/`ulf_r`. Nota `docs/notas/heroes__hero_ultimate_gift.md`.
- **PRÉVIA DO GOLPE**: durante a CARGA do ataque, o pedaço que a pancada vai tirar (com o nível do
  herói) pisca amarelo ↔ vazio na barra da torre; se derruba, 3 caveirinhas pulando em cima da barra
  (camada z 4). Defesa armada/de guarda ou escudo = some. `scripts/rendering/tower_hit_preview.gd` +
  `tower_hit_skulls.gd`; grupo "Prévia do golpe (10-01)" no `tower_assault_tuning`. Nota
  `docs/notas/rendering__tower_hit_preview.md`.
- Backup: `../backups/ult-gratis-e-previa-golpe-2026-10-01/`.
## Correção: só a skill tem lane automática — 2026-10-01

O jogador esclareceu que não pediu para retirar a escolha de lane do ULT.
ULT restaurado com carta → lane: `lane_pick_enabled=true`. SKILL continua
com um toque e escolha pelo herói: nova chave `skill_lane_pick_enabled=false`.
As duas configurações são independentes, inclusive no fallback do seletor.

## IA por herói implementada — 2026-10-01

Depois da aprovação das skills e cartas, o jogador autorizou as cinco IAs.
Módulos em `scripts/rituals/hero_ai/`; tuning em `hero_ai_tuning.tres`;
nota completa em `docs/notas/rituals__hero_ai.md`. Integração pela IA de
rituais, LiveOrders e reação à defesa; ULT repassa a faixa decidida pela IA.
Há três variações de build por herói, posturas temporárias, memória de
pressão nas torres, reserva de mana e venda legal de torre ferida. Sem
novos buffs/nerfs, teto de skill ou seleção manual de lane na carta da skill.
Compilação isolada; força prática ainda não conferida em partidas.
