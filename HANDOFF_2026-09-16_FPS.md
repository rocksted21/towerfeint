# HANDOFF 2026-09-16 — Queda de FPS no late game

Auditoria + correções feitas numa sessão só. Tudo medido no Mac M4 do usuário,
em CÓPIAS do projeto (o editor aberto não foi tocado). Nada foi jogado por um
humano ainda, e o online não foi testado em duas máquinas.

---

## 1. Resumo em uma tela

| cena de teste: 13 torres (níveis 1/2/3 e variantes), ~85 tropas, virada 22-30 | FPS mediano | draws |
|---|---|---|
| antes de tudo | **10,6** (mín 7,5) | ~7.100 |
| depois das correções de tropa (escolta, reescaneio, grid) | 21,7 | ~7.200 |
| depois do rastro da marcha reescrito (estado atual) | **38-44** | **~3.300** |

- O relato era "16 FPS na virada 25, log com 6.859 draws". A bancada reproduziu
  exatamente isso (7-18 FPS, ~7.000 draws).
- Na mesma cena, **o jogo ficou ~4x mais rápido**. Com menos tropas deve bater no
  teto de 60.
- Online: o retrato do host chegava a **2,5 segundos e 96 MB** num único
  retrato; agora **2-3 ms e ~100 KB**.

### O que é "ms" (pra ler este documento)

`ms` = milissegundos que o computador leva pra montar **um** quadro.
- 60 FPS = cada quadro pronto em **16,7 ms**.
- 30 FPS = 33 ms. 10 FPS = 100 ms.
- Então "a escolta gastava 20 ms" quer dizer: sozinha ela comia mais que um
  quadro inteiro de 60 FPS.

### O jogo está funcionando?

Nas verificações automáticas, sim (detalhe na seção 5): as 4 bancadas de
`tests/` e o `net_flow_test` dão o mesmo resultado antes e depois; partidas
aceleradas (orc×vampiro e infernal×slime) rodam sem nenhum `SCRIPT ERROR`.
**Falta**: uma partida jogada de verdade (solo, até o late game) e um teste
online em 2 aparelhos.

---

## 2. Causas encontradas (medidas, em ordem de tamanho)

A queda vinha de **CPU em GDScript** (~85% da thread principal, medido com o
`sample` do macOS). Render/GPU, partículas, física e torres eram pequenos.

| causa | custo antes (~85 tropas) | status |
|---|---|---|
| **Escolta** (`TroopEscort.plan_for`): 2 varreduras + sort da lista inteira, por tropa de alcance, todo quadro | 13-22 ms | corrigido |
| **Rastro da marcha** (`march_wear_layer.gd`): até 4.000 pontos envelhecidos todo quadro + 4.000 `draw_rect` | ~13 ms + 4.000 draws | corrigido |
| **Espiral dos caches por tempo**: buscas guardadas por 0,1-0,3 s vencem TODO quadro quando o FPS < 10 (`_move_troops` 4,5 ms com cache x 110 ms sem) | até 100 ms | corrigido (piso de quadros) |
| **`same_grid`** chamada ~20 mil vezes/quadro a 2 µs | ~40 ms espalhados | reduzido (0,9 µs) |
| **Vaga 1x1** (`_slot_taken` dentro de laços O(n²): `_is_engaged`, `_troop_is_blocked`, `_has_open_combat_slot`) | ~3-5 ms hoje | **pendente** |
| Retrato online com tropa dentro de tropa (`_dodge_decision_blocker`, `_target_decision_enemy`) | até 2,5 s por retrato | corrigido |

A relação com o "combate 1x1" é real, mas parcial: a **escolta** e os **caches
da vaga 1x1/mira** entraram junto com ele (14-15/09). O **rastro** é mais antigo
(08/09) e virou custo alto com muita tropa.

O que **não** era a causa (medido): partículas, física dos corpos de tropa,
animações, `tower_level_fx`, o Vigia Cruzado (suporte entre faixas, ~0,2 ms),
torres atirando (~1 ms), camadas de HUD (<1 ms).

---

## 3. O que foi mudado (arquivo por arquivo)

### Online
- `scripts/net/net_match.gd` — `_SKIP_KEYS` virou **Dictionary** (busca O(1))
  e ganhou todos os caches de decisão da tropa, que só o host usa:
  `_dodge_decision_*`, `_target_decision_*`, `_engaged_*`, `_movement_blocked_*`,
  `_ranged_exists_*`, `_ranged_blocked_*`, `_combat_slot_retry_at`,
  `_lane_lock_reported`, `_flank_decision_next_at`, `_post_steal_next_check_at`,
  `_escort_gen`, `_escort_plan`, `_grid_gen`, `_grid_idx`, `_grid_home`.
  Nota nova: `docs/notas/net__net_match.md#skip-keys`.

### Tropas
- `scripts/troops/troop_escort.gd` — `plan_for` agora lê uma **tabela montada 1x
  por quadro** (agrupa por time+lane+grid, ordena, busca binária). A conta antiga
  ficou como `_plan_for_scan` (usada pra tropa que nasce no meio do quadro).
  Conferido: resultado idêntico em 240/240 tropas.
  Nota: `docs/notas/troops__troop_escort.md#tabela-por-quadro`.
- `scripts/troops/troop_targeting.gd` — `begin_frame()` chama
  `TroopBandLock.begin_frame()` e `TroopEscort.begin_frame()` (invalida os caches
  por quadro).
- `scripts/troops/troop_band_lock.gd` — `grid_index` guarda o resultado por
  quadro (valida `home_band`; elite solta nunca entra no cache).
  Nota: `docs/notas/troops__troop_band_lock.md#grid-por-quadro`.
- `scripts/troops/troop_attack_stagger.gd` — `frame_delta` + `scan_interval()`:
  nenhuma busca por tropa volta antes de N quadros.
- `scripts/troops/attack_stagger_tuning.gd` + `tuning/attack_stagger_tuning.tres`
  — knob novo **`min_frames_between_scans = 4`** (0 desliga).
  Nota: `docs/notas/troops__attack_stagger_tuning.md#min-frames-between-scans`.
- `scripts/troops/troop_combat.gd` — grava `TroopAttackStagger.frame_delta` no
  topo de `_troops_fight`.
- `scripts/troops/troop_pathing.gd` — o alinhamento com o inimigo usa o mesmo
  piso de quadros.

### Rastro da marcha
- `scripts/rendering/march_wear_layer.gd` — reescrito: grid denso
  (`PackedFloat32Array`/`PackedColorArray`) + **uma `ImageTexture`** em vez de
  um Dictionary e um `draw_rect` por ponto; sumiço e freio rodam 10x/s.
  Visual conferido pixel a pixel contra a versão antiga.
  Nota: `docs/notas/rendering__march_wear_layer.md#grid-e-textura`.
- `scripts/rendering/march_wear_tuning.gd` + `tuning/march_wear_tuning.tres`
  (pedidos do usuário nesta sessão):
  - knob novo **`max_tropas_pisando = 20`**: só as 20 tropas que entraram POR
    ÚLTIMO deixam pisada ("vai renovando"); 0 = todas.
  - sumiço pela metade: pisada ~23 s (era ~47 s), mancha ~80 s (era ~2 min 45 s).
  Nota: `docs/notas/rendering__march_wear_tuning.md#max-tropas-pisando`.

### Bancadas novas (tools/)
- `tools/FieldStress.tscn` — campo cheio dos dois lados. Ver seção 6.
- `tools/MicroBench.tscn` — custo por chamada + conferência da escolta.

### Não mexido por esta sessão
`scripts/rendering/build_focus*.gd` e suas notas mudaram hoje às 08:49 por
outra sessão/usuário — não é deste trabalho.

---

## 4. Mudanças de comportamento que dá pra notar

1. **Escolta decide com as posições do começo do quadro** (1 quadro de atraso).
2. **Com FPS baixo** (ou no 3x) as decisões de vaga/mira/desvio ficam mais
   espaçadas: nunca antes de 4 quadros. A 60 FPS no 1x não muda nada; no 3x as
   buscas de 0,1 s viram 0,2 s de jogo.
3. **Rastro**: só as 20 tropas mais novas pisam, e tudo some na metade do tempo.
   Quais grãos fracos de poeira sobrevivem ao freio de 4.000 mudou um pouco.
4. **Online**: o cliente para de receber os caches de decisão — ele não simula,
   então não deveria sentir nada, mas **precisa de teste em 2 aparelhos**.

---

## 5. Como foi verificado

Tudo em clone APFS do projeto (ver seção 6), nunca no projeto aberto.
- `tests/troop_avoidance_runtime_probe.tscn`, `tests/ranged_support_slot_probe.tscn`,
  `tests/tower_symmetry_runtime_probe.tscn`, `tests/particle_effects_governor_probe.tscn`:
  **PASS antes e depois**. (No detour probe a tropa termina em x=5,42 em vez de
  4,99 — o probe usa quadros de 0,1 s, então o piso de reescaneio entra; continua
  passando.)
- `tests/net_flow_test.gd`: **"RESULTADO: TUDO OK"** antes e depois, números iguais.
- `tools/SmokeRun.tscn` orc×vampiro e infernal×slime (45 s em 8x, viradas
  22→29): **0 SCRIPT ERROR** antes e depois.
- `tools/MicroBench.tscn`: escolta tabela x varredura idêntica (40/80/120 tropas).
- Rastro: comparação pixel a pixel antiga x nova com a mesma sequência de
  pisadas e mortes.
- Os 3 `SCRIPT ERROR` de `orbit_eye.gd:80` que aparecem na FieldStress já
  existiam: são artefato de bancada (raiz da cena é `Node`).

**NÃO verificado**: partida jogada por humano; web/celular; online com 2 aparelhos.

---

## 6. Como medir (receitas que funcionaram)

### Não abrir o projeto do editor: usar um clone
O editor fica aberto o dia todo; uma 2ª instância no mesmo projeto pode
corromper `.godot/global_script_class_cache.cfg`. Clone APFS é instantâneo e
não gasta disco:

```bash
cp -cR "new-game-project" /tmp/tf_clone
sed -i '' 's/^config\/name="Tower Feint"/config\/name="Tower Feint PerfClone"/' /tmp/tf_clone/project.godot
```

(o `config/name` trocado separa o `user://`; copie os `.cfg` do
`~/Library/Application Support/Godot/app_userdata/Tower Feint/` pra pasta
`Tower Feint PerfClone` se quiser as mesmas preferências).

Binário: `~/Library/Application Support/Steam/steamapps/common/Godot Engine/Godot.app/Contents/MacOS/Godot`

### FPS de campo cheio
```bash
"$G" --path . --rendering-driver metal res://tools/FieldStress.tscn -- orc vampire 42 22 ts=1 vsync=0 alvo=40
```
Olhar a mediana do `fps` das linhas `PERF` depois de `t=12s`. A quantidade de
tropa varia entre rodadas — compare 2 rodadas de cada lado. `prof=1` liga o
cronômetro por bloco (`PROF`), `rede=1` mede o retrato online, `sem=...` desliga
grupos de nó. Pra A/B de um sistema, acrescente `enabled = false` no `.tres` dele.

### Custo por chamada
```bash
"$G" --headless --path . res://tools/MicroBench.tscn -- 80
```

### Achar custo ESCONDIDO fora do laço da partida
O `MatchLoopProfiler` só cronometra `match_loop.process` e algumas camadas. Foi
assim que o rastro passou despercebido. Dois jeitos que funcionaram:
1. No clone, embrulhar TODO `func _process/_physics_process/_draw` de
   `scripts/` e `scenes/` com `Time.get_ticks_usec()` e somar por arquivo.
2. `sample <pid> 8 -file saida.txt` (macOS) com a partida rodando: mostra quanto
   da thread principal está em GDScript x física x render (binário sem símbolos,
   só dá a proporção).

---

## 7. O que falta fazer (prioridade)

1. **Jogar**: uma partida solo até a virada 25-30 no Mac e uma no celular (web),
   olhando FPS. Se algo ficou estranho, os knobs pra voltar ao antigo são
   `min_frames_between_scans = 0` e `max_tropas_pisando = 0`.
2. **Online em 2 aparelhos**: confirmar que a marcha/combate do cliente continua
   igual e que o lag de combate sumiu (o retrato gigante afetava o host).
3. **Próximo ganho de FPS** (medido na versão atual, ~85 tropas):
   - `move:drift` ~8 ms — separação entre corpos (`TroopPathing._apply_wide_separation`,
     varre a lista inteira por tropa) e alinhamento (`_wide_converge_offset`).
     Ideia: índice por quadro de tropas por (time, lane, grid) ordenadas por x,
     e só olhar vizinhos dentro de 16 px.
   - `troops:sync_visuals` ~7 ms — `_update_troop_visual_node` por corpo
     (~40 µs cada) e `_refresh_blocked_visual`, que roda o `_troop_is_blocked`
     O(n²) SÓ pra escolher a pose idle (poderia reaproveitar `_movement_blocked_cache`).
   - Vaga 1x1 ~3-5 ms — tabela por quadro de "quem é dono da vaga de cada
     inimigo". CUIDADO: dentro do quadro as travas (`combat_target_lock`,
     `attack_locked_enemy`) mudam enquanto o combate roda; cache ingênuo reabre
     o bug do 2x1. Precisa de conferência par a par contra `_slot_taken` atual.
   - `fight:targeting` ~4 ms.
4. **Draws ~3.300**: ~2.700 já existiam com o campo vazio (quadrantes de tile do
   chão/torres). Não pesa no Mac; vale olhar se o celular sofrer.
5. **Bugs pequenos vistos no log** (não corrigidos, não pesam em FPS):
   - `performance_governor.gd::_on_scene_changed` espera 1 argumento e o sinal
     `scene_changed` manda 0 → erro a cada troca de cena.
   - `scenes/torres/Torre_Vampire_MeleeBase_Nivel2.tscn` aponta pra
     `tilesets/torres_recorte/Torre_Vampire_MeleeBase_Nivel2/tile_001.png`, que
     não existe (erro quando o vampiro evolui a porrada).
   - `scripts/towers/orc_tower.gd:387` — `is_connected` com callable nulo (~1x/s).
   - Algumas tropas pedem `run_attack_side/up/down` sem ter o clipe.
   - `tests/arcane_feint_logic_test.gd` continua desatualizado desde a quebra
     modular (já era conhecido).
6. **Processos órfãos**: dois Godot headless de sessões antigas estavam rodando
   (PIDs 97746 — `TowerVisualProbe`, ~50% de CPU desde 15/09 02h — e 89178). As
   cenas deles nem existem mais. Comem CPU e distorcem medição:
   ```bash
   kill 97746 89178
   ```

---

## 8. Regras pra não regredir

- **Cache novo no dicionário da tropa** que guarde outra tropa (Dictionary) ou
  carimbo de tempo local → **entra em `NetMatch._SKIP_KEYS` no mesmo commit**.
- **Cache por TEMPO não segura custo por quadro.** Toda busca O(n²) nova por
  tropa deve usar `TroopAttackStagger.next_scan_at` / `scan_interval` (que já
  aplicam o piso de quadros).
- **Nada de varrer `game.troops` dentro de função chamada por tropa, por quadro**
  sem cache por quadro — foi exatamente o caso da escolta.
- **Medir antes de mexer**: as tentativas de 14/09 (cache de faixas, sub-trilho)
  foram feitas por leitura de código e não pegaram a causa principal.

---

## 9. Números de referência (A/B desta sessão, mesma bancada)

| rodada | tropas | FPS mediano |
|---|---|---|
| base | ~80 | 10,6 |
| escolta OFF | ~85 | 19,1 |
| desvio OFF | ~90 | 7,6 |
| escolta + desvio OFF | ~88 | 17,0 |
| base, alvo=20 | ~45 | 30,9 |
| base, alvo=10 | ~30 | 46,9 |
| escolta em tabela + piso de quadros | ~85 | 21,0 |
| + grid por quadro (versão aplicada) | ~90 | 21,7 |
| aplicada, rastro OFF | ~80 | 48,8 |
| aplicada, rastro reescrito | ~85 | 35,1 |
| **final** (rastro 20 tropas + sumiço pela metade) | ~80 | **37,6 / 43,7** |

Microbancada (`_move_troops`, 80 tropas): caches válidos 4,5 ms; todos vencidos
110 ms antes → 62 ms agora (a espiral agora é bloqueada pelo piso de quadros).
Rastro na microbancada (85 tropas, 30 FPS): 12,8 ms → 2,0 ms por quadro.
