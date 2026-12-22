# REGRA DE CRÉDITO — PIXELLAB (2026-10-04)

Antes de QUALQUER geração no PixelLab, ler `docs/REGRAS_PIXELLAB.md`. Resumo:
OK do usuário antes de gastar; imagem existente passa por `unzoom_image` e é
mostrada antes de subir (nunca redimensionar no chute); tela 256 em torre/herói
é erro; testar 1 antes de soltar o lote. Em 10-04 ~110 gerações foram pro lixo
por pular isso.

# REGRA ZERO — O JOGO É PRA CELULAR

Tela pequena, dedo, jogador em movimento. **Não existe letra miudinha em
lugar nenhum.** O usuário já cobrou isto em 2026-09-03, 09-04 e 09-08, sempre
com print na mão — se você está prestes a escrever `font_size` menor que 16,
está errado.

Pisos de corpo de fonte (o que já está na tela e vale de referência):

| o que é | mínimo | onde |
| --- | --- | --- |
| título de tela | 26 (fonte pixel) | `hero_select._style_title` |
| título de seção/coluna | 22 | `MetaCard.header` |
| título de cartão | 22 | `MetaCard.TITLE_FONT_SIZE` |
| rótulo de botão / aba | 18 | `RailButton`, `UIKit.pill_button` |
| corpo / descrição | 18 | `MetaCard.BODY_FONT_SIZE` |
| selo, chip, contador | 17 | `MetaCard.BADGE_FONT_SIZE`, `UIKit.chip` |

Duas consequências que NÃO são opcionais:

1. **Não cabe grande = o texto está comprido demais.** Resuma a frase; nunca
   diminua a fonte pra caber. Legenda decorativa ("a tropa que sai de cada
   torre") não é resumo — é gordura, e sai fora.
2. **Alvo de toque é dedo, não cursor.** Botão/aba/cartão com pelo menos
   ~50px de altura.

Regra irmã, de forma: **botão e cartão usam o mesmo canto suave**
(`UIKit.BLOCK_CORNER`), não a pílula redonda — pílula só nos botões
compridos e baixos de ação (JOGAR, FECHAR, ← Voltar). Uma pílula alta gasta
os dois lados em curva e o usuário chama isso de "espaço morto".

# REGRA DE OURO — 60 FPS NUM CELULAR VELHO (2026-09-17)

O alvo é um **LG G6 (2017, Android 10), build NATIVO release**. Nele o jogo
ficou liso depois de uma noite inteira de caça (ver `HANDOFF_2026-09-17_FPS.md`
§7 e `docs/notas/ui__ui_refresh.md`). O usuário vai inventar coisa nova e
**não quer voltar a cair de FPS "a todo custo"**. Toda feature nova passa por
esta lista ANTES de existir:

1. **Nada roda por quadro sem precisar.** Varredura de tropa, busca de nó,
   `find_children`, `get_node("caminho")`, laço em `game.troops` — a 0,5 s
   ou por evento, NUNCA em `_process`. Se precisa ser por quadro, é UMA
   leitura cacheada (ver `TroopNeighbors`, `TroopEscort.begin_frame`).
2. **HUD não se redesenha todo quadro.** Placa, dock, plaquinha, cartaz:
   `queue_redraw()` passa pelo `UiRefresh.due()` (20 Hz) ou por sujeira
   ("mudou? redesenha"). Texto desenhado glifo a glifo em `_draw` custava
   4 ms/quadro no LG só de ficar parado.
3. **O laço da tropa é ~1.000 operações por tropa por quadro e o celular
   paga 5-7x cada.** Função nova dentro de `_move_troops`/`_troops_fight`
   precisa de rótulo `prof.add` e de cache por tempo com piso de quadros
   (`min_frames_between_scans`). Nunca O(n²) sobre `game.troops`.
4. **Sem pelotão, sem "membros", sem corpos extras.** Tropa é única, vida é
   `hp` int. Não trazer de volta.
5. **Sonda/debug não é grátis.** MEM PROBE varria a cena inteira (1,4 s no
   LG). Instrumentação nova: dormente por padrão, custo medido antes de ligar,
   e nunca `print` por quadro.
6. **Medir no aparelho, nunca no Mac.** O M4 esconde tudo (laço 1,8 ms onde o
   LG gasta 100). Caminho: APK **release** (desmarcar "Exportar com
   Depuração" — o template de depuração inflava 5x) → `adb install` → jogar.
   Pra achar culpado: Depuração → Implantar com Depuração Remota → robô →
   Analisador (Tempo: Exclusivo). O que está em `project_perfilador_no_celular`.
7. **Build web não é referência.** Áudio no thread principal, GDScript em
   WASM: tudo 5-7x pior que o nativo. O produto é nativo.
8. **Carregar arte no meio da partida trava.** `lazy_art` de textura grande
   (`orc_attack.png`, cena de torre) deu 1-3 s no LG. Arte nova de partida
   entra no pré-carregamento da tela de load, não sob demanda.
9. **Partícula, tween e nó com `_process` nascem com prazo de morte** e em
   pool; `Particles2D` sempre com gradiente terminando em alpha 0
   (`EmberParticles`). Contar antes de somar: a bancada `PerfProbe` imprime
   `cpu-part/tween/anim` por segundo.

Se a feature não cabe nessas regras, a resposta é **perguntar antes**, não
implementar e otimizar depois.

## Memória essencial — Arcane Feint (atualizar quando o escopo mudar)

**Arcane Feint é um tower defense PvP 1v1 para celular**, em grid e visão de
de cima. Torres geram reforços e defendem rotas; tropas marcham, lutam e podem
atingir o núcleo rival. A vitória padrão é decidida pela vida dos núcleos.

**Fluxo ativo no projeto em 2026-09-28:** `tuning/turn_phase_tuning.tres`
define `combat_only = true` e `lock_actions_in_combat = false`. Não há uma
janela fixa de decisão como fluxo padrão. O jogador pode emitir ordens durante
a luta; `scripts/match/live_orders.gd` tenta iniciar a ordem selada em intervalos
de simulação, enquanto a IA também age durante o combate. O ciclo/virada fecha
quando o campo se resolve (ou pelo teto/recuperação de travamento configurados)
e então começa a próxima leva. `TurnPhase`, `DecisionBank` e Reveal continuam
no código para o modo configurável com janela, mas não descrevem a partida
padrão atual. Não reapresentar a antiga regra “14s + banco de 10s, depois
combate” como estado ativo.

O combate configurado em `tuning/combat_phase_tuning.tres` tem piso de 5s,
teto de 60s, detecção de campo travado após 8s, respiro de 0,8s e limite de
20 viradas. Ao fechar a 20ª, vence quem tiver mais vida no núcleo; empate se
igual. Nesse modo o relógio de parede não encerra a partida. A conclusão e a
pontuação ficam em `scripts/match/combat_phase.gd`, `match_loop.gd` e
`match_time_limit.gd`.

O tabuleiro tem 13 colunas × 8 fileiras no núcleo do jogo, mas a topologia é
configurável: mapas de 1, 2 ou 3 lanes, campo central largo e mapa-ilha passam
por `scripts/match/map_layout.gd` e `map_island.gd`. Há sete famílias
configuradas em `MatchConfig.HERO_ROSTERS`: Orc, Vampire, Natureza, Infernal,
Slime/Lumali, Reino Humano e Religiosos. Não resumir o elenco atual aos quatro
heróis originais.

O herói continua tendo ordens próprias (construir, capturar, blefar, preparar,
usar skill/ultimate e interromper quando permitido). O ultimate agora pode
terminar com o herói entrando na lane como uma unidade de combate (`hero_ultimate_system.gd`
→ `hero_lane_unit.gd`); não é correto descrevê-lo apenas como um ritual que o
herói castará parado durante toda a virada. O modo separado que desce o herói
automaticamente em todo combate existe em `hero_field.gd`, mas está desligado
em `tuning/hero_field_tuning.tres`.

`JUNTAR` e a Faixa de Virada também existem, mas `wave_hold_tuning.tres` e
`comeback_lane_tuning.tres` estão com `enabled = false` no checkout atual.
Antes de tratá-los como parte do fluxo padrão, confira os `.tres` de tuning.
O desenho completo, lore e intenções de design seguem em `GAME_DESIGN.md`;
regras runtime e tuning valem como fonte para o comportamento realmente ativo.

## Mapa técnico vivo (conferido em 2026-09-28)

### Arquitetura e stack

| parte | implementação atual | ponto de entrada |
| --- | --- | --- |
| jogo | Godot 4.7, GDScript, projeto mobile; cena inicial `BootLoading.tscn` | `project.godot` |
| estado/coordenação da partida | `arcane_feint_match.gd` ainda tem ~1.600 linhas e guarda estado/cola os módulos; não é uma fachada fina ainda | `scripts/arcane_feint_match.gd` |
| montagem e ciclo | `MatchBootstrap` cria os sistemas; `MatchLoop` avança simulação; `BeatCycle`, `CombatPhase`, `LiveOrders` e `TurnPhase` dividem o ciclo/ordens | `scripts/match/` |
| heróis | movimento, corpo em campo, skills, ultimate, preparação na base e nomes/loadouts | `scripts/heroes/`, `scripts/heroes/base/`, `scripts/match/hero_field.gd` |
| tropas e torres | combate, reforços, mira, movimento, evolução, captura e dados de unidade | `scripts/troops/`, `scripts/towers/`, `scripts/data/` |
| online e espectador | Godot `WebSocketPeer`/relay; host autoritativo simula, cliente aplica retratos e interpola; plateia recebe retrato redigido | `scripts/net/`, `scripts/net_relay/` |
| relay | Cloudflare Worker em JavaScript + Durable Objects `Room`, `Lobby`, `Queue`; encaminha salas/fila, não simula a partida | `../relay/src/index.js`, `../relay/wrangler.toml` |
| plugins de plataforma | Google Sign-In e Google Play Billing | `addons/`, habilitados em `project.godot` |

`arcane_feint_match.gd` continua grande apesar de módulos extraídos. Para
funcionalidade nova, primeiro localizar o dono existente; criar ou ampliar um
módulo coeso. Só alterar a coordenação/fachada quando essa for a
responsabilidade real. Não afirmar que o refactor do núcleo terminou.

### Pastas que importam

| pasta/arquivo | conteúdo |
| --- | --- |
| `scripts/match/` | ciclo, fases, economia, mapas, campo do herói, limites e regras da partida |
| `scripts/heroes/` | corpo/movimento, skills, ultimate e apresentação dos heróis |
| `scripts/towers/`, `scripts/troops/`, `scripts/rituals/` | sistemas de torre, unidades e ordens/rituais |
| `scripts/net/`, `scripts/net_relay/` | retratos, fluxo confirmado, lobby/relay e espectador |
| `scripts/data/`, `tuning/` | registros/recursos compartilhados e valores ajustáveis (`.tres`) |
| `scripts/ui/`, `scenes/ui/`, `ui/` | telas, HUD, menus e componentes visuais |
| `scripts/events/`, `scripts/account/`, `scripts/ranking/`, `scripts/shop/`, `scripts/progression/`, `scripts/update/` | eventos, conta, classificação, loja, progressão e atualização |
| `scenes/`, `audio/`, `FX/`, `tilesets/`, `shaders/`, `themes/`, `paletas/`, `marca/` | cenas Godot e conteúdo visual/sonoro |
| `tools/`, `tests/` | bancadas executáveis, ferramentas de arte e testes específicos |
| `docs/notas/`, `GAME_DESIGN.md`, `REFACTOR_NOTES.md` | histórico de decisões, design e refactors |
| `graphify-out/` | índice navegável do código e relações entre módulos |

### Configuração e variáveis de ambiente

- A configuração efetiva do jogo fica em `project.godot` e nos Resources de
  `tuning/`. Leia o `.tres` relevante antes de inferir que um sistema existente
  está ligado. No estado conferido: `combat_only=true`, limite de 20 viradas;
  `hero_field`, `wave_hold` e `comeback_lane` estão desligados.
- Os scripts de build vivem um nível acima desta pasta: `../build_apk.sh`,
  `../build_aab.sh`, `../build_release.sh`, `../build_patch.sh` e
  `../build_web.sh`. Hoje eles definem `GODOT` com um caminho local fixo para o
  app Steam do macOS; não assumir que `$GODOT` esteja configurado como variável
  externa.
- Variáveis lidas pela pipeline: `PATCH_ID` compartilha o identificador do
  pacote Android/patch numa release; `GRAVACAO=1` faz `build_apk.sh` criar o
  APK separado de gravação. Confira o script antes de adicionar outra variável.
- O Worker tem bindings de Durable Objects `ROOM`, `LOBBY` e `QUEUE` no
  `wrangler.toml`. Não há nomes de segredos de Worker usados pelo código atual
  em `relay/src/index.js`. Se um segredo/config novo for necessário, registrar
  apenas o nome e como configurá-lo com Wrangler; nunca copiar valor secreto
  para este arquivo.

### Builds e operação

| tarefa manual | comando a partir de `new-game-project/` | saída/etapa externa |
| --- | --- | --- |
| APK Android de teste/release | `../build_apk.sh [arquivo.apk] [version_code] [version_name]` | sincroniza o clone de exportação e assina o APK |
| AAB para teste interno da Play | `../build_aab.sh <version_code> <version_name>` | gera `../aab/TowerFeint.aab` |
| pacote da release (APK, desktop e patch) | `../build_release.sh <version_code> <version_name>` | prepara `../release/`; publicação no GitHub é manual |
| export web | `../build_web.sh [version_name]` | prepara `../site/jogar/`; deploy no Worker do site é manual |

Esses passos são acionados manualmente. Não há workflow de CI nem pipeline
semanal/agendado no repositório; não inventar horários. O `TF Export Clone` é
um checkout de exportação regenerado a partir de `new-game-project/` pelos
scripts de build — editar a fonte aqui, não o clone.

### Padrões já presentes no código

Índice para procurar antes de criar outra solução. As regras detalhadas estão
nas seções de performance e online abaixo.

1. Módulo coeso com referência explícita a `game` — `RefCounted` em `scripts/match/`.
2. Bootstrap que instancia delegates em ordem de dependência — `MatchBootstrap.run()`.
3. Loop de simulação centralizado — `MatchLoop.tick()`.
4. Ciclo de virada separado de simulação — `BeatCycle` e `CombatPhase`.
5. Entrada em combate controlada por tuning — `TurnPhaseTuning.combat_only` e `LiveOrders`.
6. Valores ajustáveis em Resources `.tres`, não constantes espalhadas — `tuning/`.
7. Elenco compartilhado por registro de herói — `MatchConfig.HERO_ROSTERS`.
8. Estado de partida online autoritativo no host — `NetMatch`.
9. Retrato/delta para reconstrução do cliente — `build_snapshot`, `NetSnapshotDelta`.
10. Pacer com janela confirmada para limitar atraso — `NetStreamPacer`.
11. Interpolação no cliente para estado que também avança localmente — `NetTroopBuffer`.
12. Efeito de simulação replicado por evento `record_*`/replay — `NetVfxReplay`.
13. Recriação de objetos locais por identidade estável (ex.: ultimate por herói + índice) — `_apply_hero_ultimate`.
14. Redação explícita de segredo antes do retrato de plateia — `NetSpectatorRedact`.

O checklist online abaixo tem **9 falhas recorrentes**, mais um bônus de
congelamento; as regras permanentes de performance também estão acima e em
`AGENTS.md`. O número “12 hurdles” da imagem não é uma lista que exista hoje
no repo — manter os casos comprovados, sem completar contagem com exemplos
inventados.

### REGRA DE OURO — modularidade antes de crescer

**Não criar nem aumentar um arquivo gigante.** Toda funcionalidade nova deve
nascer no módulo dono da responsabilidade (por sistema, fase ou família), não
ser despejada em `arcane_feint_match.gd` ou num script já grande. A partida já
tem módulos em `scripts/match/`, mas `arcane_feint_match.gd` ainda passa de
1.600 linhas e guarda estado, input, desenho e integração; o núcleo **não está
todo modularizado**. Ao tocar nele, extrair responsabilidade coesa quando o
escopo permitir; manter repasses de compatibilidade só onde chamadores
existentes precisam. Antes de criar código, procurar módulo/dado/cena já
responsável e estender esse ponto; não duplicar regra nem espalhar `if hero ==`
por sistemas. Seguir o padrão do projeto: módulos `RefCounted` recebem a
fachada/jogo explicitamente; dados e registro de herói ficam nos pontos
compartilhados; comentários longos ficam em `docs/notas/`.

## Comentário longo mora em `docs/notas/` (2026-09-09)

O código guarda UMA linha de resumo e um ponteiro:

```gdscript
## Recarga entre marteladas e quanto dura a animação `martelando`.
## ver docs/notas/towers__tower_forge.md#forge-cooldown
const FORGE_COOLDOWN := 2.2
```

O texto COMPLETO (histórico, pedido do usuário, número antigo, o que reverter)
está no `.md`, com âncora igual ao nome da declaração. **Antes de mexer num
número de tuning, abra a nota** — quase todo valor deste projeto tem um
"revertido em tal data porque..." atrás dele.

Nome do arquivo de nota = caminho dentro de `scripts/` com `/` virando `__`
(`scripts/towers/tower_forge.gd` -> `docs/notas/towers__tower_forge.md`).
Exceção antiga que continua válida: `scripts/arcane_feint_match_notes.md`, que
usa `## ver arcane_feint_match_notes.md -> nome`.

Ao escrever comentário NOVO: 1-3 linhas ficam no código; se passar disso, o
corpo vai pra nota e o código fica com o resumo + ponteiro.

## Bancadas que RODAM o jogo (2026-09-09)

`--editor --quit` só pega erro de parse. O furo que mais mordeu refactor aqui
(chamada `game.<nome>` pra função que mudou de dono) só estoura RODANDO:

```bash
"$GODOT" --path . res://tools/SmokeRun.tscn -- orc vampire 320 22
```

`SmokeRun` abre `cena2`, passa por Turno Zero/modais sozinho, roda em
`time_scale 8` e imprime uma linha por virada (args: herói azul, herói
vermelho, segundos, virada inicial, `fim` pra abrir a tela de fim). `UiPoke`
cutuca o que só o jogador dispara (menu de torre, fantasma, blefe, janelas,
confirmação dupla). Qualquer `SCRIPT ERROR` na saída é regressão. As duas
precisam de janela — não use `--headless`.

## graphify

This project has a knowledge graph at graphify-out/ with god nodes, community structure, and cross-file relationships.

Rules:
- For codebase questions, first run `graphify query "<question>"` when graphify-out/graph.json exists. Use `graphify path "<A>" "<B>"` for relationships and `graphify explain "<concept>"` for focused concepts. These return a scoped subgraph, usually much smaller than GRAPH_REPORT.md or raw grep output.
- If graphify-out/wiki/index.md exists, use it for broad navigation instead of raw source browsing.
- Read graphify-out/GRAPH_REPORT.md only for broad architecture review or when query/path/explain do not surface enough context.
- After modifying code, run `graphify update .` to keep the graph current (AST-only, no API cost).

## ONLINE BOM DE REFERÊNCIA (2026-09-28) — cliente liso, aprovado pelo usuário

Se o movimento do CLIENTE voltar a travar, compare com a cópia aprovada em
`../backups/netmatch-referencia-2026-09-28/` (net_match, net_troop_buffer,
speed2x_vote, match_ui_hud, net_match_tuning) e volte ao que está lá:
- `interp_buffer_enabled = true` (jitter buffer no relógio do host, `hms`).
- 2x: o cliente NÃO decide "é combate?" (não arma CombatPhase); segue
  `speed2x_live` do retrato. Host e cliente sempre no mesmo Engine.time_scale.
- Cache novo na tropa (carimbo de tempo / ref de outra tropa) entra no
  `_SKIP_KEYS` no mesmo commit (ex.: `_free_grid_idx`, `_free_grid_next_scan_at`).
- Primeiro suspeito de "travado": relógio do cliente pulando (CLOCK_RESYNC_JUMP).

**Herói em campo no cliente (2026-09-30, aprovado):** se o herói voltar a
virar 1 quadro, andar em degrau na descida/volta, deslizar em idle ou
congelar perto de casa, compare com `../backups/netmatch-referencia-2026-09-30/`
(net_match, net_troop_buffer, hero_lane_unit, match_geometry + o resto do
conjunto acima) e siga o roteiro de `docs/notas/net__net_match.md#referencia-2026-09-30`.
Medir com `tools/NetDuo.tscn` (duas instâncias na ranqueada, CSV por quadro).

## Checklist do ONLINE (relay WebSocket) — bater o olho SEMPRE que mexer em algo que também roda numa partida online

Modelo: HOST autoritativo roda a simulação inteira (`arcane_feint_match.gd`);
CLIENTE é thin-client, só aplica o retrato (`net_match.gd::client_process`).
Transporte desde 2026-09-22: `WebSocketPeer` do Godot até um relay nosso no
Cloudflare (`relay/` na raiz do repositório, `scripts/net_relay/` no jogo) —
a Photon Fusion saiu porque não carregava no Android. Ver
[[project_relay_websocket]] e [[project_online_bug_queue]] na memória do
usuário pro histórico completo — quase todo bug já achado no online foi uma
variação de um destes 8 padrões:

1. **Estado que só o host tem e nunca entra em `NetMatch.build_snapshot()`.**
   Se o campo não está no retrato, o cliente não sabe que ele existe. Exemplos
   já corrigidos: `dual_confirm_kind`, `cancel_marks`, a decisão da faixa de
   virada (`comeback`), e (2026-09-03) `attribute_cell_next_beat` +
   `attribute_cell_order`/`attribute_cell_stage` — os três nunca fizeram falta
   enquanto ninguém os DESENHAVA; passaram a fazer no dia em que a promessa do
   evento (`EventPreview`) começou a acender conforme a batida se aproxima e a
   mostrar QUAL célula vem.
2. **Efeito/lógica disparado dentro de simulação HOST-ONLY** (`_start_beat`,
   `_complete_project`, `_tick_*`) **sem um `record_*` correspondente.** O
   cliente nunca roda essas funções — sem o evento, o efeito simplesmente não
   existe do outro lado. Exemplos: sopro do Diabrete (`record_cone`) e carga
   do Beholder (`record_charge`/`record_charge_release`). O ultimate usa um
   caminho próprio: `hero_ultimate_active` entra no retrato; o cliente recupera
   a receita por `hero` + `ultimate_index` em
   `NetMatch._apply_hero_ultimate()` e avança a apresentação. Não voltar a
   serializar a referência de script nem presumir que lógica host-only será
   executada automaticamente no cliente.
3. **`"blue"` fixo em vez de `game._local_build_team()`** em qualquer
   desenho/UI/texto. Sempre certo no solo (jogador é sempre azul), sempre
   errado no cliente (joga de vermelho). Exemplos: ícones do dock
   (`_hero_button_icon`), placa "AGENDADA", anel de upgrade pendente, rota
   tracejada.
4. **Nó instanciado direto** (`scene.instantiate()` + `add_child()`) **sem
   passar por `NetMatch.record_projectile/record_cone/record_charge`.** Mesma
   raiz do item 2 — é o padrão a procurar quando o sintoma é "não aparece nada
   visualmente" no cliente.
5. **Valor que o cliente TAMBÉM avança sozinho sendo sobrescrito CRU a cada
   retrato**, em vez de guardado como alvo e interpolado. Não é "falta", é
   pior: o valor anda PRA TRÁS entre dois retratos, e o efeito lê como
   travamento/teleporte curto. Exemplos: `troop.x`/`wide_offset` (`_net_x`,
   `_interpolate_troop_positions`), `reveal_until_ms`
   (`_apply_reveal_window`), `freeze_until_ms` (`_apply_freeze_window`,
   identidade por `freeze_seq`), `animation_clock`
   (`_sync_animation_clock`, correção de velocidade em vez de salto),
   `lane` na descida/volta (`_net_row` do `NetTroopBuffer`). Primo deste item:
   memória "do quadro anterior" guardada num dicionário que viaja no retrato
   (`hero_animation.lane_motion_pos` fazia o herói virar 1 quadro por retrato;
   hoje é `HeroLaneUnit._motion`, local). Bancada que pega isso:
   `tools/NetDuo.tscn` (duas instâncias na ranqueada, CSV por quadro).
6. **Referência viva a objeto (Dictionary/script) indo pro `_sanitize()`.**
   Vira `null` em silêncio (ou cicla, se não estiver em `_SKIP_KEYS`). Sempre
   trocar por identidade estável e religar do lado do cliente. Exemplo:
   `blood_bond_ally` → `blood_bond_id`. No ultimate, `recipe` é mesmo
   sanitizada; o cliente reconstrói a classe a partir de `hero` e
   `ultimate_index` em `_apply_hero_ultimate()`. Preserve esse rebind se mexer
   no formato do estado.

7. **Decisão tomada no `_ready` a partir de estado que só chega no RETRATO.**
   Descoberto em 2026-09-03, com o Turno Zero. No `_ready` o cliente ainda não
   recebeu nada do host: `turn_zero_event_id` ali é o sorteio LOCAL de
   segurança (ver `TurnZeroSystem.setup`), que quase sempre é OUTRO — o do host
   só chega no primeiro `apply_net`. Qualquer coisa decidida naquele instante
   nasce errada no cliente e nunca se corrige sozinha. Duas formas de resolver,
   as duas em uso:
   - **adiar a decisão** pro primeiro frame em que ela é realmente necessária
     (`game._ensure_blackout_node()`: o nó do apagão só nasce quando o renderer
     vai desenhá-lo, já com o id certo);
   - **refazer quando o id mudar** (`EventPreview._built_for` e
     `TurnZeroScreen.rebuild_icon`, chamada de `apply_net` — o cliente
     reconstrói o ícone do prêmio no frame em que descobre o sorteio de
     verdade).
   O sintoma é traiçoeiro: no host está sempre certo, e no cliente parece
   "funcionar" — só que mostrando o evento errado.

8. **Mandar retrato sem saber se o anterior chegou.** Achado em 2026-09-06,
   depois de três playtests. O canal de retrato NÃO é descartável: é
   WebSocket (TCP) — tudo chega, em ordem, com reenvio. (Na época da Fusion o
   RPC dela também reenviava; a anotação `unreliable_ordered` era decoração.)
   Num canal que reenvia, escrever
   mais rápido do que ele drena não perde nada: ATRASA, e o atraso SOMA — o
   sintoma é o online piorando com o tempo de partida até o cliente estar
   olhando um retrato de meio minuto atrás (ouro diferente do host, tropa
   teleportando, torre construída aparecendo dois turnos depois). Por isso o
   host hoje nunca fica mais de `NetMatchTuning.stream_window` retratos à
   frente do que o cliente CONFIRMOU (`scripts/net/net_stream_pacer.gd`), e o
   diferencial é montado contra o último retrato confirmado, nunca contra "o
   último que eu mandei". Regra prática pra qualquer canal novo host→cliente
   que rode em ritmo de frame: **ou ele é confirmado, ou ele não existe.**
   Bancada: `tests/net_flow_test.gd` (convergência + janela + recuperação com
   linha de 30% de perda).

9. **Segredo novo no retrato vaza pra PLATEIA.** Desde 2026-09-25 quem simula
   manda um segundo retrato pra quem ASSISTE a sala de amigo
   (`scripts/net/net_spectator_stream.gd`), passando por
   `net_spectator_redact.gd`: mentira vira a ação que imita, a aposta sai do
   ouro, a revelação perde a marca BLEFE e o PREPARAR perde o QUÊ. Campo novo
   que só UM lado pode saber entrou no `build_snapshot`? Entra no redact
   também. (Esse retrato não tem ack, mas não fura o item 8: ele só sai no
   mesmo quadro em que o do convidado sai, então o pacer segura os dois.)
   Notas: `docs/notas/net__net_spectators.md`.

**Bônus, não é padrão de sincronização mas já mordeu várias vezes**:
`Engine.time_scale = 0` PARA O ENVIO DE RETRATO. O socket em si sobrevive
(o `RelayConnection` pesquisa no `_process`, que continua rodando com delta
0), mas quem manda retrato é `net_match.host_stream`, chamado de dentro do
laço da partida — e esse laço só anda nos quadros de pulso
(`net_freeze_pulse.gd`) enquanto o mundo está parado. Todo
`Engine.time_scale = 0.0` novo tem que passar pela carência de rede
(`arcane_feint_match.begin_net_freeze_grace()` / `net_freeze_held()`), chamada
DEPOIS que o estado do evento (freeze_until_ms, kind, focus etc.) já estiver
todo escrito — chamar antes marca o evento como "já visto" no cliente sem
nunca tê-lo mostrado.

**Sempre, ao terminar uma mudança que toca isto**: dizer explicitamente o que
foi corrigido, o que ainda é suspeita não confirmada, e que nada foi testado
ao vivo em 2 máquinas (ver `feedback_no_game_testing` na memória) — quem testa
é o usuário.

## Checklist pós-implementação

Antes de encerrar uma mudança no jogo:

- [ ] Conferir o `.tres` e a nota histórica do módulo antes de alterar regra ou
      número de tuning; atualizar esta memória se o fluxo padrão mudou.
- [ ] Confirmar que a implementação está no módulo dono e que
      `arcane_feint_match.gd` não ganhou outra responsabilidade grande.
- [ ] Se a mudança roda online, revisar snapshot, eventos `record_*`, IDs e
      interpolação do cliente e redação do retrato de espectador quando houver
      informação secreta.
- [ ] Escolher a bancada que cobre o caminho alterado: `SmokeRun` para fluxo
      runtime, `UiPoke` para interação visual ou teste focado em `tests/`.
      `CompileCheck` sozinho não prova chamadas entre módulos.
- [ ] Para movimento, targeting, efeitos ou renderização, medir no celular
      alvo conforme a regra de performance; teste no Mac não substitui isso.
- [ ] No resumo final, separar o que foi verificado localmente de playtest
      online em dois aparelhos, que continua dependendo do usuário.
