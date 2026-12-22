# HANDOFF — herói RELIGIOSOS (Vossan), 2026-09-22

Cole isto numa conversa nova. Nada aqui foi testado no Godot — quem testa é o usuário.
**Não mexer na posição/geometria das torres** (`tower_geometry.gd`, `match_geometry.gd`): ele arrumou à mão.

## O que JÁ ESTÁ no jogo

- **Herói** `religiosos` em `MatchConfig.HERO_IDS` (nome **Vossan**, "Voz do Alto").
  Arte própria do PixelLab (alto sacerdote, 48px): idle/walk/attack/death nas 3 direções
  em `scenes/herois/Religiosos/sprites/`, ligada em `hero_avatar_art.gd`; impacto no 5º quadro.
- **Núcleo** SACRÁRIO (`scenes/nucleos/NucleoReligiososSacrario.tscn`), em `core_gate_tuning` + `core_skin_catalog`.
- **4 torres × 3 níveis**, todas animadas e montadas:
  campanário (porrada) / confessionário (elite) / púlpito (alcance) / relicário (especial).
  Regras e verbos em `docs/notas/towers__religiosos_tower.md`; módulo `scripts/towers/religiosos_tower.gd`.
- **Projéteis próprios**: `Projectile_Religiosos_Vela` (elite) e `..._Luz` (alcance),
  desenhados em PIL por `tools/monta_projeteis_religiosos.py` (0 crédito).
  Campanário usa a onda `scenes/effects/ReligiososBellWave.tscn`; relicário cura em área.
- **Tropa MONGE nos 3 níveis** (32/40/48 px, arte própria) com idle/walk/soco/**soco gigante**.
  A PENITÊNCIA (`scripts/troops/monk_penance.gd` + `tuning/monk_penance_tuning.tres`):
  3 golpes tomados → próximo soco 3x, corpo doura, clipe `attack_big`.
- **Faísca de hit** `Religioso_hit1.tscn` (escolha dele) no Monge e no Cultista.
- **Áudio completo**: `audio/Falas/Vossan/` (8 falas + nome, PT e `_eng`) e
  `audio/Musicas/Herois/Vossan/` (hino1, hino2, ultimate), já nos nós do
  `AudioManager.tscn`/`MusicManager.tscn` e em `hero_anthems.gd`.
- **Ultimate**: entrada `JULGAMENTO` em `hero_ultimates.gd` + cor `7fb2ff`.
  O golpe é o MESMO dos 4 heróis (o herói desce na faixa e vira tropa — as receitas
  por herói são o show antigo, `legacy_strikes_enabled = false`).

## O que FALTA

Precisa de crédito PixelLab (~$0.54 sobrando; ~1 geração = US$ 0,018):
1. ~~Tropas Cultista (elite) e Padre (alcance)~~ **FEITAS em 2026-09-22** (escopo
   reduzido a pedido do usuário: 1 personagem por tropa — sem escada de 3 níveis
   como o Monge —, walk+attack em down/up/side, idle só em down (up/side clonam
   o 1º quadro do walk), sem death própria (reusa o attack), sem run separado
   (usa o walk). `create_character` v3 (32px Cultista / 40px Padre, sem
   referência) + `animate_character` (walk=template, idle=breathing-idle só
   south, attack=v3 custom) + `tools/amacia_contorno.py`. Folhas em
   `tilesets/enemys/Religiosos_4_chars/{Cultistas/pixellab_cultista,Priest/pixellab_padre}/`,
   script gerador `_personagem_novo()` em `tools/monta_tropas_religiosos.py`
   (mesmo padrão do `MONGE_NOVO`). Custou ~14 gerações no total ($0,25) — bem
   abaixo do estimado. **Líder também FEITO** (mesmo escopo reduzido, mesma
   sequência: create_character v3 32px sem referência + walk/idle/attack).
   **Padre ganhou escada de verdade depois** (usuário achou o N1 original
   grande demais): aquele virou N2, N1 novo é 32px (acólito simples, sem
   ornamento) e N3 é 48px (bispo com báculo dourado), pé alinhado à mão
   (Padre2 subiu 4px, Padre3 subiu 8px dentro do próprio quadro, igual ao
   Monge). Cultista e Líder continuam com 1 personagem só nos 3 níveis —
   dá pra fazer a mesma escada neles se sobrar crédito. **Saldo final: $0.12**
   (praticamente zerado; próxima geração PixelLab só depois do reset em
   04/10 ou com mais crédito).

Sem crédito (só código/arte nossa):
2. **Chão/arena própria** — cai no `chao_mage` (`terrain_arena.gd`).
3. **Ícones do dock** — falta `ui/icones/botoes_ui/religiosos/` (base/elite/distancia/especial).
4. **Forma do INTERROMPER** — `cancel_strike.gd` cai no "bolt" genérico (orc=axe, vampiro=crescent).
5. **% de dano do herói** no painel de torres (`tower_damage_tuning.gd`) — cai no neutro.
6. **Emotes** (`emote_catalog.gd`) e **showcase** da tela de título.
7. Skins de herói/torre/núcleo/ultimate (catálogos sem entrada — a janela SKINS fica vazia).

## Corrigido depois do handoff

- **Torres paradas no idle**: o hook do ESPECIAL estava em `_tower_support_fire`
  (que só recebe melee_base/melee_especial) e o ALCANCE não tinha hook —
  os dois agora entram em `_tower_fire_once`, e o púlpito ganhou `_pulpit_fire`
  + `tuning/religiosos_pulpit_tuning.tres`. Ver
  `docs/notas/towers__religiosos_tower.md#bug-idle`.
- **Herói cortado**: as folhas estavam em célula de 48 e o ataque do v3 volta em
  60 — vazava quadro vizinho. Refeitas em célula 60 (centradas), `frame_size` 60
  em `hero_avatar_art.gd` e em `tools/build_hero_anim_scenes.py`. Ver
  `docs/notas/data__hero_avatar_art.md#religiosos-frame-size`.
- **Púlpito N1 está em baixa resolução**: a peça nasceu numa tela de 64x48 e o
  conteúdo ocupou só 41px. Regerar em ~96x72 (1 geração) quando der.

- **Todas as folhas de tropa estavam cortadas** (mesma causa do herói: o ataque
  do v3 vem numa tela maior). Refeitas por `tools/monta_folhas_pixellab.py` a
  partir dos zips do PixelLab. Ver `docs/notas/troops__monk_penance.md#folhas-cortadas`.
- **Monge fora do multiplicador de escala**: `TroopVisualTuning.tipos_escala_propria`
  (a arte dele já tem uma folha por nível).
- **Campanário ganhou projétil**: `Projectile_Religiosos_Sino`, um por alvo, além do anel.

## Receitas que valem pra tudo

- Torre nova: `create_image_pixen` largura = nº de células × 32, altura livre, 1 geração,
  `no_background`, `low top-down`, `selective outline` — depois `animate_image`
  (idle 4 / ataque 8) e `tools/monta_torre_religiosos_base.py`. Seção 9 do `docs/GAMEDESIGN_torres.md`.
- Tropa/herói: contorno preto do PixelLab sai com `tools/amacia_contorno.py`
  (torre NÃO passa por ele — torre do jogo tem contorno).
- Limite de 3 jobs simultâneos na conta; ele gera em outra conversa ao mesmo tempo.
