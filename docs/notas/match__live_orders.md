# Notas de `scripts/match/live_orders.gd`

<a id="cabecalho"></a>
## `cabecalho`

2026-09-26, mesma noite da volta do FEINT. Pedido do usuário: *"tira a fase de
player... faz só combate"*. O argumento dele, e está certo: o que deixava o
jogo "corrido, atropelado" no playtest de 09-06 (a origem da janela de
decisão, ver `match__turn_phase_tuning.md#cabecalho`) era a **virada de 7 s**
— onda nova a cada 7 s mesmo com a anterior ainda no campo. Desde 09-16 a
virada só passa quando a última tropa cai ou pontua (`CombatPhase`), então a
janela parada deixou de ser o remédio.

**Chave:** `tuning/turn_phase_tuning.tres` -> `combat_only = true` (junto com
`lock_actions_in_combat = false`). Desligar as duas devolve a janela de
decisão inteira. Backup em `../backups/so-combate-2026-09-26/` (LEIA.md).

### O que mudou

- A janela não abre: o bootstrap põe `game.reveal_enabled = false` — o MESMO
  caminho que os testes de lógica usam há semanas (`_resolve_beat_start` cai
  direto no `commit_orders`).
- Agir no combate é liberado (`lock_actions_in_combat = false`): anel, barra
  VERDADE/MENTIRA, INTERROMPER, ULTIMATE.
- Este módulo, a cada `live_scan_seconds` (0,25 s) de JOGO, com o combate
  rodando e nada congelado:
  - AZUL: ordem selada vai pra `BeatCycle.consume_blue_queued_order()` — a
    mesma porta do commit, com as mesmas travas (herói ocupado com obra
    pacífica, ouro que falta = ordem guardada, tenta de novo).
  - VERMELHO: ver `#vermelho`.
- `BeatCycle.start_red_order` saiu de dentro do `commit_orders` (mesmo código,
  agora uma função) pra servir aos dois.
- A moldura-relógio da janela (`TurnPhaseDock`) não desenha.
- A aula (`FirstMatchCoach._planning`) entende "posso jogar" como
  `can_act()` sem a intro de combate, já que `planning_open()` nunca abre.

### Ritmo que continua igual

A obra ainda fecha na virada seguinte (`PROJECT_TICKS = 1`,
`_advance_projects` no começo da virada), então quem manda construir no meio
da onda vê a torre pronta quando a onda acaba — o mesmo momento de antes. O
herói ocupado com uma obra pacífica não começa outra: na prática, uma
construção por onda, como era com a janela.

<a id="vermelho"></a>
## `_try_red`

Mesma ordem de preferência do `commit_orders`: boneco da aula
(`TeachingPuppet`), cliente online (`NetMatch.host_enemy_order`, a intenção
guardada em `_pending_client_intent`), senão a IA. A IA só pensa com o herói
livre E sem obra de pé (senão largaria o próprio ritual) e no máximo a cada
`ai_think_seconds` (2,5 s) — o `_choose_enemy_order` é caro demais pra rodar
a cada varredura (regra de FPS do CLAUDE.md).

<a id="pendente"></a>
## Pendente / não testado

- Nada rodado. Nem SmokeRun, nem online em 2 máquinas.
- Respiro entre ondas é só o `settle_seconds` (0,8 s) do
  `combat_phase_tuning.tres`. Se ficar corrido, é esse número.
- A aula foi escrita pra janela: as etapas agora aparecem no meio da luta.
  Pode precisar de outra passada.
- No online, o toque do cliente carrega o número da virada; um toque dado no
  instante exato da troca de onda é descartado pelo host.
# Decisão unificada por herói — 2026-10-01

Com `RitualAI.uses_hero_strategy()`, a pensada passa pela escolha estratégica
inteira. Skill e ataque não são mais sorteados antes da obra. A reação de
defesa usa o mesmo diretor, mesmo com o herói ocupado, e considera o aviso
do ataque. Ver [IA por herói](rituals__hero_ai.md).

## Economia na arbitragem dos cinco heróis — 2026-10-02

O diretor recebe a decisão antes das injeções legadas de mina/ataque.
Assim +MANA/+OURO e mina competem com skill, ULT, construção e defesa.
`home_task_wait` conserva +OURO comum e libera reação a perigo/oportunidade;
+MANA continua travado. A exposição nova pode antecipar a pensada após o
atraso de reação, com observação cacheada. Após `start_red_order` aceitar a
ordem, `hero_ai.order_started` registra investimento e interrompe +OURO.
Online/aula passam pelos retornos anteriores à estratégia.
