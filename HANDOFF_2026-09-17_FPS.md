# HANDOFF 2026-09-17 — Caça aos 60 FPS (continuação do de 16/09)

Meta do usuário: **"jogo pixel art não pode ficar abaixo de 60 FPS"**.
Tudo medido no Mac M4 dele em CÓPIA do projeto (o editor aberto não foi tocado),
e o que vale de verdade veio da placa MEM PROBE **no celular dele**.

---

## 1. O FATO QUE ORIENTA TUDO

**No MacBook está bom. Cai no celular (build web, itch.io) e no Windows.**

Leituras do celular dele (placa MEM PROBE, print real):

| virada | draw | fps | quadro | rcpu | rgpu |
|---|---|---|---|---|---|
| 00/01 (campo vazio) | 3102 | 7-30 | 33 ms | 3-4 | **0,0** |
| 11 | 3491 | 14-21 | 38 ms | 5-7 | **0,0** |
| 13 | 3292 | 16 | 34 ms | 4,0 | **0,0** |
| 15 (briga cheia) | 3362 | 18 | 41 ms | 5,0 | **0,0** |

E os blocos do laço, na virada 11:

```
11.74 ms  troops:move
 5.42 ms  troops:sync_visuals
 3.01 ms  fight:targeting   (DENTRO do troops:move)
 1.67 ms  move:drift        (DENTRO do troops:move)
```

**Conclusões provadas:**
1. **Não é render.** `rgpu` = 0,0 sempre; `draw` quase parado do começo ao fim
   (3102 → 3362). Só 4-7 dos 34-41 ms são entrega de desenho.
2. **É CPU de GDScript** — ~30 ms dos 34-41.
3. **O campo vazio está BEM.** O `quadro 33` do início é o teto de
   `max_fps 30` das Opções, não custo. O laço ali é ~1 ms.
4. **O aparelho cobra ~7x.** As mesmas 24 tropas custam **2,4 ms no M4** e
   **17 ms no celular**. Não é que o código faça demais para 24 tropas.

---

## 2. DESCARTADO COM MEDIÇÃO (não repetir)

| hipótese | como caiu |
|---|---|
| **Pareamento de tropas** (o suspeito inicial) | A/B: desligado o quadro fica MAIS LENTO (86 vs 80 ms). É O(1) por quadro, como a nota prometia. |
| Render / draw calls / GPU | `rgpu` 0,0 e `draw` parado no aparelho dele. |
| Export web com debug ligado | Ele não usa mais essa opção. |
| `quadrante_de_render = 4` do terreno | É resto morto (existia pro orçamento de luz, arrancado em 10/09), mas subir pra 16 derruba a estimativa de 748→124 quadrantes e **não muda o draw medido**. Baixa prioridade. |
| Memória da vaga por quadro | Acertava **7%**. Quadro não mudou (44,9 vs 45,2 ms = ruído). Removida. |
| Janelar `_slot_taken` pelo x | **QUEBRA A REGRA**: os ramos de trava (`combat_target_lock`, `attack_locked_enemy`, vaga de costas) contam ANTES da peneira de x, então cortar virava 2x1. Revertido. |

---

## 3. O QUE FOI MEXIDO (tudo com knob de revert)

### Índice de vizinhos — `docs/notas/troops__troop_neighbors.md`
`scripts/troops/troop_neighbors.gd` (novo) + `troop_neighbors_tuning`.
Agrupa `game.troops` por time+lane (e uma coluna com todo mundo), ordenada por
x, 1x por quadro; cada pergunta "quem está perto" lê só a faixa por busca
binária. **Não decide nada** — todo filtro antigo fica no chamador, então a
resposta é idêntica. Lêem daqui: `TroopSeparation._scan` (o maior ganho),
`TroopReach` (5 laços), `TroopPathing._has_open_combat_slot`,
`TroopBandDodge._enemy_ahead`.
Revert: `tuning/troop_neighbors_tuning.tres` → `enabled = false` (conferido:
reproduz o baseline).

### Mira — `troop_targeting.gd`
8 laços tinham o filtro CARO (`_direct_troop_combat_allowed`, ~2 µs, é ela que
mede lane+grid) rodando ANTES da comparação de x (~0,1 µs), que derruba quase
todos. Invertido. Predicados puros e independentes: mesma resposta, mesma ordem.

### Desenho de tropa — `docs/notas/troops__troop_visuals.md`
1. **Saída rápida dos status** (`#saida-rapida-dos-status`): 11 sincronizações de
   efeito rodavam por corpo/quadro fazendo busca de nó por nome pra descobrir
   que não havia nada a fazer. Carimbo `META_TEVE_EFEITO`.
2. **Decisão de animação a 10 Hz** (`#decisao-de-animacao`, pedido explícito
   dele): a cadeia de ~25 `if/elif` que escolhe clipe e direção virou
   `_decide_animation` + `_animation_plan` (prazo + cache na TROPA, não no
   corpo). **Golpe e dano refazem NA HORA** — é onde 100 ms apareceriam.
   Revert: `decisao_animacao_hz = 0`.

### Rede — `net_match.gd`
`_SKIP_KEYS` ganhou `_nb_index/_nb_gen` e `_anim_plan*` (caches locais).

### MEM PROBE — `docs/notas/ui__mem_probe.md`
A placa agora mostra `tropas N  CORPOS M`, `quadro / rcpu / rgpu` e os **5
blocos mais caros do laço**. É o que transformou o celular em bancada.
**`Performance.TIME_PROCESS` não serve e não deve voltar**: inclui a espera do
vsync (acusou 17,3 ms num quadro de 16,7 cujo laço custava 1,8 ms).

### Números (MicroBench, M4)
| | antes | depois |
|---|---|---|
| custo de 1 corpo desenhado | 24,9 µs | **13,8 µs** |
| `TroopSeparation` | 132 µs | **45 µs** |
| bloco `move:drift` (80 tropas) | 11,2 ms | **4,5 ms** |
| `_sync_troop_visuals` (24 tropas) | 1,02 ms | **0,79 ms** |
| quadro pior de tropa (80 tropas) | 56,3 ms | **48,1 ms** |

---

## 4. ARMADILHAS DE BANCADA (custaram metade da sessão)

1. **`tools/SmokeRun.gd` congelava pra sempre** — a faixa de virada fica em
   `PHASE_ANNOUNCE` reafirmando `Engine.time_scale = 0` TODO quadro até alguém
   confirmar o modal, e a bancada só ESCONDIA o modal. `delta = 0`, `t=0s`
   eterno, nenhuma linha PERF. Parecia "travou depois de semear as torres".
   **Consertado** (`on_intro_confirmed()` + `_finish_reveal()`). Toda medição de
   FieldStress/PerfProbe a partir da virada ~22 estava impossível antes disso.
2. **`tools/MicroBench.gd` empilhava as tropas em x 3..8** (5 das 11 colunas).
   Nessa densidade uma janela de vizinhos não filtra nada. Agora aceita a
   largura: `res://tools/MicroBench.tscn -- 24 11`. **Medir sempre com 11.**
3. **A MicroBench cria tropa SEM FUSÃO** — 1 corpo por tropa. Então ela **não
   testa grupo**. Qualquer conclusão sobre "corpos por grupo" tirada dela é
   inválida (eu errei isso e afirmei "2,5-3 corpos por grupo" sem base).
4. **A FieldStress/ApproachRun não encosta os dois exércitos** — o turno só vira
   quando a última tropa morre, e sem tropa não há turno. `_slot_taken` chega a
   ter ZERO chamadas nela. **Não tire conclusão de combate dessas bancadas.**
5. **Godot zumbi**: havia duas bancadas de sessões antigas rodando há 2 dias e
   meio, uma com 26 HORAS de CPU (`TowerVisualProbe.tscn`). Sempre
   `ps aux | grep -i godot` antes de medir — e matar as suas depois.
6. `orbit_eye.gd` reclamando de `Node`/`Node2D` é artefato das bancadas (a raiz
   é um `Node`), não bug do jogo.

---

## 5. SUSPEITA PRA SEGUIR (em ordem)

### 5.1 `troops:move` — 11,74 ms, INTOCADO
É o maior bloco do aparelho dele e eu não mexi nele hoje. Dentro dele:
`fight:targeting` 3,01 + `move:drift` 1,67 estão contados; sobram **~7 ms** no
corpo da marcha. Na MicroBench nenhum ajudante dela passa de 3 µs medido um a
um, ou seja **está diluído** — provavelmente o custo é a própria quantidade de
linhas de GDScript por tropa por quadro, amplificada pelo 7x do aparelho.
Próximo passo: rótulos (`prof.add`) mais finos DENTRO do corpo da marcha, numa
bancada que de fato encoste os exércitos (ver armadilha 4).

### 5.2 O COMBATE 1x1 NUNCA FOI MEDIDO EM CONTATO — O MAIOR FURO
**A pista do usuário:** *"sinto que quando as tropas se aproximam uma das outras
no início do combate é que o FPS começa a cair."*

Isso descreve `TroopBandDodge._slot_taken` (a arbitragem da vaga 1x1) com
precisão: **longe**, toda varredura de inimigo morre no primeiro filtro
(`_out_of_reach_x`) e a vaga nem é consultada; **no contato**, cada tropa passa
a achar inimigo no alcance e a vaga é chamada várias vezes por tropa por quadro,
por três caminhos diferentes (`_is_engaged`, `_troop_is_blocked`,
`_has_open_combat_slot`) — e ela é o ÚNICO laço que não pôde ser janelado.

**Custo medido isolado:** ~20 µs por chamada (M4, 80 tropas espalhadas).
**Custo medido em combate real: NENHUM.** Nas bancadas atuais ela tem ZERO
chamadas (ver armadilha 4). Tudo o que eu disse sobre ela é inferência.

**Primeiro passo da próxima sessão:** uma bancada que force o contato de
verdade (dois blocos de tropa parados a ~1 célula um do outro, ou o turno
girando), com um contador de chamadas + µs na `_slot_taken` por quadro. Sem
isso, otimizar a vaga 1x1 é chute — e foi chute que me fez quebrar o 1x1 uma
vez hoje.

**Ideia que sobrou, se confirmar:** os ramos de TRAVA que impedem a janela
(`combat_target_lock`, `attack_locked_enemy` com golpe pendente, vaga de costas)
são todos estado explícito do ALIADO apontando pro inimigo. Dá pra montar 1x por
quadro uma tabela "inimigo -> aliados que seguram a vaga dele" numa passada O(n),
e aí a vaga responde por consulta + janela, sem o laço por aliado. Não foi
tentado.

### 5.3 O GRUPO — hipótese NÃO verificada
Quando reforços se fundem (`TroopSpawn._merge_troop_groups`), vários soldados
viram UMA tropa na lista com UMA barra de vida, mas continuam vários corpos
desenhados. `TroopVisuals.MAX_VISIBLE_MEMBERS_WIDE = 6`, e a conta de desenho
roda **por corpo**. Então "24 tropas" na tela pode ser bem mais de 24 corpos de
trabalho — mas **isso nunca foi medido no jogo dele**.
A placa já mostra `tropas N  CORPOS M`. **Basta uma leitura.** Se CORPOS >>
tropas, baixar `MAX_VISIBLE_MEMBERS_WIDE` de 6 pra 2-3 corta o desenho na
proporção sem tocar em regra (a vida do grupo não muda, só aparecem menos
bonecos). Se CORPOS ≈ tropas, a hipótese morre.

### 5.4 `_form_combat_groups` — O(n³) no pior caso
`while changed:` REINICIA uma varredura dupla a cada fusão. 328 µs no M4 com 24
tropas → ~2,3 ms no celular. É throttled por `stagger.should_merge_groups`, mas
a forma é ruim.

### 5.5 O caminho que muda o regime (decisão do usuário, ainda não tomada)
Com o aparelho cobrando 7x, aparar função não fecha a conta: para 60 FPS o
orçamento inteiro é 16,6 ms (já com ~5 ms de `rcpu`) e o laço está em 17 ms.
A única alavanca com esse tamanho é **rodar a simulação de tropa a 20-30 Hz em
vez de 60**, deixando o desenho interpolar. Divide `troops:move` por 2-3 direto.
Custo: marcha menos macia e timing de golpe deslocado. **Foi oferecido e ele
mandou esperar** — não fazer sem ele pedir.

---

## 6. COISA SOLTA (não é FPS, mas apareceu)
Ele relatou lentidão **no começo da partida**. Naquele print o Δ mostra
`tex=+44,9MB` ainda entrando e `cena tex` vai de 8,6 → 115 MB durante a
partida: é o carregamento de arte sob demanda (lazy_art), não o laço (ali o laço
é 1-3,5 ms). Problema separado.

---

## 7. SESSÃO SEGUINTE (mesmo dia, à noite) — o que mudou e o que caiu

**Pelotão REMOVIDO do código** (pedido dele: "não temos mais grupos, as tropas
são únicas"). `members` virou `hp`; `_form_combat_groups` (O(n²) a cada
0,15 s só pra `_can_join_groups` responder false), fusão, junção, corpos
extras, selo ×N — tudo fora. Ver `docs/notas/troops__troop_spawn.md#pelotao-removido`.
Conferido em clone: CompileCheck 23/23, SmokeRun (3 pares de herói) sem
SCRIPT ERROR, FieldStress ~100 tropas sem erro novo. A hipótese 5.3 (corpos
por grupo) morreu por definição; a 5.4 sumiu junto.

**Bancada que ENCOSTA os exércitos:** `FieldStress.tscn -- orc vampire 40 1
ts=1 vsync=0 prof=1 alvo=30` funciona (a armadilha 4 era do `start_beat` alto
sem torre — com virada 1 ela briga, ~75-110 tropas, `fight:targeting` vivo).

**Rótulos finos no `troops:move` (só no clone, tf_a):** com ~100 tropas no M4,
8,4 ms se espalham em: drift 1,5 · targeting 1,6 (t_index 1,0, swing 0,4) ·
status 0,8 · pre 0,74 · lock 0,62 · dodge 0,43 · step 0,42 · +10 rótulos
< 0,4. **Não há culpado único.** É ~1.000 operações de GDScript por tropa por
quadro (call 0,13 µs, dict.get 0,07 µs no M4), e o celular paga 5-7x cada uma.

**`sem=fisica/particula/anim/todos` no M4: nada muda** (62 → 63-65 fps).
O Mac não reproduz o "resto" do celular.

**CORREÇÃO da §5.5:** simulação a 20-30 Hz fixos NÃO ajuda o celular a
14-20 FPS — lá a simulação já roda 1x por quadro. Só renderia se o quadro já
estivesse mais rápido que a taxa da simulação. Descartar como alavanca.

**A conta que falta (o furo real):** no celular `quadro 38` e o maior bloco é
11,7 → ~12 ms do quadro estão FORA do laço (nós com `_process`, áudio
mixado no thread principal porque `variant/thread_support=false` no export
web, CPUParticles2D 100-180 em campo, CharacterBody2D por tropa). A placa
agora mostra `laço X  resto Y` — ler no celular. Suspeita nº1 pro "cai quando
as tropas se aproximam": som de combate (voz de dano/ataque por golpe, mp3/ogg
decodificado no main thread sem threads).

**`rgpu 0,0` no Safari NÃO prova GPU ociosa** — WebGL não expõe timer de GPU.
E `max_fps 30` esconde o custo do campo vazio: ler a placa com o teto
DESLIGADO uma vez.

**Ruído pré-existente visto na bancada:** `Animation 'run_attack_up' doesn't
exist` (fallback de clipe em `_animation_plan`), não é do pelotão.
