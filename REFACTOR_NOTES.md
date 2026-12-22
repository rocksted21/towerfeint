## 2026-09-09 — os 5 arquivos gigantes quebrados + comentários longos pra Markdown

Pedido do usuário, em duas mensagens: "quebre os seguintes arquivos pra ficarem
umas sessões modulares" (com a lista e o eixo de corte de cada um) e, depois,
"remova os comentários também pra um MD pra ficar menor ainda os arquivos".
Ele liberou teste ao vivo nesta rodada ("pode rodar os testes aqui") — é a
primeira vez que uma leva de refactor sai daqui RODADA, não só auditada.

### O que virou o quê

| Fachada | antes | depois | Módulos novos |
|---|---|---|---|
| `towers/tower_system.gd` | 2303 | **423** | `tower_build` (115), `tower_ai_placement` (132), `tower_arcane_events` (228), `tower_state` (213), `tower_reinforcements` (210), `tower_nodes` (298), `tower_forge` (246), `tower_damage` (94) |
| `rendering/match_renderer.gd` | 2210 | **372** | `render_field` (371), `render_towers` (227), `render_troops` (332), `render_heroes` (279), `render_orders` (270), `render_reveal` (275), `render_primitives` (107) |
| `ui/MatchUI.gd` | 1720 | **347** | `match_ui_event_veil` (150), `match_ui_dock` (298), `match_ui_modals` (227), `match_ui_game_over` (128), `match_ui_hud` (184) |
| `arcane_feint_match.gd` | 1892 | **1383** | `match/match_geometry` (148), `match/match_effects` (126), `match/match_setup` (155) |
| `troops/troop_combat.gd` | 2168 | **974** | `troop_targeting` (295), `troop_reach` (115), `troop_status` (236), `troop_numbers` (164), `troop_weapon_rack` (77) |
| `troops/troop_movement.gd` | 2086 | **534** | `troop_pathing` (347), `troop_flank` (160), `troop_spawn` (433) |
| `troops/troop_abilities.gd` | 2054 | **366** | `troop_lich` (387), `troop_beholder` (330), `troop_boulder` (160), `troop_death_effects` (242), `troop_support_skills` (184), `troop_projectile_hits` (193) |

Mesmo padrão de sempre: `RefCounted` + `var game: Node2D` + `var core: <Fachada>`
(nos módulos de tropa também `var ts: TroopSystem`, que continua bare). A
diferença desta rodada pras anteriores: **TODA função que saiu ganhou repasse de
1 linha na fachada**, não só as com chamador externo achado por grep. Custa ~100
linhas por fachada e elimina de vez o risco de `has_method("_nome")` /
`Callable(obj, "_nome")` por string (`projectile_caixao_vampire.gd` chama
`tower_system.call("_purge_dead_troops")` exatamente assim).

`arcane_feint_match.gd` é o único que não encolheu muito: 1300 das 1383 linhas
dele são **declaração de const/var de estado**, e mover membro de estado pra
fora do Node quebraria os `game.<nome>` espalhados por 60 arquivos. Os 3 módulos
que saíram (régua do tabuleiro, efeitos, ajustes) usam `facade_attr = "game"` —
ali a fachada É o Node, então referência a quem ficou vira `game.<nome>`, que já
era a convenção.

### Comentário longo virou Markdown

337 arquivos de `scripts/`, 3039 blocos, **-21348 linhas (-27%)**. Regra:
bloco de 4+ linhas de comentário perde o corpo; no `.gd` fica UMA linha de
resumo (a primeira frase, cortada num espaço) mais `## ver docs/notas/<caminho
com __>.md#<ancora>`. O texto completo, sem corte nenhum, vai pro Markdown, com
âncora `<a id="...">` = nome da declaração logo abaixo do bloco.

Duas exceções embutidas na ferramenta: o **cabeçalho do arquivo** guarda o
primeiro parágrafo inteiro (até 5 linhas) — é a identidade do arquivo, quem abre
precisa dela; e âncora nunca é `game`/`core`/`ts` (vira `cabecalho` ou
`bloco-N`).

Já existia meia convenção parecida em `scripts/arcane_feint_match_notes.md`
(`## ver arcane_feint_match_notes.md → nome`). Ela continua válida onde está; a
nova mora em `docs/notas/` e usa âncora de verdade.

### Os 4 furos que ESTA rodada mordeu (nenhum é novo, todos estão na lista abaixo)

1. **Símbolo que FICOU na fachada continua bare dentro do módulo.** A primeira
   versão do script só qualificava o que MUDOU de dono; `_tower_footprint_size()`
   e cia. viraram chamada órfã. Correção: todo símbolo top-level do arquivo
   original entra no mapa de donos com `core` como padrão.
2. **Membro em MINÚSCULA também precisa de `core.`** (`variants.`, `ghost.`,
   `context_menu.`, `support.`, `ts.`, `comeback_draw.`). O regex só pegava
   `_nome`/`NOME` — deu 12 `Identifier "variants" not declared` no primeiro
   `--editor --quit`.
3. **Const movida por FAIXA de linha não entrava no mapa de donos** — 55
   `core.GRID_HOVER_FILL` apontando pra fachada que não tem mais a const.
   Correção: derivar os símbolos das faixas movidas automaticamente.
4. **Parâmetro com o mesmo nome do atributo do módulo.** O repasse
   `func _out_of_reach_x(..., reach: float)` virou `reach._out_of_reach_x(...)`
   e o `reach` ali era o `float`. Correção: `self.reach.` no repasse. Varredura
   depois nas 7 fachadas: era o único caso.

E dois **`self` passados adiante** (furo #6 puro, só aparece rodando):
`RitualLevelPair.draw(..., self)` em `render_orders.gd` e
`InterruptDash.draw_hero(self, ...)` / `CancelStrike.pose_frame(game, self, ...)`
em `render_heroes.gd` — o `self` que aquelas funções estáticas esperavam era o
MatchRenderer inteiro. Viraram `core.prims` e `core`. O primeiro só apareceu no
SmokeRun; nenhuma auditoria estática pegaria.

### Testado AO VIVO (o usuário liberou a máquina)

- `--editor --quit` limpo (só os 4 `Parse Error` antigos de `scenes/herois/*` e
  `scenes/Tropas/*`, que já estavam lá).
- **`tools/SmokeRun.tscn` (novo)** — abre `cena2` de verdade, passa por Turno
  Zero e pelos modais, roda em `time_scale 8` e imprime uma linha por virada.
  Rodado nas 4 duplas de herói (orc/vampire, vampire/infernal, infernal/slime,
  slime/orc) e, com `debug_start_beat` 14/22/32/44, até as viradas 38, 77, 76 e
  100 — pega evento arcano, APAGÃO, SURTO, evolução da torre neutra, faixa de
  virada e o ultimate da IA. **Zero SCRIPT ERROR.**
- **`tools/UiPoke.tscn` (novo)** — cutuca o que só o jogador dispara: menu de
  contexto da torre, menu do portal, fantasma de construção, blefe, as 5 janelas
  de aviso, confirmação dupla, botão de velocidade, `_select_action` +
  `_plan_at`, `_update_ui` e `_redraw_world`. Limpo.
- `UltShot` (ultimate do Slime), `EventShot` nos 3 modos (evento/apagão/dança),
  `MenuShot` em Title/HeroSelect/Lobby/Codex/Options: todos limpos.
- Tela de fim de partida aberta na mão dentro do SmokeRun: limpa.

**O que NÃO foi testado**: o ONLINE (precisa de 2 máquinas, ver
`feedback_no_game_testing`) e o tutorial. O `orbit_eye.gd:79` reclama de
`_game = get_tree().current_scene` dentro das bancadas — é artefato DELAS (a
cena raiz ali é um `Node`, não o `Node2D` da partida), não do jogo.

Backup do antes: `backups/pre-split-2026-09-09/`.

## 2026-09-08 — ritual_system.gd (2759 linhas) quebrado em 8 módulos

Pedido do usuário: "vamos quebrar em algumas partes e mover todos os
comentários (só deixar os mais importantes)". `ritual_system.gd` tinha virado
o maior arquivo do bloco de rituais (2759 linhas) — vira uma FACHADA fina
(253 linhas) que só encaminha pra 8 arquivos novos, mesmo padrão `RefCounted`
+ `var game: Node2D` de sempre, cada um com `class_name` próprio:

| Novo arquivo | Conteúdo |
|---|---|
| `ritual_freeze.gd` (255) | congelamento dramático, cacos do cancelamento, teatro do leilão |
| `ritual_ai.gd` (172) | IA fácil do vermelho (abertura fixa + prioridade) |
| `ritual_orders.gd` (442) | começar ordem, passo a passo do herói, chegar/iniciar projeto |
| `ritual_progress.gd` (397) | avançar/completar/interromper/abandonar um ritual |
| `ritual_contest.gd` (179) | disputa de captura, lance secreto, resolução Rising Sun |
| `ritual_visuals.gd` (213) | anel de cast, prévia da torre crescendo, marcador de rota |
| `ritual_targeting.gd` (329) | achar célula, footprint, alvo do interromper |
| `ritual_labels.gd` (99) | rótulo de ordem, matemática da barra de progresso |

Todos nascem em `match_bootstrap.gd` junto com `ritual_system`, acessíveis
direto por `game.ritual_<nome>`. `RitualSystem` continua existindo como
fachada: todo método que já era chamado de fora via `game.ritual_system.
<nome>` (~46 métodos, achados por grep antes de mover) ganhou um wrapper de
1 linha que encaminha pro módulo dono — nenhum dos ~15 arquivos que já
chamavam `ritual_system.` precisou mudar.

**Furo batido de propósito (já documentado no #3/#8 mais abaixo neste
arquivo, mas vale repetir aqui — foi o único erro real desta rodada)**: os
métodos que viraram cruzados entre módulos (`game.ritual_freeze.thaw()`
chamado de dentro de `ritual_progress.gd`, etc.) deixaram de ser chamada
BARE de método do mesmo `self` (tipo conhecido) pra virar `game.<delegate>.
<nome>` — e `game` só é `Node2D` pro compilador, então isso é sempre
`Variant`. Todo `var rs := game.ritual_system` (17 ocorrências) e mais 6
`var x := game.ritual_X.metodo()` sem wrapper quebrariam com "Cannot infer
the type" — corrigidos pra `var rs: RitualSystem = game.ritual_system` /
tipo explícito antes de entregar. Auditoria: `grep ":= game\."` nos 9
arquivos novos, restou só 1 linha (`.instantiate() as Node2D`, segura pelo
`as`) — e uma segunda varredura de `add_child(\|create_tween(\|...` sem
`game.` na frente, `.bind(\|Callable(` — as duas zero hits.

**Comentários**: a maioria dos blocos "pedido do usuário 20XX-XX-XX: ..."
foi resumida a uma frase (o quê + por quê), sem data nem citação literal —
só ficou o comentário inteiro onde a nuance importa pra não repetir um bug
já corrigido (ex.: o histórico de "CANCELAR É APAGAR" em
`_try_resolve_interrupt`, o furo do INTERROMPER saindo de
`_maybe_abandon_departed_project`).

**Não testado ao vivo** (ver `feedback_no_game_testing` na memória do
usuário) — testar: construir/evoluir/capturar/profanar torre, INTERROMPER
(os dois lados, blefe mordido e não mordido), disputa de captura + leilão da
relíquia, IA fácil e difícil, HINO, ultimate de herói.

## 2026-09-06 — orquestração de partida extraída pra scripts/match/

Pedido do usuário: "VAMOS REFATORAR!" com o alvo já escolhido — os 3 blocos de
orquestração que sobraram no arquivo grande viraram delegate `RefCounted`
(mesmo padrão de MatchUI/MatchRenderer, `var game: Node2D` + tudo `game.X`):

| Novo arquivo | Conteúdo | class_name |
|---|---|---|
| `scripts/match/match_bootstrap.gd` | corpo do `_ready` (cria ~30 delegates na ordem certa, câmera por layout, camadas de z_index, 1º desenho) | `MatchBootstrap` |
| `scripts/match/match_loop.gd` | corpo do `_process` (portões cliente/turno-zero/menu-online/congelamento, ordem fixa dos ticks, disparo da virada) | `MatchLoop` |
| `scripts/match/beat_cycle.gd` | `_start_beat` + `_conclude_beat` + `_commit_orders` + `_consume_blue_queued_order` | `BeatCycle` |

**Repasses de 1 linha que FICARAM no match** (testes e os comentários do projeto
inteiro apontam pra `game._start_beat` etc.): `_ready` → `MatchBootstrap.new(self).run()`;
`_process` → `if match_loop != null: match_loop.process(delta)`; `_start_beat`/
`_commit_orders`/`_conclude_beat`/`_consume_blue_queued_order` → `beat_cycle.<nome>()`.
Novos membros: `var beat_cycle: BeatCycle` / `var match_loop: MatchLoop`, criados
dentro do próprio `MatchBootstrap.run()`.

**FICOU no match de propósito**: `_deposit_turn_income` + `const AI_INCOME_BONUS`
(`ai_brain.gd` lê `game.AI_INCOME_BONUS`, o teste chama `game._deposit_turn_income()`);
`_update_debug_hud` / `_update_animation_state` / `_redraw_world` (chamados por
`match_loop` via `game.<nome>()`, e `net_match.gd` também chama os dois últimos).

**Furos tratados** (ver lista #1-9 abaixo): `:=` + `game.` custom em operador
(`_online_menu_gate`, `camera_y`, `camera_zoom`, `tutorial_gold`, `blue_consume`,
`result`) → tipo explícito; `.filter()` atribuído a prop `Array[Dictionary]` via
`game.` (`floating_alerts`, `hero_taunts`, `world_taunts`) e `reveal_entries = []`
→ `var kept: Array[Dictionary] = []; kept.assign(...)`; `add_child`/
`get_node_or_null` → `game.<nome>`; chamadas nativas de layer `.match_node = self`
→ `= game`.

**Auditoria**: import de editor inteiro (`--editor --quit-after`) sem nenhum
SCRIPT ERROR/Parse Error; `tests/arcane_feint_logic_test.gd` roda com saída
BYTE-IDÊNTICA antes/depois (`PASS: 46` + o mesmo conjunto de erros de autoload
que o modo `--script` já dava por não carregar os autoloads — pré-existente);
grep de `:=\s*game\.` nos 3 novos = 0; grep de `.bind`/`Callable` nos nomes
migrados = 0. **Não testado ao vivo em partida** (ver `feedback_no_game_testing`).

`arcane_feint_match.gd`: **2093 → 1659 linhas**. Novos: `match_bootstrap.gd` (171),
`match_loop.gd` (189), `beat_cycle.gd` (159).

## 2026-08-26 — MatchUI.gd extraído de arcane_feint_match.gd

Pedido do usuário: "faça do matchui.gd" — mesmo padrão dos 4 blocos
combinados de 21/08 (Desenho/Tropas/Torres/Rituais), desta vez o bloco de
UI: `scripts/ui/MatchUI.gd` (`class_name MatchUI extends RefCounted`), 18
funções + os 5 consts EVENT_* (só usados por `_update_event_dim_and_zoom`,
migraram junto pra não repetir o furo #1 do bloco 1/4 original —
`const`/`var` solto entre funções que migram).

**Funções migradas**: `_make_event_dim_overlay`, `_update_event_dim_and_
zoom` (véu P&B da RELÍQUIA), `_make_ui` (monta a HUD a partir de
MatchHUD.tscn), `_add_ui_hover_sound`, `_show_contest_intro`, `_on_contest_
intro_ok_pressed`, `_toggle_game_speed`, `_show_game_over_screen` + `_on_
game_over_replay_pressed`/`_on_game_over_menu_pressed`, `_make_panel`/
`_panel_style` (helpers de painel — **sem chamador em nenhum ponto do
projeto**, confirmado por grep antes de mover; migradas do mesmo jeito,
prontas se algum dia forem usadas), `_update_ui`, `_update_core_bar`,
`_team_action_text`/`_short_team_state` (**também sem chamador** —
confirmado por grep, nenhuma HUD/renderer chama; dead code de sessão
anterior, movido como estava, não removido), `_planning_text`, `_mouse_is_
over_ui`.

**Ficou no match** (mesmo tendo "UI" na descrição): `_select_action`,
`_cancel_targeting`, `_plan_at`, `_unhandled_input`, `_is_valid_target_for_
selected_action`, `_wave_lane_options_text` — todas MUTAM estado de
verdade da partida (`selected_action`, `queued_order`, `pending_tower_
slot`, `status`), a mesma regra usada nos blocos 1-4 pra separar "só
desenha/mostra" de "muta estado".

**Método**: leitura manual função por função (só 19 funções, não precisou
do script Python das rodadas de 96/58 funções) — pra cada `game.X`, tipo
explícito quando o alvo era membro custom do match dentro de `:=`/operador
fora de wrapper tipado (furo #3/#5/#8): `pulse_scale` (`float`, operador
`+`/`*` fora de função tipada), `project`/`active`/`revealed` em `_team_
action_text`/`_short_team_state` (`Dictionary`, ternário azul/vermelho —
mesmo padrão do bloco 3/4 de Rituais). `as CanvasLayer`/`as Button`/`as
Label`/`as ColorRect`/`as Panel` e chamadas nativas tipadas (`get_
viewport()`, `clampi()`) ficaram seguras com `:=` mesmo com `game.` dentro,
sem precisar anotar.

**Chamadores externos corrigidos** (7 arquivos, todos via grep antes de
migrar, nenhum achado só em runtime): `tests/arcane_feint_logic_test.gd`,
`scripts/ui/tutorial.gd`, `scripts/towers/tower_system.gd` (3 pontos:
`_update_ui`, `_mouse_is_over_ui`, `_add_ui_hover_sound`), `scripts/
rituals/ritual_system.gd`, `scripts/events/map_event_system.gd`, `scripts/
troops/troop_movement.gd`, `scripts/rendering/match_renderer.gd` (4 pontos,
todos `_mouse_is_over_ui`) — todos `game.<nome>(...)` viraram `game.match_
ui.<nome>(...)`.

**Auditoria** (estática, script Python): parênteses/colchetes/chaves
balanceados nos dois arquivos (contagem ignorando string/comentário, a
contagem crua batia errado só por causa de parênteses soltos em comentário
em português); todo `game.X` em `MatchUI.gd` resolve contra func/var/const
real do match ou método nativo de `Node2D`; nenhuma chamada bare pra função
migrada sobrou em `arcane_feint_match.gd` (`grep "^func _nome_migrado"` = 0
hits); as 18 funções + `_init` aparecem exatamente uma vez em `MatchUI.gd`.

`arcane_feint_match.gd`: **2283 → 1899 linhas**. Novo: `scripts/ui/
MatchUI.gd` (428 linhas).

**Não testado no editor** (pedido do usuário: "não me pergunte nada",
sessão sem Godot aberto) — testar: HUD inteira (ouro, barra de núcleo,
barra de virada, botões de ação/torre), leilão de captura (pulso do lance +
timer), intro de disputa (pausa + OK), botão de velocidade 1x/3x, tela de
fim de partida (vitória azul/vermelha, os dois botões), véu P&B + zoom da
RELÍQUIA, tutorial (ele chama `_update_ui` toda hora).

## 2026-08-24 (2ª rodada) — tower_system.gd dividido em módulos, igual troop_system.gd

Pedido do usuário: "o tower system tá gigante também, ele tem módulos?" —
não tinha. Diferente de `troop_system.gd` (fachada fina desde 21/08,
repassando pra `troop_movement.gd`/`troop_combat.gd`/`troop_abilities.gd`/
`troop_visuals.gd`), `tower_system.gd` nasceu como um arquivo só (bloco 4/4
do refactor original) e só cresceu desde então (2076 → 2283 linhas com a
1ª rodada de hoje).

**Método**: classificação automática por nome de função (todo `_vampire_*`
→ vampire, `_orc_*` → orc, `_infernal_*` → infernal, os 10 helpers de
suporte já identificados hoje mais cedo → support, resto → core), feita com
um script Python (não à mão — 96 funções era demais pra mover uma por uma
com o Edit tool sem gastar uma fortuna de tokens). O script:
1. Faz o parse de cada função + seu doc-comment (ATENÇÃO: primeira versão
   do parser tinha o MESMO furo #1 do bloco 1/4 original — anexava o
   comentário à função ACIMA em vez da de BAIXO. Corrigido antes de gerar
   qualquer arquivo, conferido lendo o resultado.)
2. Acha referências cruzadas reais (excluindo comentários) pra decidir a
   classificação final — achou 2 casos que o nome engana:
   `_vampire_marker_position` (nome de vampiro, mas genérico — usado por
   Orc/Infernal também, ver doc da função: "os marcadores... do vampiro"
   era só o primeiro caso de uso) foi reclassificado pra CORE (utilidade
   compartilhada, mesma regra dos módulos de dado); `_vampire_mist_fire`
   chama `_apply_weapon_buff` (agora em `tower_support.gd`) de verdade —
   único caso de função de UM módulo chamando função de OUTRO módulo (não
   core), vira `core.support._apply_weapon_buff(...)`.
3. Reescreve toda chamada bare: função que ficou no MESMO arquivo continua
   bare; se o dono virou `core`, vira `core.<nome>`; se quem chama é core e
   o dono é um módulo, vira `<módulo>.<nome>` (`vampire.`/`orc.`/
   `infernal.`/`support.`); cruzado entre dois módulos não-core vira
   `core.<módulo>.<nome>`.
4. Protege literais de string (`"..."`) da substituição antes de rodar (pra
   não mexer em nomes de nó tipo `"tiroN"`/`"revive"` que por acaso batem
   com nome de função).

**Furo corrigido manualmente**: `Callable(self, "_ricochet_shield_at_enemy")`
em `_tower_support_fire` (fica em core) — `_ricochet_shield_at_enemy` migrou
pra `tower_support.gd`, então `self` (agora `TowerSystem`) não tem mais esse
método. Virou `Callable(support, "_ricochet_shield_at_enemy")`. O script de
substituição geral SÓ teria trocado o NOME dentro da string (quebrando o
lookup por string do `Callable`) se eu não tivesse protegido as strings
primeiro — furo evitado, não corrigido depois.

**Auditoria** (script, não manual): toda função original (96, incluindo
`_init`) apareceu de novo depois do split (0 perdidas, 0 duplicadas — só os
4 `_init` novos, um por módulo, que são esperados); todo `game.X` nos 5
arquivos resolve contra símbolo real do match; todo `core.X`/`vampire.X`/
`orc.X`/`infernal.X`/`support.X` resolve contra função real do arquivo
dono; nenhuma chamada cruzada aponta pro módulo errado; nenhum código
externo (match, ritual_system, troop_system, cenas .tscn) chamava as 36
funções migradas via `tower_system.<nome>` — todas eram só uso INTERNO
(disparadas por `_tower_fire_once`/`_tower_support_fire`), então não
precisou de repasse de fachada nenhum, diferente do
`_troop_has_weapon_effect` de mais cedo hoje; parênteses/colchetes/chaves
balanceados (excluindo comentário/string).

`tower_system.gd`: **2283 → 1303 linhas** (core: menu/fantasma/footprint/
geometria/IA de construção/tiro genérico). Novos: `vampire_tower.gd` (444),
`orc_tower.gd` (203), `infernal_tower.gd` (206), `tower_support.gd` (224).

**Não testado no editor.** Testar tudo que envolve torre: construir/
evoluir/menu, IA construindo, as 4 habilidades do Vampiro, arma do Orc
Furioso + Caverna, as 3 habilidades do Infernal, escudo+ricochete do
Bastião.

## 2026-08-24 — código novo estava vazando de volta pro arquivo grande

Pedido do usuário: "por que os arquivos estão enchendo de novo?" — resposta
achada por grep de comentários datados (`grep -oE "2026-08-2[1-4]"` em cada
arquivo): `troop_system.gd` quase não mudou desde 21/08 (2 comentários novos),
mas `arcane_feint_match.gd` ganhou 35 — a maioria VFX de habilidade (Lich,
Gnoll de Pedra, Demônio, escudo/arma do Bastião/Orc) que ficou no arquivo
grande só sendo CHAMADA de dentro dos módulos via `game.`, em vez de morar no
módulo que a chama. `tower_system.gd` também cresceu bastante (33
comentários), mas isso é esperado — é o módulo certo pra features de torre.

Ou seja: sessões seguintes ao refactor de 21/08 voltaram a escrever
código novo direto no arquivo grande em vez de nos módulos, exatamente o
padrão que o refactor tinha corrigido.

**Correção**: 23 funções (~450 linhas) que só eram chamadas de UM módulo
migraram pra esse módulo:
- `tower_system.gd` (suporte de torre/escudo/UI, só ele chamava):
  `_make_label`, `_disable_control_mouse_filter`, `_ricochet_shield_at_enemy`
  (+ const `RICOCHET_MAX_GRID_RANGE`), `_pick_round_robin_ally`,
  `_apply_armor_buff`, `_apply_weapon_buff`, `_fire_shield_projectile`,
  `_spawn_shield_impact_effect`, `_attach_weapon_effect_node`.
- `troop_combat.gd` (VFX de golpe genérico + ciclo do buff de arma):
  `_spawn_x_slash_effect`, `_spawn_vomit_splash_effect`,
  `_spawn_ground_bite_effect`, `_spawn_demon_fire_effect`,
  `_clear_weapon_buff`, `_detach_weapon_effect_node`,
  `_fade_in_lich_altar_piece` (+ `_begin_lich_altar_piece_fade`).
- `troop_abilities.gd` (VFX de skill especial): `_spawn_gamma_wave_effect`,
  `_spawn_ice_nova_effect`, `_spawn_ice_nova_wave_effect`,
  `_spawn_boulder_impact_effect`, `_attach_frozen_block_effect`,
  `_spawn_lich_cast_ring`, `_launch_lich_book_projectile`,
  `_fade_out_lich_altar_piece` (+ `_hide_lich_altar_piece`).

**Ficaram no match** (usadas por MAIS de um módulo — regra já estabelecida
nos blocos 1-4 de que utilidade compartilhada entre delegates fica no
arquivo grande): `_spawn_missile_impact_effect` (tower_system.gd E
troop_abilities.gd chamam) e a const `WEAPON_EFFECT_NODE_NAME` (tower_system
grava, troop_combat lê).

**Caso especial — `_troop_has_weapon_effect`**: usada por `tower_system.gd`
(1x) E `troop_combat.gd` (2x), mas diferente do caso acima o "dono" real é
claramente o lado das tropas (é o resto do ciclo de buff de arma —
`_clear_weapon_buff`/`_detach_weapon_effect_node` — que só troop_combat.gd
usa). Implementação real foi pra `troop_combat.gd`; ganhou um repasse de
1 linha em `troop_system.gd` (a fachada, ver `# ---- troop_combat.gd ----`)
só pra esse único uso externo — `tower_system.gd` agora chama
`game.troop_system._troop_has_weapon_effect(...)`.

**Furo novo (não estava na lista dos #1-9)**: `Callable(game, "_nome")` por
STRING (não `.bind()` direto num nome de função) também escapa do grep de
`nome(` — achei `Callable(game, "_ricochet_shield_at_enemy").bind(...)` em
`tower_system.gd` só relendo a função inteira, não por grep automático.
Virou `Callable(self, "_ricochet_shield_at_enemy")` depois da função migrar
pra dentro do próprio `tower_system.gd` (agora é método de si mesma).
→ **Regra pros próximos**: além de `nome(` e `nome\.bind\(`, procurar
também `Callable(game, "nome")` (aspas, sem parênteses depois do nome).

**Furo #8 confirmado de novo**: `var pos_a := game.troop_system._troop_world_
position(...)` e `var troop := game.troops[index]` pareciam seguros (o
primeiro parece "método com tipo conhecido", o segundo "só um subscript"),
mas os dois quebram pela mesma regra do furo #8 — `game.troop_system` e
`game.troops` são membros CUSTOM do match, `game` só é `Node2D` pro
compilador, então a cadeia inteira é `Variant` mesmo com `TroopSystem`/
`Array[Dictionary]` declarados no script real. 7 linhas assim (2 subscript,
2 chamada de troop_system, 3 chamada de `_troop_buff_entry`) ganharam tipo
explícito em `tower_system.gd`.

`arcane_feint_match.gd`: **2148 → 1798 linhas**. `tower_system.gd`: **~2076
→ 2283** (absorveu os 9 helpers de suporte). `troop_combat.gd`: **~795 →
917**. `troop_abilities.gd`: **~781 → 903**. `troop_system.gd` (fachada):
+5 linhas (o repasse de `_troop_has_weapon_effect`).

**Não testado no editor** (sem Godot CLI aqui) — auditoria só estática:
toda referência `game.X` resolvida contra símbolos reais do match, toda
chamada bare resolvida contra símbolos do arquivo de destino, `.bind`/
`Callable(game, "...")` conferidos, contagem de definição única por função
(nenhuma duplicada, nenhuma perdida), parênteses/colchetes/chaves balanceados
excluindo comentários/strings. Testar no editor: escudo do Bastião
(buff+ricochete), torre elite do Orc (arma grudada), Lich (Míssil Arcano +
Grimório, incluindo o altar aparecendo/sumindo), Gnoll de Pedra (Onda Gama +
pedregulho), X-Slash de combo, respingo do Zumbi, mordida do Fantasma, fogo
do Demônio.

---

# Refactor do arcane_feint_match.gd — notas pra continuar

## Furo #9 (achado no editor, depois do bloco Rituais): array cru
## atribuído a propriedade tipada via `game.`
`game.blue_path = []` deu erro em runtime ("Invalid assignment... value
of type 'Array'... base object Node2D") mesmo `blue_path` sendo
declarado `Array[Vector2i]` no match. Motivo: quando o `[]` (ou o
resultado de `.filter()`/`.map()`) é escrito solto, sem passar por uma
`var` com tipo explícito ANTES da atribuição, o array criado não carrega
a "etiqueta" de tipo (`Array[Vector2i]`, `Array[Dictionary]`) — só
carrega essa etiqueta quando o COMPILADOR sabe estaticamente o tipo alvo
no momento da criação (`var x: Array[Vector2i] = []` local funciona,
`game.blue_path = []` não, porque `game` só é `Node2D` pro compilador,
a atribuição vira `Object.set()` em runtime sem checagem de tipo em
tempo de compilação). `.filter()`/`.map()` têm o mesmo risco mesmo
partindo de um array já tipado.
→ **Correção aplicada**: `game.blue_path = []` virou uma `var` local
tipada (`var empty_path: Array[Vector2i] = []`) atribuída depois; os dois
`.filter()` (`cancel_marks`, `floating_alerts`) viraram
`var kept: Array[Dictionary] = []; kept.assign(original.filter(...));
game.algo = kept` (`Array.assign()` é o jeito oficial de forçar a
etiqueta de tipo num array que já existe).
→ **Regra pros próximos blocos**: nunca atribuir um array/dict LITERAL
ou resultado de `.filter()`/`.map()`/`.duplicate()` direto numa
propriedade `game.<nome>` sem antes passar por uma `var` local com o
tipo explícito igual ao da propriedade. Parâmetro de função com tipo já
declarado na assinatura é seguro (o Godot converte na chamada), não
precisa desse cuidado.


O jogo inteiro roda de um arquivo só: `scripts/arcane_feint_match.gd`
(~5500 linhas: economia, torres, tropas, combate, IA, desenho). Objetivo:
ir tirando pedaço por pedaço pra arquivos menores, SEM mudar comportamento
— só mover código de lugar.

## Como as tropas funcionam hoje (importante pra qualquer refactor futuro)
Tropas NÃO são um script por tropa. Elas são um `Dictionary` dentro de um
`Array` só (`troops: Array[Dictionary]`), com toda a lógica de combate
(HP, ataque, buffs, movimento) manipulada por funções genéricas do match
inteiro. As cenas tipo `OrcHunter.tscn` são só o CORPO VISUAL (sprite),
sem lógica nenhuma.

Transformar isso em "um script por tropa" é trocar a arquitetura inteira
do combate (de array-de-dados pra objeto-com-script) — projeto grande,
não é só mover código, precisa de plano próprio e testar no editor a
cada passo.

## Feito (2026-08-21)
- **Bug consertado**: toda tropa "à distância" (ranged) atirava o MESMO
  projétil (cajado do Beholder, `Beholder.gd` → `projectile_scene`),
  mesmo o goblin (orc_hunter) que devia atirar lança. Criado
  `TROOP_PROJECTILE_SCENES` (dict tipo → cena de projétil) +
  `_troop_projectile_scene()`; sem entrada no dict, cai no cajado de
  sempre (nada mudou pras outras tropas).
- **Módulo extraído #1**: `scripts/data/troop_registry.gd` — só DADO puro
  (`TROOP_TYPES`, `TROOP_PROJECTILE_SCENES`). `arcane_feint_match.gd`
  agora só tem 3 linhas re-exportando os mesmos nomes
  (`const TROOP_TYPES := TroopRegistry.TROOP_TYPES`), então nenhum outro
  lugar do arquivo precisou mudar.
- **Módulo extraído #2**: `scripts/data/troop_art.gd` — texturas de avatar
  de herói (`ORC_IDLE/WALK/ATTACK/DEATH`, `VAMPIRE_*`, `SKELETON_*`,
  `BEHOLDER_*`, `SWORDSMAN_*`, `NATUREZA_*`, `INFERNAL_*`, `SLIME_*`,
  `REINO_HUMANO_*`) + cenas de corpo de tropa (`BEHOLDER_CONFIG_SCENE`,
  `ESQUELETO_SCENE`, `ESPADACHIM_SCENE`, `TROOP_BODY_SCENES`,
  `TROOP_TYPE_BODY_SCENES`). Mesmo truque: `arcane_feint_match.gd` só
  re-exporta (`const ORC_IDLE := TroopArt.ORC_IDLE` etc.), nada mais mudou.
  `arcane_feint_match.gd` caiu de 5507 pra 5456 linhas com isso (os dois
  módulos junto tiraram bem mais que isso do arquivo original, já que
  agora tem código novo — spear/audio/game-over — também somado).

- **Módulo extraído #3**: `scripts/data/tower_stats.gd` — todas as tabelas
  de stats de torre (`TOWER_LEVEL_STATS`, `TOWER_SUPPORT_STATS`,
  `TOWER_ARCHETYPE_STATS`, `TOWER_SHOOTER_PAIRS`, `TOWER_STAGGER_*`,
  `TOWER_FOOTPRINTS`, `TOWER_SINGLE_CELL_AT_LEVEL_1`) + as 4 habilidades
  do Vampiro (`VAMPIRE_GRAVE_STATS`, `VAMPIRE_MIST_*`,
  `VAMPIRE_RANGED_STATS`, `INFERNAL_SPECIAL_*`) + a Caverna do Orc
  (`ORC_CAVE_*`). Mesmo truque de sempre: só re-exportação, nenhum outro
  ponto do arquivo mudou (27 outras referências a essas tabelas
  continuam intactas). `arcane_feint_match.gd` caiu pra 5284 linhas.

- **Módulo extraído #4**: `scripts/data/taunts.gd` — `BLUFF_CANCEL_TAUNTS`
  e `BLUFF_SURVIVED_TAUNTS` (texto puro). `arcane_feint_match.gd` caiu
  pra 5268 linhas.

- **Módulo extraído #5**: `scripts/data/visual_theme.gd` — cor de time
  (`BLUE/RED/GOLD/NEUTRAL`) + `BUFF_ICON_TEXTURES`. `arcane_feint_match.gd`
  caiu pra 5251 linhas.

- **Módulo extraído #6**: `scripts/data/tower_scenes.gd` — cena de torre
  por herói/arquétipo (`TOWER_SCENES`) + geometria fixa
  (`TOWER_ROW_TROOP_SLOT`, `TOWER_SLOT_LANE`, `TOWER_SLOT_LABELS`,
  `NEUTRAL_TOWER_CELL`, etc.).
- **Módulo extraído #7**: `scripts/data/impact_frames.gd` —
  `HERO_ATTACK_IMPACT_FRAMES` + `TROOP_ATTACK_IMPACT_FRAMES` (frame de
  sprite em que o golpe acerta de verdade).
- **Módulo extraído #8**: `scripts/data/hero_avatar_art.gd` —
  `SWORDSMAN_ART_TYPES` + `HERO_AVATAR_ART` (tabela de avatar dos 4
  heróis novos). Esse referencia `troop_art.gd` internamente (pra pegar
  as texturas `TroopArt.NATUREZA_IDLE` etc.) — primeiro módulo que
  depende de outro módulo, não só do arquivo grande.
- `arcane_feint_match.gd` caiu pra **5140 linhas** (era 5507 no início —
  8 módulos extraídos, ~370 linhas líquidas a menos mesmo com código novo
  somado no meio do caminho).

## Candidatos pro próximo módulo
Acabou o "dado puro fácil" isolado de verdade. O que sobra agora no
arquivo grande está mais misturado com lógica/timing ao redor (ex.:
`COIN_TEXTURE` fica colado com `CANCEL_COIN_COUNT/GRAVITY`, que são regra
de jogo, não visual "trocável" — separar fragmentaria a config de uma
mesma feature em 2 arquivos, sem ganho real). Daqui pra frente, ou:

1. **Extrair item por item** o que ainda sobrar solto (baixo ganho, baixo
   risco) — ok fazer, mas rendimento decrescente.
2. **DEPOIS disso, o que importa de verdade**: funções de desenho
   (`_draw_character_frame` e
   afins) e a lógica de combate de tropa (`_troops_fight`,
   `_move_troops`) — aqui sim começa a esbarrar na arquitetura de
   Dictionary-em-array. Não mexer sem plano escrito e aprovado antes.

## Regra pra qualquer sessão que continuar isso
- Sempre mover **dado primeiro**, função depois.
- Cada módulo extraído: criar arquivo novo em `scripts/data/`, o arquivo
  grande vira `const NOME := preload(...)` + `const X := NOME.X` — nunca
  editar os locais que já USAM `X` (economiza tempo e risco).
- Depois de cada módulo, rodar (no editor, manualmente — não tem Godot
  CLI neste ambiente) e conferir que o jogo ainda abre.

---

# PLANO do refactor de lógica — AINDA NÃO APROVADO, NÃO EXECUTAR sem OK

Isto é só o rascunho do plano (2026-08-21), pedido pelo usuário. NENHUM
código foi tocado por causa dele. Antes de qualquer passo daqui, o
usuário lê e diz "pode" ou "não, é assim que eu quero" — só depois disso
alguma sessão começa a mexer.

## Por que isso é diferente dos módulos de dado
Os 8 módulos já extraídos foram só "mover uma tabela pra outro arquivo,
sem tocar em quem lê". A partir daqui, mexer significa **mudar como o
combate funciona por dentro** — hoje é isto:

```
troops: Array[Dictionary]
```

Cada tropa é um `Dictionary` solto num `Array` só. Não existe "objeto
tropa" — HP, ataque, buffs, tudo é lido/escrito direto no dict por
~40 funções espalhadas em `arcane_feint_match.gd` (`_troops_fight`,
`_move_troops`, `_damage_group`, `_apply_status`, `_form_combat_groups`,
`_update_troop_visual_node`, etc.). As cenas (`OrcHunter.tscn` e as
outras) só existem pro VISUAL — um `Node2D` que segue a posição que o
Dictionary manda, sem saber de HP nem de regra nenhuma.

Isso é uma escolha de arquitetura deliberada de quem escreveu (eu, em
sessões passadas), não um acidente — dá pra simular centenas de tropas
sem o custo de ter um `Node` de verdade por unidade. Trocar isso tem
custo real de risco, não é só "organizar melhor".

## Duas profundidades possíveis — escolher UMA antes de começar

### Profundidade A — "comportamento por tipo", sem trocar o array
Continua tudo em `Dictionary`/`Array` (rápido, testado, funciona). O que
muda: em vez de `if hero == "vampire": ...` e `stats.get("lifesteal")`
espalhados pelas funções de combate, cada tropa "especial" (Vampiro,
Beholder, e futuramente as outras) ganha um script pequeno em
`scripts/troops/` (ex.: `vampire_hunter.gd`, `orc_hunter.gd`) que só
expõe funções tipo `on_ranged_attack(troop, target)`,
`get_projectile_scene(level)` — e o match script passa a CHAMAR essas
funções em vez de ter o `if` embutido.

- **Risco**: médio. Cada hook é pequeno e testável um de cada vez (dá pra
  fazer um tipo, testar no editor, seguir pro próximo — não precisa migrar
  tudo de uma vez).
- **Onde mexe**: `_fire_beholder_projectiles` (já teria um exemplo pronto,
  ver `_troop_projectile_scene` que criei hoje — é o EMBRIÃO desse
  padrão), `_apply_lifesteal`, `_troop_attack` (ainda não existe como
  função separada — dano de tropa hoje mora dentro de `_troops_fight`).
- **Ganho real**: sim — é literalmente "um script por comportamento de
  tropa", só que sem trocar como a tropa é guardada na memória.

### Profundidade B — trocar `Array[Dictionary]` por `Array[Node2D]` de verdade
Cada tropa vira um `Node` de verdade (`class_name TroopUnit extends
Node2D`), com HP/buffs/attack_clock como variável do próprio nó, script
próprio por tipo herdando de `TroopUnit`. É o que "um script por tropa"
significa ao pé da letra.

- **Risco**: ALTO. Toca praticamente toda função de combate/movimento/
  desenho (~40 funções). Precisa reescrever como grupos se formam/somam
  (hoje é só `members: Array[int]` dentro do dict), como morte remove da
  lista (`queue_free()` em vez de tirar do Array), como visual sincroniza
  (hoje já são nós à parte, mas o ESTADO vive fora deles).
- **Só fazer isso com Godot aberto testando A CADA SUB-PASSO** — nunca às
  cegas como hoje (sem CLI pra compilar). Se a sessão que fizer isso não
  tiver acesso ao editor rodando junto, NÃO faz.
- Sub-passos, na ordem (parar e testar entre cada um):
  1. Criar `TroopUnit` com os MESMOS campos do dict de hoje, mas ainda
     SEM ninguém usar — só a classe existindo, cena de teste isolada.
  2. Trocar `_make_troop` pra devolver um `TroopUnit` em vez de
     Dictionary, MANTENDO os outros lugares aceitando os dois formatos
     (compatibilidade temporária) — ninguém quebra ainda.
  3. Migrar leitura (funções que só LEEM campo, tipo `_group_count`,
     `_troop_world_position`) pra aceitar `TroopUnit`.
  4. Migrar escrita/mutação (`_damage_group`, `_apply_status`,
     `_move_troops`) uma função por vez.
  5. Só no fim, trocar `troops: Array[Dictionary]` pra
     `troops: Array[TroopUnit]` de vez e apagar o caminho antigo.

## Recomendação
Começar pela **Profundidade A** (comportamento por tipo, sem trocar o
array) — dá o "script por tropa" que o usuário pediu de verdade (código
específico de cada tipo, não mais `if` genérico), com risco muito menor,
e sem precisar do editor aberto o tempo todo pra não quebrar. A
Profundidade B fica anotada aqui pro dia que fizer sentido, mas só com
Godot rodando ao vivo durante a sessão inteira.

## 2026-08-21 (tarde) — os "4 grandes" combinados
Usuário pediu pra ir mais rápido: os 3 maiores blocos por assunto do
arquivo (medidos por soma de linhas de função) mais o de Desenho, que já
tinha sido escolhido antes:

| Bloco | Linhas (na hora da medição) | Funções |
|---|---|---|
| Torres (`_tower_*`, `_vampire_*`, `_orc_cave_*`) | 1077 | 54 |
| Rituais/ordens (construir, interromper, blefar, capturar, profanar, disputa) | 714 | 39 |
| Tropas/combate (`_troop_*`, `_move_troops`, `_troops_fight`, dano, buff) | 693 | 41 |
| Desenho (`_draw_*`) | 691 (na verdade ~800 contando os auxiliares só-de-desenho) | 26+ |

### Bloco 1/4 — Desenho: FEITO
`scripts/rendering/match_renderer.gd` (`class_name MatchRenderer extends
RefCounted`) — 36 funções migradas (todo `_draw_*` que só EMITE comando
de desenho, mais os auxiliares que só servem pra eles: `_character_
texture`, `_animation_loops`, `_direction_row`, `_icon_count_width`,
`_hero_windup`, `_cancel_windup_progress`, `_widest_status_counter`,
`_troop_status_anchor`, `_hero_attack_impact_frame`, `_draw_outlined_
text`, `_draw_icon_count`).

**O que NÃO migrou** (fica em `arcane_feint_match.gd`, mesmo tendo nome
parecido): `_sync_troop_visuals`, `_update_troop_visual_node`, `_free_
troop_visual`, `_set_troops`, `_visible_group_member_count`, `_visible_
group_member_offsets`, `_troop_member_frame`, `_should_flip_side_
sprite`, `_animation_frame_count`, `_animation_duration`, `_facing_
from_vector`, `_group_formation_offset`, `_project_progress_ratio`,
`_project_cast_label`, `_mouse_is_over_ui`, `_is_valid_target_for_
selected_action`, `_short_team_state` — todas essas MUTAM estado de
verdade (nó de cena, `troops[]`) ou são usadas por código de FORA da
cadeia de desenho (input/clique), então ficam.

**Como o "encaixe" funciona** (importante pra continuar isto): Godot só
deixa emitir `draw_rect`/`draw_arc`/etc. dentro do `_draw()` do PRÓPRIO
`CanvasItem` — um `RefCounted` não tem esses métodos. Por isso o
renderer guarda `var game: Node2D` (referência de volta pra partida) e
toda chamada de desenho vira `game.draw_x(...)` em vez de `draw_x(...)`
— o comando ainda cai no MESMO canvas, na MESMA ordem de sempre (a
camada visual não mudou nada). Funções que chamam OUTRA função de
desenho que também migrou continuam bare (`_draw_core(...)`, sem
`game.`) — são vizinhas na mesma classe agora.

O rebuild foi feito com um script Python (não editor por editor manual)
que: (1) extraiu as 36 funções por nome, (2) prefixou com `game.` toda
palavra que é var/const/func do `arcane_feint_match.gd` (menos as 36 que
migraram juntas) mais os métodos `draw_*`/`get_global_mouse_position` do
Godot, (3) conferiu que sobrou ZERO referência sem prefixo fora de
comentário. Isso reduz bastante o risco de "esquecer uma referência" que
uma edição manual teria, mas ainda não foi RODADO no editor — testar
essa leva com atenção redobrada, é a maior mudança de uma vez até agora.

`arcane_feint_match.gd`: **5163 → 4377 linhas** só com este bloco.

### O que DEU ERRADO na primeira tentativa do bloco 1 (ler antes de fazer os outros 3!)
O script extraía cada função como "da linha do `func` até a linha do
PRÓXIMO `func`". Isso tem dois furos que quebraram o build:

1. **`const`/`var` que moram ENTRE funções vão junto no chunk.** O
   arquivo tinha `const HeroAvatarArt`, `const SWORDSMAN_ART_TYPES` e
   `const HERO_AVATAR_ART` soltos no meio das funções de desenho (culpa
   dos meus próprios refactors de dado anteriores, que enfiaram a
   re-exportação onde a tabela estava). Resultado: uns foram parar no
   renderer virando `const game.HERO_AVATAR_ART := ...` (erro de parse,
   `const` não aceita nome qualificado), outros sumiram de vez.
   → **Correção aplicada:** os três subiram pra seção de consts do TOPO
   do `arcane_feint_match.gd`. **Antes do próximo bloco, conferir se
   sobrou `const`/`var` solto no meio das funções que vão migrar.**

2. **Função esquecida na lista some sem avisar.** Eu montei duas listas
   (MOVING e STAY) e escrevi o arquivo novo só com essas duas. Como
   `_troop_is_attacking` não entrou em nenhuma, foi silenciosamente
   descartada. → **Correção aplicada:** ela voltou pro match (é usada
   por `_update_troop_visual_node`, que não é desenho).
   → **Regra pros próximos:** conferir `len(MOVING) + len(STAY) ==
   total de funções na faixa` ANTES de escrever o arquivo.

3. **`:=` (inferência) não sobrevive à travessia pro `game.`.** Como
   `var game: Node2D` e `Node2D` não conhece os membros da partida, todo
   `game.X`/`game.f()` é `Variant` pro compilador — e `var y := <Variant>`
   é erro ("Cannot infer the type of ... because the value doesn't have a
   set type"). Deu 59 erros de uma vez.
   → **Correção aplicada:** as 59 viraram tipo explícito
   (`var pos: Vector2 = game._cell_to_pos(cell)`), conferindo o tipo
   contra a assinatura real de cada função no match.
   → **Não é toda linha com `game.`:** se a expressão está dentro de um
   construtor/função já tipada (`Color(...)`, `int(...)`, `clampf(...)`,
   `font.get_string_size(...)`, `"%s" % ...`), o tipo vem de fora e o
   `:=` continua válido — foram 22 casos assim, todos aceitos pelo Godot.
   Só precisa anotar quando a expressão é *diretamente* `game.algo`.
   → **Alternativa considerada e descartada:** dar `class_name` ao match
   e tipar `var game: ArcaneFeintMatch` resolveria os 59 de uma vez e
   ainda melhoraria a checagem — mas cria referência cíclica entre as
   duas classes globais (match usa `MatchRenderer`, renderer usaria
   `ArcaneFeintMatch`), que o Godot pode recusar. Sem CLI pra testar
   aqui, não vale a aposta; a anotação explícita é garantida.

4. **Métodos de `Node`/`CanvasItem` chamados bare também quebram — e não
   dão erro de "tipo", dão "Function X() not found in base self".**
   `add_child()`, `create_tween()` (e por extensão qualquer outro:
   `get_tree()`, `emit_signal()`, `get_child()`...) só existem porque o
   script ORIGINAL era `self` = o Node2D da partida. Numa classe
   `RefCounted` à parte, `self` não tem esses métodos — viraram
   `game.add_child(...)`/`game.create_tween(...)`. Bônus: como
   `create_tween()` tem retorno DECLARADO (`Tween`) na API do Godot,
   virar `game.create_tween()` também resolve de graça o erro de
   inferência de tipo da linha (`Node2D.create_tween()` tem tipo
   conhecido, diferente de `game.MINHA_CONST_CUSTOM`).
   → **Regra pros próximos blocos:** procurar por
   `add_child(\|create_tween(\|get_tree(\|emit_signal(\|queue_redraw(\|
   get_viewport(\|get_child(\|get_children(\|find_child(` sem prefixo
   ANTES de considerar terminado — Torres e Rituais também instanciam
   projétil/efeito (`add_child`) e tocam tween de animação
   (`create_tween`), vão bater nisso igual.

5. **`:=` com `game.` no MEIO da expressão (não só no início) também
   quebra.** Minha primeira varredura só pegava `var X := game.algo`
   (game. logo depois do `:=`); passou batido `float(a) * game.B`,
   `(a - game.B) / game.C`, `a in game.B or c in game.D` — o operador
   binário fora de qualquer wrapper tipado propaga Variant pro resultado
   inteiro. → **Regra:** pra CADA linha `var X := <expr com game. em
   qualquer lugar>`, perguntar "a função/construtor MAIS DE FORA da
   expressão tem tipo de retorno conhecido?" — se sim (`maxf(...)`,
   `Color(...)`, `Vector2(...)`, `clampf(...)`), tá seguro mesmo com
   `game.` lá dentro; se o de fora é um operador (`+ - * / or and in`),
   precisa anotar tipo explícito.

6. **Mover uma função do bloco N pode quebrar o bloco N-1 que já tinha
   ido embora antes.** O `MatchRenderer` (bloco 1) chamava
   `game._troop_render_alias(...)`, `game._group_count(...)` etc. — na
   hora certo, porque essas funções ainda estavam em
   `arcane_feint_match.gd`. Quando o bloco 2 (Tropas) tirou elas de lá,
   essas chamadas do renderer ficaram órfãs: `_troop_render_alias` não
   existe mais em `arcane_feint_match.gd`, só em `TroopSystem` agora.
   Erro:
   `Invalid call. Nonexistent function '_troop_render_alias' in base
   'Node2D (arcane_feint_match.gd)'` — só aparece ao RODAR (chamada em
   runtime via `game.foo()`), o parser não pega isso de antemão.
   → **Correção aplicada:** toda chamada `game.<nome>` dentro de um
   delegate já existente (`MatchRenderer`) cujo `<nome>` migrou pra OUTRO
   delegate (`TroopSystem`) virou `game.troop_system.<nome>`.
   → **Regra pros próximos blocos:** depois de mover Rituais/Torres,
   conferir os delegates JÁ CRIADOS (`MatchRenderer`, `TroopSystem`) —
   `grep "\bgame\.NOME(" nos_outros_delegates.gd` pra cada nome que
   acabou de migrar — e trocar por `game.<delegate_novo>.<nome>` onde
   precisar. Esse furo é o único dos seis que o Godot só denuncia rodando
   o jogo até bater naquele código (não abre o arquivo e já falha), então
   é fácil um pedaço menos usado (uma habilidade rara, um evento raro)
   escapar da auditoria estática e só aparecer depois, ao vivo.

**Auditoria que pega os seis furos** (rodar SEMPRE depois de mover, e
antes de dizer que acabou):
- todo `game.X` no novo arquivo existe como func/var/const no match?
- toda `_func(` local no novo arquivo está definida nele?
- toda `_func(` chamada no match está definida no match?
- sobrou linha top-level no novo arquivo que não seja
  `func`/`var`/`const`/comentário/`extends`/`class_name`?
- `git show HEAD:<arquivo> | grep '^func '` vs a união dos dois arquivos
  agora → nenhuma função sumiu?
- sobrou `var X := <expr>` onde `<expr>` começa direto em `game.` (sem
  construtor tipado por fora)? → tem que virar `var X: Tipo = <expr>`.
- sobrou `var X := <expr>` onde `game.` aparece no MEIO (operador
  binário fora de função tipada)? → mesma correção.
- sobrou `add_child(\|create_tween(\|get_tree(\|emit_signal(\|
  queue_redraw(\|get_viewport(\|get_child(\|get_children(\|find_child(`
  chamado sem `game.` na frente?
- **todo `game.NOME(` nos delegates JÁ EXISTENTES ainda aponta pro nome
  certo?** — se `NOME` migrou pra outro delegate neste bloco, vira
  `game.<delegate>.NOME(`.

### Bloco 2/4 — Tropas/combate: FEITO
`scripts/troops/troop_system.gd` (`class_name TroopSystem extends
RefCounted`) — 58 funções migradas (~980 linhas): mover, brigar, dano,
status/buff, nascer/morrer, fundir grupo, e a sincronia do nó visual REAL
(`_sync_troop_visuals`/`_update_troop_visual_node` — diferente do
`MatchRenderer`: aqui MUTA nó de cena de verdade, não só emite `draw_*`).

**Diferença importante em relação ao bloco 1 (Desenho):** desenho era
100% auto-contido (zero chamador externo). Tropas NÃO é — 16 das 58
funções são chamadas também de dentro das funções de TORRE, que ainda
não migraram (`_tower_fire_once`, `_vampire_ranged_fire`,
`_ricochet_shield_at_enemy` etc.) e de `_process`. Essas 60 chamadas
externas (linhas fora do bloco que chamavam a função direto) viraram
`troop_system.<nome>(...)` — feito com o mesmo script Python, achando
cada chamada pelo nome e conferindo que o "dono" da linha (a função que a
contém) não é uma das 58 que migraram.

Isso quer dizer que **o bloco de Torres, quando migrar, vai chamar
`troop_system.` o tempo todo** — normal, é o preço de duas partes do
jogo que interagem de verdade (torre causa dano em tropa).

Auditoria completa (as 3 armadilhas do bloco 1 + comparação com HEAD)
rodada e limpa antes de entregar — 15 linhas precisaram de tipo
explícito (`Dictionary` pra `game.troops[i]`, `float` pra cálculo de
tempo/velocidade, `Node` pro `.instantiate()`).

`arcane_feint_match.gd`: **4377 → 3463 linhas** só com este bloco (total
desde o início: 5507 → 3463).

### Bloco 4/4 — Torres: FEITO (2026-08-21, fora de ordem — usuário pediu
pra começar pelo maior bloco antes do 3/4 Rituais)
`scripts/towers/tower_system.gd` (`class_name TowerSystem extends
RefCounted`) — 58 funções migradas (`_tower_*`, `_vampire_*`,
`_orc_cave_*`; os 6 helpers de suporte/escudo — `_ricochet_shield_at_enemy`,
`_pick_round_robin_ally`, `_apply_armor_buff`, `_apply_weapon_buff`,
`_fire_shield_projectile`, `_spawn_shield_impact_effect` — **ficaram** no
match, só são chamados via `game.` de dentro de `_tower_support_fire`,
não têm "tower"/"vampire"/"orc_cave" no nome então não entraram no lote).

`arcane_feint_match.gd`: **3463 → 2305 linhas**. 48 chamadas externas
(de dentro de funções que NÃO migraram) viraram `tower_system.<nome>(...)`.

Feito com script Python (mesma técnica do bloco 1): parse de todas as
1161 funções do arquivo por posição real (comentário de doc-block anexado
à função de BAIXO, não à de cima — furo novo que os blocos 1/2 não
tinham documentado, resolvido comparando linha em branco + bloco `##`
contíguo antes do próximo `func`), substituição por tabela de símbolos
(não regex ingênuo): todo identificador bare que bate com função/var/
const do match vira `game.<nome>`, que bate com função de `troop_system.gd`
vira `game.troop_system.<nome>`, nomes-irmãos (as outras 57 funções de
torre) ficam bare.

**Furo extra encontrado (não estava na lista dos 6 do bloco 1)**: dois
outros delegates já existentes (`match_renderer.gd`, `troop_system.gd`)
chamavam funções de torre via `game.<nome>` — 10 pontos no renderer, 4 no
troop_system. Isso é exatamente o furo #6 já documentado ("mover bloco N
quebra bloco N-1"), só que desta vez em DOIS arquivos diferentes ao
mesmo tempo. Corrigido: viraram `game.tower_system.<nome>`.

**`:=` que precisou de tipo explícito** (furo #3/#5): 6 casos — 4
subscript em `Array[Dictionary]` (`game.troops[i]`, `game.pending_
tower_shots[i]` → `Dictionary`), 1 `game.create_tween()` → `Tween`
(x2 chamadas), 1 ternário cujos ramos eram todos `Dictionary`, 1
subtração vetorial (`Vector2 - Vector2*float`), 2 casos de operador
binário fora de wrapper tipado com uma constante `game.CONST` crua no
meio (`-game.X if ... else game.X`, `float(a) * game.X`) — mesmo padrão
do bloco 1, mas com consts em vez de funções.

**Métodos de `Node2D` chamados bare que não estavam na lista do bloco 1**:
`get_viewport_rect()`, `get_global_transform_with_canvas()`,
`get_node_or_null()`, `get_global_mouse_position()` — viraram
`game.<nome>()`. Diferença dos outros (`add_child`, `create_tween`): como
`game: Node2D` É de fato tipado `Node2D`, esses métodos JÁ são conhecidos
estaticamente pelo compilador via `game.<nome>()` sem precisar anotar
tipo na variável — só precisavam do prefixo `game.`, nada mais.

Auditoria completa rodada (todo `game.X` existe? toda chamada a
`troop_system.gd`/`match_renderer.gd` bate com função real? nenhum nome-
irmão ficou com `game.` na frente por engano? balanceamento de
parênteses/colchetes/chaves nos dois arquivos? diff do conjunto de
funções contra o arquivo original — 103 (ficaram) + 58 (migraram) = 161,
bate exato) — tudo limpo, MAS FALTOU UM CASO (ver furo #7 abaixo), achado
só ao abrir o editor.

### Furo #7 (achado depois de entregar, ver acima): `.bind()` sem parênteses
A auditoria dos 6 furos do bloco 1 só procura chamada direta
(`nome_da_funcao(`). Não pega **referência de função como valor**
(`Callable`) — o padrão `algo.pressed.connect(_nome_da_funcao.bind(x))`,
usado pra conectar sinal com argumento extra. `_start_tower_build.bind(slot)`
em `arcane_feint_match.gd` (linha do wiring dos 4 botões de arquétipo no
dock direito) ficou bare depois que `_start_tower_build` migrou pra
`tower_system.gd` — Godot só acusa em RUNTIME ("Identifier not declared
in the current scope"), não abre o arquivo e já falha (igual o furo #6).
→ **Correção aplicada**: virou `tower_system._start_tower_build.bind(slot)`.
→ **Regra pros próximos blocos**: a auditoria de "toda chamada bare bate
com símbolo certo" precisa rodar DUAS varreduras — `nome(` (chamada
direta) E `nome\.bind\(` / `connect(nome)` (referência de função como
Callable, sem parênteses logo depois do nome). Rodar
`grep -n "NOME\.bind(" no arquivo que ficou pra trás` pra cada função que
migrou, além do grep de chamada direta.

### Furo #8 (achado no editor, depois do #7): regra de `:=`+`game.` estava
incompleta
A regra do bloco 1 ("se o de fora é constructor/função tipada, seguro; se
é operador, precisa anotar") tinha um buraco: **método NATIVO do Godot
acessado via `game.` (ex.: `game.get_global_transform_with_canvas()`,
`game.get_viewport_rect()`) TAMBÉM é tipado de verdade**, porque faz parte
da API real de `Node2D` (a classe declarada de `game`) — o compilador
enxerga sem precisar do script. Já uma função/var CUSTOMIZADA do match
(`game._cell_to_pos(...)`, `game.tower_menu`, `game.troop_system`) nunca é
enxergada, mesmo com parênteses, porque não faz parte da API de `Node2D`
— sempre volta `Variant`, custom ou não.

Isso só quebra quando esse `Variant` participa DIRETO de um operador fora
de qualquer chamada (`transform_nativo() * game._funcao_custom(...)`,
`viewport.x - game.VAR_CUSTOM.x`, ternário com um ramo `game._funcao_
custom(...)` cru e o outro concreto). Como ARGUMENTO de outra chamada
(`origin.distance_to(game.troop_system._algo(...))`) não quebra nunca —
argumento aceita Variant liso, o problema é só quando é OPERANDO de
operador (`+ - * / % and or in` ou ramo de ternário) que fica de fora de
todo parêntese.
→ **Correção aplicada**: 5 linhas em `tower_system.gd` (transform*posição,
2x subtração de tamanho de menu, 1 ternário de spawn_pos) ganharam tipo
explícito.
→ **Regra pros próximos blocos**: pra cada `var X := <expr com game. em
qualquer lugar>`, perguntar não só "o de fora é função tipada?" mas
também "aquele `game.ALGO` específico é um método NATIVO do Node2D (typed
mesmo sem script) ou um membro CUSTOM do match (sempre Variant)?" — se for
custom E estiver direto num operador/ramo de ternário (não dentro dos
parênteses de outra chamada como argumento), precisa anotar.

**Não testado no editor além disso** (sem Godot CLI nesta sessão) — abrir
o projeto e rodar uma partida antes de confiar nisso de vez, com atenção
especial pra construção/upgrade de torre, ataque de torre normal, as 4
habilidades do Vampiro e a Caverna do Orc.

### Bloco 3/4 — Rituais/ordens: FEITO (2026-08-21) — os 4 blocos combinados
estão completos
`scripts/rituals/ritual_system.gd` (`class_name RitualSystem extends
RefCounted`) — 53 funções: caminhada do herói até o alvo, começar/pausar/
retomar/completar/interromper projeto (torre, upgrade, captura,
profanação, feint), disputa de captura, congelamento dramático do
INTERROMPER, escolha de ordem da IA. Diferente de Torres (nomes com
prefixo `_tower_`/`_vampire_`/`_orc_cave_` óbvio), aqui os nomes eram
soltos (`_begin_order`, `_advance_projects`, `_project`, etc.) — a
seleção foi por LEITURA/julgamento, não por grep de prefixo. Ficaram de
fora por serem geometria/utilidade genérica usada por OUTROS delegates
também (não só rituais): `_hero_cell`, `_nearest_lane`,
`_manhattan_path`, `_cell_to_pos` etc. — confirmado via grep que
`tower_system.gd`/`match_renderer.gd` já chamavam essas via `game.`, sinal
de que são utilidade compartilhada, não domínio de um bloco só.

`arcane_feint_match.gd`: **2305 → 1517 linhas** (total desde o início:
5507 → 1517, um bloco de "orquestração de partida" só: `_ready`,
`_process`, `_start_beat`, `_unhandled_input`, `_make_ui`, geometria/
utilidade compartilhada, tela de fim de jogo).

Desta vez a auditoria já rodou com os furos #7 e #8 desde o início (não
precisou de correção pós-entrega): checagem de `.bind(`/`connect(` além
de chamada direta, e checagem de `:=`+`game.` custom em operador/ternário
sem wrapper tipado. Achou e corrigiu de saída: 15 casos de tipo explícito
faltando (a maioria ternário de par azul/vermelho — `blue_X if team ==
"blue" else red_X` — que é padrão comum neste bloco por causa da simetria
de time) e 12 pontos de furo #6 (dois delegates JÁ existentes,
`match_renderer.gd` e `tower_system.gd`, chamavam função de ritual via
`game.` direto — viraram `game.ritual_system.`).

**Não testado no editor ainda.** Testar: qualquer ordem (construir,
evoluir, capturar, profanar, feint, interromper), a disputa de captura
(2 heróis mirando a mesma torre), e o congelamento dramático do
interromper (câmera lenta + estilhaço da barra + moedas).

## Os 4 blocos combinados — resumo final
Desenho (`match_renderer.gd`) → Tropas/combate (`troop_system.gd`) →
Torres (`tower_system.gd`) → Rituais/ordens (`ritual_system.gd`).
`arcane_feint_match.gd` foi de ~5500 linhas pra ~1500 — o que sobrou é
orquestração (loop de partida, UI, input, geometria/utilidade
compartilhada entre os 4 delegates). Os 8 módulos de dado puro
(`scripts/data/`) continuam à parte, extraídos antes disso tudo.

Pendências que sobraram registradas ao longo do processo, nenhuma
resolvida ainda:
- Nada testado no editor de ponta a ponta desde o bloco 1 — recomendo
  uma sessão só de "abrir o Godot e jogar uma partida inteira" antes de
  seguir extraindo mais coisa.
- A Profundidade B (tropa virar `Node` de verdade em vez de
  `Dictionary`) continua só como plano escrito, não aprovada.

## Feito (2026-08-21, Profundidade A escolhida pelo usuário)
- **Base do padrão**: `scripts/troops/troop_behavior.gd`
  (`class_name TroopBehavior extends RefCounted`) — métodos "virtuais"
  que devolvem `null`/vazio por padrão. Tropa sem script próprio nunca
  precisa saber que isso existe.
- **Primeiro caso migrado**: `scripts/troops/orc_hunter_behavior.gd`
  (`extends TroopBehavior`) — sobrescreve `get_projectile_scene()` pra
  devolver a lança. Era uma entrada solta em
  `TROOP_PROJECTILE_SCENES` (dict genérico que eu tinha criado antes
  disso decidirmos o refactor); virou script de verdade e a entrada
  antiga foi REMOVIDA (uma fonte de verdade só, não duas).
- **Registro**: `scripts/data/troop_behaviors.gd` — dict tipo -> script
  (`preload`, não instância — instância nasce sob demanda e fica
  cacheada, ver `_troop_behavior()`). Adicionar tropa nova ao padrão é
  criar o script + somar 1 linha aqui; `arcane_feint_match.gd` não muda.
- `arcane_feint_match.gd`: `_troop_projectile_scene()` agora pergunta pro
  script de comportamento da tropa primeiro (`_troop_behavior()`), e só
  cai no cajado do Beholder se a tropa não tiver script ou o script não
  tiver opinião sobre projétil. `_fire_beholder_projectiles` (quem chama)
  não mudou nada.
- Próxima tropa/torre que precisar de comportamento próprio (som de
  ataque específico, efeito ao acertar, etc.) usa o MESMO padrão: script
  em `scripts/troops/`, método novo em `TroopBehavior` com fallback
  `null`/neutro, 1 linha em `troop_behaviors.gd`.

## 2026-08-31 — variantes A/B de torre saíram pro seu próprio arquivo

`tower_system.gd` tinha passado de 3000 linhas; a lógica das variantes
MURALHA/PÓLVORA (feita em 2026-08-30) estava empilhada nele + uma função em
`troop_movement.gd`. Movido pra `scripts/towers/tower_variants.gd`
(`class_name TowerVariants extends RefCounted`), mesmo padrão de
`tower_support.gd`: `var game` / `var core`, instanciado em
`TowerSystem._init` como `variants = TowerVariants.new(match_node, self)`.

Movido:
- de `tower_system.gd`: `_open_tower_variant_flyout`,
  `_close_tower_variant_flyout`, `_tower_variant_key`,
  `_tower_variant_stats`, `_other_variant_key`, `_variant_label`. Os 6
  viraram repasse de 1 linha (`return variants._nome(...)`) — todo chamador
  de fora (`arcane_feint_match.gd`, `match_renderer.gd`, `MatchUI.gd`) e de
  dentro continua usando o nome de sempre.
- de `troop_movement.gd`: `_apply_variant_mods`. É pura (só escreve no
  dicionário da tropa, não toca `game`/`core`), então virou `static func`
  em `TowerVariants`. `troop_movement._apply_variant_mods` continua
  existindo como repasse de 1 linha chamando
  `TowerVariants._apply_variant_mods(...)` — mesma jogada que o arquivo já
  fazia com `TowerSupport._armor_buff_total`.

Dentro do módulo novo, chamadas ao que ficou no core levam `core.`
(`core._tower_slot`, `core._tower_slot_label`, `core._close_tower_menu`,
`core._start_tower_build`). `game.tower_variants` (o dicionário de estado,
cell -> chave da variante) NÃO tem relação com o novo `tower_system.variants`
(a instância do módulo) — nomes parecidos, objetos diferentes.

Só reorganização — nenhum comportamento mudou. Não testado no editor (regra
do usuário: sem Godot nesta sessão).

## 2026-08-31 (2ª) — fantasma de construção saiu pro seu próprio arquivo

Continuação do desincho do `tower_system.gd`. `_spawn_tower_ghost`,
`_clear_tower_ghost`, `_update_tower_ghost`, `_confirm_tower_ghost` foram pra
`scripts/towers/tower_ghost.gd` (`class_name TowerGhost extends RefCounted`),
mesmo padrão de `tower_support.gd`/`tower_variants.gd`: `var game` /
`var core`, criado em `TowerSystem._init` como
`ghost = TowerGhost.new(match_node, self)`.

Os 4 viraram repasse de 1 linha em `tower_system.gd` (`ghost._nome(...)`) —
todo chamador de fora (`arcane_feint_match.gd`, `net_match.gd`,
`troop_movement.gd`, `map_event_system.gd`, `match_renderer.gd`) e os 2 de
dentro (`_start_tower_build` / `_start_tower_feint`) seguem com o nome de
sempre.

Dentro do módulo novo, o que ficou no core leva `core.`
(`core._tower_scene_roster_for_team`, `core._resolve_tower_anchor`,
`core._tower_foot_cell`) e a chamada cruzada pro suporte vira
`core.support._disable_control_mouse_filter` (padrão "cruzado entre dois
módulos não-core" das notas de 2026-08-24). Nenhum comportamento mudou. Não
testado no editor.

## 2026-08-31 (3ª) — menu de contexto da torre saiu pro seu próprio arquivo

O maior pedaço "solto" do `tower_system.gd`. `_open_tower_menu`,
`_render_context_menu`, `_add_tower_menu_badges`, `_queue_tower_menu_action`,
`_close_tower_menu` + os consts `BADGE_ROW_HEIGHT` / `BADGE_ROW_ICON_SIZE`
foram pra `scripts/towers/tower_context_menu.gd`
(`class_name TowerContextMenu extends RefCounted`), mesmo padrão dos outros
módulos: `var game` / `var core`, criado em `TowerSystem._init` como
`context_menu = TowerContextMenu.new(match_node, self)`.

Repasse em `tower_system.gd`: só `_open_tower_menu` e `_close_tower_menu`
(os que têm chamador de fora — match, map_event_system, ritual_system — e de
dentro — `_start_tower_build` / `_start_tower_feint`). Os outros 3 eram uso
interno só (as menções em `arcane_feint_match.gd` / `ritual_system.gd` /
`match_renderer.gd` / `tower_support.gd` são todas em comentário), então
foram sem repasse.

Prefixos dentro do módulo novo: o que ficou no core levou `core.`
(`_is_tower_cell`, `_tower_level`, `_tower_slot`, os repasses de variante
`_tower_variant_key` / `_other_variant_key` / `_variant_label`,
`_tower_upgrade_cost`, `_is_capturable_tower`, `_is_profanable_tower`,
`_tower_slot_label`, `_start_tower_feint`); os rótulos e as linhas de badge
viraram `core.support._make_label` / `core.support._tower_buff_menu_rows`
(padrão cruzado entre módulos não-core). `game.*` e `game.ritual_system.*`
não mudaram. `game._plan_at` continua `game.`.

`tower_system.gd`: 3048 → 2706 linhas. Nenhum comportamento mudou. Não
testado no editor.

---

## 2026-08-31 — split de `scripts/troops/troop_combat.gd` (grupo 6: VFX)

`troop_combat.gd` tinha passado de 2926 linhas. Mesmo padrão dos módulos de
tropa (`troop_movement/combat/abilities/visuals.gd`), um grupo por sessão.

Novo `scripts/troops/troop_combat_vfx.gd`
(`class_name TroopCombatVfx extends RefCounted`) — só `var game`, criado em
`TroopCombat._init` como `vfx = TroopCombatVfx.new(match_node)` (não precisa
da fachada `ts`; nenhuma das funções VFX chama nada de `ts.`).

Movidas (corpo + comentários de contexto): `_spawn_x_slash_effect`,
`_spawn_vomit_splash_effect`, `_spawn_ground_bite_effect`,
`_spawn_lifesteal_heal_effect`, `_spawn_haunt_transform_effect`,
`_spawn_imp_recoil_puff`, `_spawn_demon_fire_effect`,
`_spawn_beholder_fireball_burst`, `_spawn_burn_explosion_vfx`,
`_spawn_skeleton_hit_flame`, `_spawn_demon_hit_flame`,
`_spawn_lich_cast_gather`, `_fade_in_lich_altar_piece`,
`_begin_lich_altar_piece_fade`.

Repasse de 1 linha em `troop_combat.gd` pra todas menos
`_begin_lich_altar_piece_fade` (só uso interno, via `.bind` dentro de
`_fade_in_lich_altar_piece`, que agora mora no módulo novo). O repasse de
`_spawn_haunt_transform_effect` é o único com chamador externo real
(`troop_movement.gd` via `ts._spawn_haunt_transform_effect`, que
`troop_system.gd` já repassa pra `combat._spawn_haunt_transform_effect`) —
os demais eram uso interno de `troop_combat.gd`, mas ganharam repasse do
mesmo jeito pra não mexer em call site nenhum.

Nenhum comportamento mudou. Validado com
`godot --headless --editor --quit-after 3` dentro de `new-game-project`: sem
SCRIPT ERROR / Parse Error.

## 2026-08-31 (2ª passada) — split de `troop_combat.gd` (cacetada da arma)

Novo `scripts/troops/troop_combat_weapon_smash.gd`
(`class_name TroopCombatWeaponSmash extends RefCounted`) — `var game` +
`var ts`, criado em `TroopCombat._init` como
`weapon_smash = TroopCombatWeaponSmash.new(match_node, troop_system)`.

Movidas (consts `WEAPON_SMASH_*` + `ORC_WEAPON_IMPACT_SCENE` + 5 funcs):
`_apply_weapon_smash`, `_step_weapon_smash_spin`, `_finish_weapon_smash`,
`_spawn_weapon_impact_effect`, `_land_weapon_smash`.

Repasse de 1 linha em `troop_combat.gd`: só `_apply_weapon_smash` (único
com chamador externo ao cluster — `_troop_damage_roll`). As outras 4 eram
uso interno da animação, foram sem repasse.

Chamadas de volta pra `troop_combat.gd` via `ts.combat.`: `_group_count`,
`_detach_weapon_effect_node`, `_clear_one_weapon_source`. `ts._troop_world_position`
inalterado. `weapon_smash` só toca `ts.combat` em tempo de chamada, não no
`_init` (ok que `troop_system.combat` ainda não esteja atribuído ali).

`troop_combat.gd`: 2796 → 2668 linhas. Nenhum comportamento mudou.
Validado com `godot --headless --editor --quit-after 3`: sem SCRIPT ERROR.

## 2026-08-31 (3ª passada) — split de `troop_combat.gd` (disparo/projétil de tropa)

Novo `scripts/troops/troop_ranged_fire.gd`
(`class_name TroopRangedFire extends RefCounted`) — `var game` + `var ts`,
criado em `TroopCombat._init` como
`ranged_fire = TroopRangedFire.new(match_node, troop_system)`.

Movidas (consts `IMP_RECOIL_SLIDE_DURATION`, `IMP_FLIGHT_MIN_LEVEL`,
`IMP_FLIGHT_CYCLE_DURATION`, `IMP_IMPACT_ZONE_RADIUS`, `IMP_IMPACT_ZONE_DAMAGE`
+ 10 funcs): `_apply_shot_recoil`, `_apply_throw_kick`,
`_resolve_pending_ranged_fires`, `_resolve_pending_imp_flights`,
`_fire_ranged_shot_now`, `_slime_ranged_projectile_override`,
`_resolve_ranged_impact`, `_apply_ranged_hit`, `_resolve_imp_impact_zone`,
`_resolve_beholder_vampire_fireball`.

Repasse de 1 linha em `troop_combat.gd`: só as 6 que `_troops_fight` chama
direto (`_apply_shot_recoil`, `_apply_throw_kick`,
`_resolve_pending_ranged_fires`, `_resolve_pending_imp_flights`,
`_resolve_ranged_impact`, `_apply_ranged_hit` — as duas últimas via
`.bind` como `on_hit` de `ts._fire_beholder_projectiles`). As outras 4 são
uso interno do bloco, sem repasse. `_troops_fight` linha ~165 passou a ler
`TroopRangedFire.IMP_FLIGHT_MIN_LEVEL` (antes const local).

Cross-calls pra `troop_combat.gd` via `ts.combat.`: `_troop_stats`,
`_nearest_enemy_index_at`, `_spawn_imp_recoil_puff`, `_group_count`,
`_troop_attack_impact_delay`, `_attack_target_index`, `_troop_damage_roll`,
`_damage_group`, `_apply_lifesteal`, `_apply_attack_burn`, `_apply_burn`,
`_shares_combat_band`, `_combat_distance`, `_spawn_beholder_fireball_burst`.
`ts._troop_world_position` / `ts._fire_beholder_projectiles` /
`ts._slime_devour_*` / `ts._splash_goo_at_target` /
`ts._slime_corrosive_spit_at_target` inalterados.

`troop_combat.gd`: 2668 → 2397 linhas. Nenhum comportamento mudou.
Validado com `godot --headless --editor --quit-after 3`: sem SCRIPT ERROR
(pegou 1 erro no caminho — const `IMP_FLIGHT_MIN_LEVEL` órfã na linha 165 —
corrigido e revalidado limpo).

## 2026-08-31 — split de `arcane_feint_match.gd` (bloco 3/4: input/planejamento)

Novo `scripts/rituals/order_planning.gd`
(`class_name OrderPlanning extends RefCounted`) — `var game`, criado em
`_ready()` como `order_planning = OrderPlanning.new(self)` (logo depois de
`ritual_system`).

Movidas (5 funcs): `_select_action`, `_wave_lane_options_text` (sem repasse,
só uso interno), `_unhandled_input`, `_cancel_targeting`, `_plan_at`,
`_is_valid_target_for_selected_action`. Toda referência a estado/helper do
arquivo grande virou `game.<nome>`; as consts de custo/lane
(`WAVE_COST`, `FEINT_COST`, `FIELD_LANE`, `PROFANAR_BEATS`, `CAPTURE_COST`,
`PROFANAR_COST`, `INTERRUPT_COST`) são lidas como `game.WAVE_COST` etc.

Repasse de 1 linha em `arcane_feint_match.gd` para os 4 nomes que
MatchUI / tower_context_menu / match_renderer / os testes / a engine
(`_unhandled_input` é callback do Node) chamam por `game.<nome>`:
`_select_action`, `_unhandled_input`, `_cancel_targeting`, `_plan_at`,
`_is_valid_target_for_selected_action`.

Cross-calls que continuam via `game.`: `_toggle_debug_hud`,
`reveal_active`/`_end_reveal_early`, `_world_to_cell`/`_valid_cell`/
`_resolve_cell`, `_is_lane_row`/`_nearest_lane`, `_local_build_team`,
`_team_name`/`_cell_name`, e os delegates `tower_system.` / `ritual_system.`
/ `match_ui.` / `net_match.`. Vars com `:=` que dependiam do tipo de retorno
de um método de `game` (agora Variant) passaram a ter tipo explícito
(`raw_cell`/`cell`/`anchor`/`feint_anchor: Vector2i`, `my_team: String`).

`arcane_feint_match.gd`: 3133 → 2813 linhas. Nenhum comportamento mudou.
Validado com `godot --headless --path . res://scenes/cena2.tscn
--quit-after 3`: sem SCRIPT ERROR. Suite `tests/arcane_feint_logic_test.gd`:
PASS 46 (as falhas de `--script` em `MATCH_SCRIPT.new()` nos testes de
geometria de torre são pré-existentes — ver project_arcane_feint_tests_needs_a_scene).

## 2026-08-31 — split de `arcane_feint_match.gd` (bloco 1/4: cenas de efeito)

Novo `scripts/data/effect_scenes.gd` (`extends RefCounted`, sem class_name,
mesmo padrão de tower_scenes.gd / troop_art.gd). Preload como
`const EffectScenes := preload("res://scripts/data/effect_scenes.gd")`.

Movidos 52 `const *_SCENE := preload("res://scenes/...tscn")` + a lista
`WEAPON_BUFF_EFFECT_SCENES` (3 preloads) — TODOS com os comentários-doc
originais, que eram o grosso do inchaço. São cenas de efeito visual,
estouro, aura de status e projétil de tropa/skill.

FICARAM no arquivo grande (não são cena, estavam no meio do bloco):
`COMBO_FINISHER_DAMAGE_MULT`, `RUNE_DRAG_DUR`, `RUNE_HOLD_DUR`,
`DEMON_TRIDENT_TIP_OFFSET`. Cada const movido virou repasse de 1 linha
`const NOME := EffectScenes.NOME` (sem comentário), então troop_combat.gd /
troop_system.gd / tower_system.gd / troop_abilities.gd etc. continuam lendo
`game.<NOME>` sem mudança. Cenas de TORRE seguem em tower_scenes.gd;
`HUD_SCENE` e `BLACKOUT_SCENE` ficaram onde estavam (não são efeito).

`arcane_feint_match.gd`: 2813 → 2607 linhas. Nenhum comportamento mudou.
Validado com `godot --headless --path . res://scenes/cena2.tscn
--quit-after 3`: sem SCRIPT ERROR. Suite: PASS 46 (idêntico à baseline;
o erro de `settings_button.gd` sob `--script` é pré-existente e alheio).

## 2026-08-31 — split de `arcane_feint_match.gd` (bloco 2/4: fase de revelação)

Novo `scripts/rituals/reveal_phase.gd`
(`class_name RevealPhase extends RefCounted`) — `var game`, criado em
`_ready()` como `reveal_phase = RevealPhase.new(self)` (depois de
`order_planning`).

Movidas (5 funcs + comentários-doc): `_reveal_seconds_for_beat`,
`_begin_order_reveal`, `_reveal_entry`, `_update_reveal_cues`,
`_end_reveal_early`, `reveal_focus_world`. Mais uma cópia local de
`reveal_active()` (o delegate a usa internamente).

FICARAM no arquivo grande, de propósito: TODO o estado
(`reveal_started_ms`/`reveal_until_ms`/`reveal_entries`/`reveal_cue`/
`beat_resolve_pending`/`reveal_order_blocked`/`reveal_no_space_status`/
`reveal_enabled`), as consts `REVEAL_SECONDS*`/`REVEAL_FAST_SCALE`/
`REVEAL_STAGGER`/`REVEAL_FIRST_DELAY`, `REVEAL_VERBS`, e `reveal_active()`.
match_renderer.gd, net_match.gd, ritual_system.gd e os testes leem tudo
isso direto por `game.<nome>` — mover só criaria indireção.

Repasse de 1 linha em `arcane_feint_match.gd`: `_end_reveal_early`
(order_planning chama por `game.`), `reveal_focus_world` (MatchUI).
Callers internos trocados: `_start_beat` → `reveal_phase._begin_order_reveal()`,
`_process` (ramo congelado) → `reveal_phase._update_reveal_cues()`.

Cross-calls do delegate via `game.`: `_hero_cell`, `_lane_name`,
`_cell_to_pos`, `ritual_system._begin_dramatic_freeze`/`_project`/
`_order_footprint_cells`, `tower_system._tower_slot`/`_tower_slot_label`,
`camera_base_position`, `map_event`, `blue_path`/`red_path`,
`blue_revealed`/`red_revealed`/`blue_active`/`red_active`.

`arcane_feint_match.gd`: 2607 → 2452 linhas. Nenhum comportamento mudou.
Validado com `godot --headless --path . res://scenes/cena2.tscn
--quit-after 3`: sem SCRIPT ERROR. Suite: PASS 46 (idêntico à baseline).

Sessão 2026-08-31 no total: arcane_feint_match.gd 3133 → 2452 linhas
(blocos 3 input/planejamento, 1 cenas de efeito, 2 fase de revelação).
Falta o bloco 4 (layout de mapa + skins de terreno).

### Correção (mesma sessão) — `game.reveal_entries = []` de fora do Node2D

`reveal_entries` é `Array[Dictionary]` tipado; atribuir um literal `[]`
(Array solto) via `game.reveal_entries = []` de dentro do delegate estoura
em runtime ("Invalid assignment ... value of type 'Array' on a base object
of type 'Node2D'"). Dentro do match script compilava porque o tipo da
propriedade era conhecido. Trocado por `game.reveal_entries.clear()` nos 3
pontos do delegate (mesmo padrão que ritual_system.gd já usava). Só
aparecia depois da 1ª batida (~7s), fora do alcance do `--quit-after 3`.

## 2026-08-31 — split de `arcane_feint_match.gd` (bloco 4/4: layout de mapa + terreno)

Novo `scripts/match/map_layout.gd` (`class_name MapLayout extends RefCounted`,
pasta nova) — `var game`, criado no TOPO do `_ready()` como
`map_layout = MapLayout.new(self)`, antes de qualquer sistema (renderer/
tropas/torres leem `troop_lanes`/`inactive_row` já no nascimento).

Movidas (5 funcs + 2 consts + comentários-doc): `_apply_map_layout`,
`_move_starting_towers_to_zone`, `_rekey_starting_row`,
`_apply_hero_terrain_skins`, `_spawn_hero_terrain`, `HERO_TERRAIN_SCENES`,
`HERO_TERRAIN_FALLBACK`.

FICOU no arquivo grande: TODO o estado de layout (`troop_lanes`,
`tower_rows`, `min_active_row`, `inactive_row`, `footer_lane_active`,
`top_lane_active`, `starting_tower_row`, `neutral_tower_cell`, `towers` &
irmãos) e as consts de geometria (`COLS`/`ROWS`/`CELL`/`CENTRAL_LANES`/
`TOWER_ROWS`/`WIDE_TOWER_ROWS`/`FIELD_LANE`/`*_LANE`/`*_FEEDER_ROW`/
`NEUTRAL_TOWER_CELL`) — renderer/tower_system/troop_system leem por `game.`.
Nenhuma dessas é `Array[T]`/`Dictionary[K,V]` tipada, então
`game.troop_lanes = [...]` / `game.towers = _rekey_starting_row(...)` de
fora do Node2D funcionam (diferente do caso `reveal_entries`).

Repasse de 1 linha em `arcane_feint_match.gd`: `_starting_tower_cell`
(ritual_system chama por `game._starting_tower_cell(5)`). Callers de
`_ready` trocados pra `map_layout._apply_map_layout()` /
`map_layout._apply_hero_terrain_skins()`.

`arcane_feint_match.gd`: 2452 → 2348 linhas. Nenhum comportamento mudou.
Validado com `godot --headless` em `res://scenes/cena2.tscn --quit-after 9`
(lanes largas, exercita `_move_starting_towers_to_zone`/`_rekey_starting_row`)
e `res://scenes/cena1.tscn --quit-after 5` (clássico): sem SCRIPT ERROR.
Suite: PASS 46.

Sessão 2026-08-31 COMPLETA: arcane_feint_match.gd 3133 → 2348 linhas (−25%),
4 blocos: order_planning.gd, effect_scenes.gd, reveal_phase.gd, map_layout.gd.
