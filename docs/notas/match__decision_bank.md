# Notas de `scripts/match/decision_bank.gd` e `decision_bank_tuning.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
O BANCO DE TEMPO da fase de decisão (2026-09-16).

DE ONDE VEIO (palavras do usuário)
"temos que fazer um banco de horas, onde são apenas 10 segundos normais de
turno e após isso o player tem 10 segundos bônus pra pensar, tempo
consumível, usou perdeu, agora ele recebe esse tempo de volta de acordo com
o tempo que não usou durante os próximos turnos, exemplo ele tá sem tempo
extra, aí no turno que vem se ele fez a ação dele em 3 segundos então ele
recuperou 7 segundos do tempo extra pra depois... isso evita players ficarem
jogando 20 segundos sempre."

É a PUNIÇÃO POR ENROLAR que ficou pendente em 2026-09-06, quando a janela
subiu pra 20s ("depois eu arrumo punição se o player ficar sempre
enrolando" — ver [[project_fase_decisao_vs_combate]] item 8). A janela
continua podendo chegar a 20s; só que agora os 10 de cima são um saldo.

A REGRA (por jogador)
  base_seconds = 14     segundos normais de toda janela
  banco        0..10    o que sobrou/foi guardado
  prazo pessoal = base + banco (no instante em que a janela abriu)
  ao entregar em t:  banco = clamp(banco + (base - t), 0, max)
    t = 3s  -> +7      t = 15s -> -5      t = prazo -> 0
  prazo vencido sem entregar: a jogada entra sozinha (commit_now / PASSEI),
  com a mesma conta — dá zero.
"Entregar" = commit_now (ordem selada, ESPAÇO, auto-avanço do "nada a
decidir" aos 0,6s — esse também DEVOLVE, e por isso o banco enche rápido
pra quem tem ordem agendada) ou, no host, a ordem/PASSEI que chegou do
cliente (TurnPhase.peer_committed).

A JANELA INTEIRA (reveal_until_ms) dura base + o MAIOR banco entre quem
precisa entregar (window_seconds): no solo é só o azul (a IA não entrega),
no online os dois. Cada lado só ENXERGA o próprio prazo — a moldura do dock
(TurnPhaseDock) mede personal_total/personal_left, com o trecho do banco em
OURO no começo do perímetro (é o último a sumir, porque é o último tempo a
ser gasto) e vermelho pulsando quando os segundos normais acabaram e o
banco está sendo comido. (A placa do dock direito chegou a mostrar "+7s" ao
lado da cápsula da virada por uma tarde; saiu no mesmo dia — "deixou o
marcador de turno fora de esquadro, nem sei se precisa" — a moldura basta.)

BANCADA (2026-09-16, clone APFS, tools/FlowRun.gd só no clone): entregar em
12s deixou 10 -> 8 -> 6; deixar vencer fechou aos 20s com banco 0 e a janela
seguinte durou 10s. O bug achado: a janela vencida fechava por
RitualFreeze.thaw ANTES de TurnPhase cobrar — por isso on_window_closed é
chamado do thaw (kind "reveal") e enforce() tem a rede _settle_unpaid.

ONDE NÃO VALE
- Partida guiada (MatchConfig.simplified_run): a aula tem ritmo próprio e
  segura a janela por conta dela (_coach_holding).
- TurnPhaseTuning.enabled = false (sem separação de fases não há janela).
- No 3x (fast_scale) a janela inteira encolhe; o banco conta em segundos de
  1x (divide pela escala) pra não virar uma conta diferente por velocidade.
```

<a id="note-commit"></a>
## `note_commit`

```
Chamar ANTES de fechar a janela: a conta lê TurnPhase.elapsed(), que zera
junto com reveal_started_ms. Por isso commit_now nota o banco antes de
carimbar _local_commit_beat, e _close_window/_enforce_window_deadline
chamam on_window_closed antes de zerar reveal_until_ms. Uma vez por time
por virada (_commit_beat). Só host/solo — no cliente o banco chega pronto
no retrato (net_state), igual às cargas de INTERROMPER.
```

<a id="enforce"></a>
## `enforce`

```
Todo quadro, de TurnPhase.tick. HOST: pra cada time que precisa entregar e
ainda não entregou, elapsed >= personal_total -> commit_now (o próprio) ou
NetMatch.force_client_pass (o cliente: vale como "PASSEI"; a ordem que ele
já tinha selado continua em _pending_client_intent e entra no commit).
CLIENTE: só o próprio lado, commit_now -> client_send_pass. Os dois caminhos
podem disparar pro mesmo time; _client_commit_beat e _local_commit_beat
deduplicam por virada. A aula da primeira partida segurando a janela
(holding_time) suspende a cobrança.
```

<a id="tuning"></a>
## `tuning`

```
enabled        true
base_seconds   14.0   segundos normais
max_seconds    10.0   teto do banco (janela máxima = 24s)
start_seconds  10.0   com quanto se começa
Nada foi jogado ao vivo — ver [[feedback_no_game_testing]].
```


## removido-2026-09-22

O **botão 1x/3x** (`MatchHUD.tscn#SpeedToggle`, o atalho de gamedev no rodapé) e
a **barra de tempo da virada** (`TurnBarBg`/`TurnBarFill`, os 720px no rodapé)
foram REMOVIDOS a pedido do usuário ("não usamos mais isso"). Saiu junto tudo
que só existia por causa deles:

- `game.GAME_SPEED_FAST`, `game.REVEAL_FAST_SCALE`, `game.TURN_BAR_WIDTH`
- `MatchUI._toggle_debug_speed()` e o fio do botão em `_make_ui`
- `CombatPhase.turn_bar_fraction()` (`beat_progress()` FICOU — é a barra de
  cast do ritual, ver RitualLabels._project_progress_ratio)
- `TurnPhase.window_scale()` e `TurnPhaseTuning.fast_scale`
- `DecisionBank._scale` e a chave de rede `db_sc`; `on_window_opened()` não
  recebe mais escala. O banco já contava em segundos de 1x, e a janela nunca
  acelerou — o SPEED2X só vale dentro do combate.

O que FICOU: o botão **SPEED2X** (`MatchHUD.tscn#Speed2x`, ao lado da
RightDock), `game.speed_multiplier`, `GAME_SPEED_2X` e `Speed2xVote`. E
`beat_left`/`BEAT_LENGTH`, que continuam sendo regra (combate, guarda do
INTERROMPER, Turno Zero) — só o desenho da barra saiu.
