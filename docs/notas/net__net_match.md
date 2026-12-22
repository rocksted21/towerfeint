# Notas de `scripts/net/net_match.gd`

<a id="skip-keys"></a>
## `_SKIP_KEYS` — caches de decisão da tropa fora do retrato (2026-09-16)

Auditoria de FPS (bancada com 12 torres e ~80 tropas): o retrato do host
chegou a **2,5 s e 96 MB** num único `build_snapshot()`, com uma tropa sozinha
pesando 7 MB depois de `_sanitize`.

Causa: os caches por tempo da vaga 1x1 e da mira (2026-09-15) passaram a guardar
OUTRA tropa dentro do dicionário da tropa — `_dodge_decision_blocker`
(TroopBandDodge) e `_target_decision_enemy` (TroopTargeting). O `_sanitize`
entrava nessa tropa, que guardava a dela, e assim por diante até
`_MAX_SANITIZE_DEPTH` (12). É o padrão 6 do checklist online do CLAUDE.md, e a
mesma coisa que já tinha acontecido com `attack_locked_enemy` (ver
net__net_match_tuning.md#snapshots-per-second).

O que entrou na lista:
- as duas referências acima;
- os escalares de cache (`*_cache`, `*_next_scan_at`, `_combat_slot_retry_at`...):
  o cliente não simula, e os carimbos de tempo mudam a 5-10 Hz — mandavam a
  tropa inteira de novo no diferencial a cada retrato;
- `_escort_gen`/`_escort_plan` (tabela da escolta, ver
  troops__troop_escort.md#tabela-por-quadro) e `_grid_gen`/`_grid_idx` (ver
  troops__troop_band_lock.md#grid-por-quadro).

A lista virou Dictionary: `str(key) in _SKIP_KEYS` roda por chave, por tropa,
a cada retrato; em Array era busca linear em ~60 strings.

**Regra pra quem criar cache novo na tropa:** se o valor é Dictionary de outra
tropa ou carimbo de tempo local, ele entra aqui no mesmo commit.

**E se o cache MUDAR DE NOME, a lista muda junto** (2026-09-17): quando
`TroopPathing._apply_wide_separation` virou o módulo `TroopSeparation`, as duas
chaves dele passaram de `_wide_separation_push`/`_wide_separation_next_scan_at`
pra `_sep_push`/`_sep_next_scan_at` e ninguém mexeu aqui. A lista seguiu
pulando dois nomes mortos, e as chaves vivas voltaram a viajar por tropa a cada
retrato — `_sep_push` é Vector2 e `_sep_next_scan_at` é float, os dois em
`_PLAIN_TYPES`, então passam pelo `_sanitize` sem reclamar de nada. Uma entrada
morta aqui não dá erro, não dá aviso e não aparece em playtest: só engorda o
diferencial em silêncio. Ver troops__troop_separation.md#nomes-das-chaves.

Não testado em duas máquinas.

## jitter-buffer

**Refeito em 2026-09-23 — agora mora em `scripts/net/net_troop_buffer.gd`.**
Ver docs/notas/net__net_troop_buffer.md#cabecalho (por que a versão de
2026-09-22 ainda engasgava e como é agora).

Resumo: o host carimba o retrato com `hms`; o cliente guarda uma amostra por
tropa por pacote e desenha no relógio do HOST, atrasado, entre as duas
amostras que cercam o instante. `_interpolate_troop_positions` só chama
`_troop_buffer.advance()` uma vez e `_troop_buffer.apply()` por tropa, depois
a coleira da faixa (`TroopBandLock`).

`interp_buffer_enabled = false` volta ao alcance exponencial antigo
(`_interpolate_troop_positions_chase`, que ainda lê `_net_x`/`_net_offset`),
pra comparar no celular sem reexportar.

<a id="fx-pendentes"></a>
## fx-pendentes (2026-09-23)

Bug achado junto com o buffer: `vfx`/`sfx` são por pacote (o host zera a
lista a cada retrato), mas o cliente só tocava `_latest["vfx"]` UMA vez por
quadro. Em rajada (2-3 pacotes no mesmo quadro, comum no Wi-Fi de celular)
os efeitos e sons dos primeiros pacotes eram sobrescritos e nunca tocavam —
projétil que não aparece, som de tiro que falta.

Agora `_on_snapshot_received` junta os de CADA pacote em `_pending_vfx`/
`_pending_sfx` (`_queue_fx`) e `client_process` toca a fila inteira. Teto de
3 retratos de efeitos por quadro (3 x `max_vfx_per_snapshot`), guardando os
mais novos, pra uma volta de engasgo longo não despejar tudo num quadro só.

## Duração dos projéteis em VFX

`record_projectile(..., travel_time)` pode incluir `dur` no evento `proj`.
O cliente usa esse prazo no tween visual quando o host calcula o voo por
velocidade; os demais tiros continuam usando a metadata da cena ou o prazo
padrão de projétil.

<a id="ficha-e-reta-final"></a>
## FICHA DO RIVAL + RETA FINAL no retrato (2026-09-23)

```
Padrão 1 da checklist (estado que só o host tem): BluffRecord e
InterruptFinalStretch entram no build_snapshot e no _apply_snapshot pelo par
net_state / load_net_state.
  br_bl / br_rl                   MENTIRAS resolvidas de cada time
  br_bc / br_rc                   célula da última mentira ([x, y]) — origem do efeito
  ifs_beat                        virada em que a RETA FINAL fechou

E o host VALIDA: intenção "interrupt" do cliente com a reta final fechada é
descartada logo depois da checagem de virada — antes de qualquer caminho
(fila do ultimate, investida direta ou _pending_client_intent). Se ficasse só
no _translate_intent, a intenção guardada seria re-traduzida no commit da
virada seguinte, com a trava já aberta, e viraria uma interrupção atrasada.

Janela conhecida: entre o host fechar e o retrato chegar, o botão do cliente
ainda está aceso; o clique é descartado sem aviso (o cliente vê "INTERROMPER
enviado."). NÃO TESTADO AO VIVO em 2 máquinas.
```

## `_free_grid_idx` / `_free_grid_next_scan_at` no `_SKIP_KEYS` (2026-09-28)

Cache por tempo da grid da ELITE (TroopBandLock.grid_index, reamostra a cada
0,3 s) estava viajando no retrato: o carimbo mudava 3x/s por elite e mandava a
tropa inteira no diferencial. Mesma regra do `skip-keys` acima.

<a id="referencia-2026-09-30"></a>
## REFERÊNCIA 2026-09-30 — herói em campo liso no cliente (aprovado)

Relato: no CLIENTE o Gorlas no TAMBOR (e no ULTIMATE) virava pra trás por 1
quadro várias vezes seguidas; a volta pra base andava "bugada". A Lumali
parecia perfeita (ela vai a UM ponto, conjura parada e volta — a direção
vem das pontas, nunca do passo quadro a quadro). O usuário aprovou o
resultado jogando ("melhorou bem o cliente").

Cópia dos arquivos aprovados: `../backups/netmatch-referencia-2026-09-30/`
(com LEIA-ME). A de 09-28 continua sendo a referência das tropas e do 2x.

### Como foi medido (e como medir de novo)

Bancada `tools/NetDuo.tscn`: dois clones APFS do projeto, cada um com
`config/name` próprio, entram na FILA RANQUEADA do relay e jogam host +
cliente de verdade, os dois de Gorlas. O cliente pede SKILL e ULTIMATE pelo
caminho real (`client_send_*`); cada lado grava por quadro o corpo dos
heróis em CSV. Receita completa na memória `reference_bancadas_que_rodam`
e no cabeçalho de `tools/NetDuo.gd`. Leitura:
`python3 tools/netduo_analisa.py <csv do host> <csv do cliente>`.

| trecho (herói vermelho, visto no cliente) | antes | depois | host |
|---|---|---|---|
| tambor: viradas do sprite / de 1 quadro | 119 / 65 em 227 quadros | 2-4 / 0 | 0 / 0 |
| ultimate marchando: viradas / de 1 quadro | 221 / 121 | 0 / 0 | 0 / 0 |
| volta da skill: altura | degrau de ~2 px a cada 3-5 quadros | contínua | contínua |
| ultimate andando em pose parada | até 44 quadros seguidos | 2-3 | 5-8 |
| chegada em casa | corpo congela até 0,5 s + 1 quadro na célula velha | troca direta | troca direta |

### Os 4 furos (todos só no cliente) e onde está cada conserto

1. **Virada de 1 quadro por retrato** — `HeroLaneUnit._lane_movement_vector`
   guardava o passo anterior em `game.hero_animation[team].lane_motion_pos`,
   e `hero_animation` VIAJA no retrato. A cada retrato (15/s) o "passo
   anterior" virava a posição do HOST, ~110 ms à frente do corpo desenhado
   (buffer de interpolação) → passo negativo → sprite virado 1 quadro.
   Conserto: memória local `HeroLaneUnit._motion` + folga
   (`MOTION_DEADBAND` 0,04 célula, `MOTION_HOLD` 0,2 s).
   Ver heroes__hero_lane_unit.md#passo-com-folga.
2. **Descida/volta em degraus (GERAL)** — o `NetTroopBuffer` suavizava
   `x`/`wide_offset`, mas `lane` chegava crua a 15/s e adiantada. Em
   `intro` walking_in/reviving, `outro` entering_cave e na volta da skill
   (`hero_skill_returning`), `lane` é fileira absoluta que anda. Conserto: o
   buffer interpola a FILEIRA DE DESENHO em `troop["_net_row"]`, lido
   primeiro por `match_geometry._troop_visual_row`. Vale também pra torre
   enviada, zumbi do vampiro e caverna do orc.
   Ver net__net_troop_buffer.md#fileira-livre.
3. **Ultimate deslizando em idle** — `_is_marching` perguntava
   `_is_engaged`/`_troop_is_blocked`, que dependem de vizinhança, vagas e
   caches que só o host mantém. No cliente a pose agora segue o passo do
   corpo desenhado (`_motion.dir`); descida e skill mantêm o teste próprio.
4. **Chegada em casa** — o host tira a tropa-herói do retrato, mas o cliente
   só soltava o corpo na varredura de `sweep_seconds` (0,5 s): o corpo
   ficava parado e o herói do tabuleiro nascia 1 quadro na célula velha
   (`_place` tinha escrito `red_cell`). Conserto: `_reconcile_troops` chama
   `HeroLaneUnit.client_drop` no mesmo retrato.

### Se voltar a dar problema — o que conferir, nesta ordem

- **Sprite do herói piscando de lado no cliente:** alguém voltou a guardar
  estado "do quadro anterior" num dicionário que viaja no retrato
  (`hero_animation`, a própria tropa sem `_SKIP_KEYS`)? `grep lane_motion_pos`
  tem que dar vazio. `_motion` precisa zerar em `adopt`/`_finish`/
  `client_drop` e nos ramos de descida/volta.
- **Descida/volta em degrau ou com tranco no começo:** `row_fn` ligado em
  `net_match.setup`? O estado novo que mexe em `lane` sozinho está em
  `NetTroopBuffer.free_lane`? (Estado novo de "andar fora da lane" que não
  entrar lá volta a andar em degrau no cliente.)
- **Herói andando em idle no cliente:** `_is_marching` no cliente não pode
  voltar a perguntar briga/bloqueio.
- **Corpo parado perto de casa / piscada na célula velha:** `client_drop`
  ainda é chamado no laço de remoção do `_reconcile_troops`?
- Rodar a NetDuo antes/depois e comparar os números da tabela acima.

### Conhecido e NÃO mexido

- Fim do ULTIMATE: o herói TELEPORTA pra casa (e no começo, pra célula de
  entrada) — no HOST também, é o design atual, não furo de cliente.
- No cliente o corpo do herói espera ~110 ms no primeiro ponto da descida
  (é o atraso do buffer, igual pra toda tropa) e vira pra casa 2-3 quadros
  antes do corpo começar a voltar (a marca de "voltando" chega crua).

Não testado nos celulares (LG G6 + A7) — só nas duas instâncias do Mac.
