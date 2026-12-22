# PLANO DAS TROPAS — onde cada uma ataca

> Documento de partida pra uma conversa nova. Metade 1 é o que EXISTE hoje
> (levantado no código em 2026-09-14, com arquivo:linha). Metade 2 é a
> proposta. A primeira passada da §5 e o spawn duplo do ALCANCE foram
> implementados em 2026-09-14; as decisões de arquétipo da §3 continuam abertas.
>
> **COMEÇAR PELA §5.** Ela é o pedido principal do Lucian (NÃO TRAVAR A LANE) e
> é o que destrava o resto. A §3 (eixo por arquétipo) é o passo seguinte.

---

# 1. O QUE EXISTE HOJE

## 1.1 O elenco — 4 slots × 6 heróis

`scripts/ui/MatchConfig.gd:87` (`HERO_ROSTERS`). O slot da TORRE define a tropa
que ela cospe.

| herói | PORRADA `melee_base` | ELITE `melee_especial` | ALCANCE `alcance` | ESPECIAL `especial` |
|---|---|---|---|---|
| orc | Orc Recruta | Gnoll | Caçador Orc | Gnoll de Pedra |
| vampiro | Zumbi | Fantasma | Vampiro | Beholder |
| natureza | Ent | Lagartomem | Planta Predadora | Cogumelo |
| infernal | Ossos Amaldiçoados | Demônio | Diabrete | Lich |
| slime | Slime | Slime Elite | Slime à Distância | Slime Chefe |
| reino humano | Espadachim I-III | Espadachim IV-VI | Rato Batedor | Espadachim VII-IX |

> Os nomes de arquivo mentem em dois casos — ver `[[project_especiais_trocadas]]`.

## 1.2 Os números reais

`scripts/data/troop_registry.gd:25`. Melee = alcance **0.78** (contato).

| slot | HP | ataque | alcance | intervalo |
|---|---|---|---|---|
| PORRADA | 7 – 16 | 1 | 0.78 | 1.00s |
| ELITE | 7 – 9 | 1 – 2 | 0.78 | 0.60s |
| ALCANCE | 8 – 9 | 1 | **2.0** (vampiro 3.0) | 0.85s |
| ESPECIAL | 25 – 28 | 3 | **2.0** | 2.00s |

## 1.3 Quem ataca quem, hoje

1. **Atração melee dentro do grid.** O combate normal engaja tropas somente no
   próprio grid. Melees alinham com inimigos do mesmo grid até 2 grids de
   distância, mas só miram e atacam dentro do alcance real de 0,78
   (`TroopReach` / `TroopPathing`). Habilidades cruzadas explícitas são exceções.
2. **Uma vaga por inimigo** (`engage_slots = 1`). Quem perde a vaga escorrega
   pro lado e passa (`TroopBandDodge`).
3. **Trilho.** A tropa não sai da metade onde nasceu (`TroopBandLock`), coleira
   de 48px. A ELITE é a única sem coleira.
4. **Escolta.** Cada ALCANCE adota um melee da própria faixa e marcha atrás
   dele (GAME_DESIGN §19.4).
5. **Ninguém ataca torre.** Tropa só bate em tropa e pontua no núcleo.
6. **A torre mira quem ANDA**, não quem está preso na briga.

---

# 2. A BAGUNÇA — 7 coisas concretas

**B1. `ALCANCE` e `ESPECIAL` têm o MESMO alcance (2.0)** em 5 dos 6 heróis. A
única diferença é HP/ataque (9/1 contra 25/3). Ou seja: o arquétipo "alcance"
não é um alcance — é um especial fraco. O nome mente.

**B2. O alcance só vale PRA FRENTE.** Como o combate exige mesma faixa, os 2.0
grids do atirador nunca chegam na faixa vizinha. Ele é um melee de cabo
comprido. Com o campo em duas metades, "atirar na metade de lá" é o papel mais
óbvio do jogo e está **vago**.

**B3. PORRADA e ELITE fazem a mesma coisa.** As duas batem em quem está na
frente, na própria faixa. A diferença é só DPS (1.00s contra 0.60s) e a coleira.
Dois arquétipos, um verbo.

**B4. A ELITE tem 4 desenhos e 1 implementado.** GAME_DESIGN §19.3 guarda
"rouba o posto", "2x1" e "assassina" — nenhuma existe. E a §19.2 que EXISTE foi
escrita pra 4 faixas ("anda pelas 4 faixas"); com 2, "atravessar" virou uma
decisão muito maior do que era.

**B5. O arquétipo não conta a história — a lista de flags conta.** Quase toda
tropa tem ataque 1; o que separa é `lifesteal` / `burn` / `split_on_death` /
`boomerang` / `taunt`. Duas PORRADAS de heróis diferentes não jogam parecido:
Ossos Amaldiçoados QUEIMA, Ent tem 16 de HP, Slime DIVIDE ao morrer. Isso é bom
pro sabor e **péssimo** pra leitura: o jogador não sabe o que vai acontecer
quando clica.

**B6. `GAME_DESIGN.md` §6 descreve as TORRES como suporte que "não ataca mais o
inimigo"** — o oposto do que `tower_damage.gd` faz hoje. Doc velho por cima do
novo, na seção que deveria ser a fonte da verdade.

**B7. `band_half_width = 0.18`** (`troop_band_dodge_tuning.tres`) foi calibrado
pras 4 faixas (que ficavam a 0.28 uma da outra). Com 2 faixas a 0.5 e coleira de
±0.25, esse número está solto.

---

# 3. A PROPOSTA — um EIXO por arquétipo

A pergunta que o jogador faz ao clicar não é "quanto de dano?", é **"onde isso
vai bater?"**. Com o campo em duas metades ([[project_faixas_de_marcha]]), dá
pra dar uma resposta diferente pra cada slot:

| slot | ONDE ataca | verbo | por que ele existe |
|---|---|---|---|
| **PORRADA** | só colado, na PRÓPRIA metade | **segura** | a linha de frente; troca dano parada |
| **ELITE** | atravessa pra OUTRA metade | **infiltra** | quebra a leitura do oponente |
| **ALCANCE** | atira na metade VIZINHA, não na própria | **apoia** | mata do lado de fora, sem entrar na briga |
| **ESPECIAL** | a própria metade, de longe, devagar e pesado | **abre** | quebra um 1x1 empacado |

**A espinha: a torre e a tropa dela falam a MESMA frase.** Os anéis de
`tower_range_shape_tuning.tres` já caem exatamente nisso desde que o campo virou
duas metades, sem ninguém retunar nada:

| arquétipo | a TORRE alcança | a TROPA atacaria |
|---|---|---|
| base / elite | só a metade de CÁ | a metade de cá (elite atravessa) |
| especial | as duas | a própria, pesado |
| alcance | cega na de cá, **só a de LÁ** | **só a de lá** |

Se isso valer, o jogador aprende UMA regra e ela serve pra torre e pra tropa.

## 3.1 O que muda em código

1. **Tiro cruzado.** `_direct_troop_combat_allowed` deixa de ser um `bool` e
   vira uma pergunta por arquétipo: PORRADA/ESPECIAL = mesma faixa, ALCANCE =
   faixa vizinha, ELITE = onde ela estiver.
2. **Separar alcance de especial nos números.** ALCANCE precisa de alcance
   MAIOR que o especial, senão B1 volta. Sugestão de ponto de partida:
   ALCANCE 3.0, ESPECIAL 1.6.
3. **Escolta (§19.4) precisa ser revista**: se o atirador mira a faixa vizinha,
   o dono dele continua sendo o melee da própria? (provavelmente sim — ele anda
   junto mas atira pro lado).
4. `band_half_width` → ~0.25.

---

# 4. AS PERGUNTAS QUE SÓ O LUCIAN RESPONDE

1. **O ALCANCE atira SÓ na faixa vizinha, ou nas duas?** "Só na vizinha" é mais
   legível e cria composição obrigatória (precisa de porrada + alcance). "Nas
   duas" é mais forte e mais morno.
2. **A ELITE atravessa sozinha ou o jogador manda?** Hoje ela decide por conta
   (procura vaga livre). Com 2 faixas, atravessar é metade do campo — pode ser
   grande demais pra ser automático.
3. **As flags de sabor (queimar, dividir, sugar) ficam onde estão?** Elas são o
   que diferencia os heróis, mas hoje moram na tropa sem relação com o slot. Vale
   amarrar uma flag por ARQUÉTIPO (ex.: toda PORRADA do jogo tem a mesma regra e
   o herói só troca a cor), ou continuam soltas?

---

## Onde ler antes de mexer

- `GAME_DESIGN.md` §19 — o desenho da porrada/elite/alcance
- `docs/notas/troops__march_band.md#duas-faixas` — as duas faixas
- `docs/notas/troops__troop_band_dodge.md` — a vaga de briga
- `docs/notas/troops__troop_band_lock.md` — o trilho
- `docs/notas/troops__troop_escort.md` — a escolta
- `scripts/data/troop_registry.gd` — os números
- `scripts/ui/MatchConfig.gd:87` — o elenco


---

# 5. A REGRA ÚNICA — a lane não trava

> *"NÃO TRAVAR LANE. O jeito que estava antes as tropas se amontoavam no meio e
> as torres metralhavam todas. Quando uma engajar combate, as que tão atrás ou
> próximas não param pra lutar — continuam andando e combatem outra tropa. E se
> tiver outra vindo atrás, ela vai andando, ultrapassa, e bate no núcleo."*

## 5.1 A regra, em uma frase

> **Só para quem é DONO da vaga. Quem não é, anda. Aliado nunca bloqueia.**

Três consequências, todas de graça:
- quem anda **procura vaga livre a cada quadro** — a primeira que aparecer é
  dele, então ele "combate outra tropa" sem código novo pra isso;
- quem não achou vaga nenhuma **chega no núcleo** — que é o pedido;
- **a pilha não pode se formar**, então não existe mais o alvo gordo que a
  torre metralha.

E ela se auto-equilibra: **cada inimigo prende exatamente 1 dos seus.** 3 contra
1 = uma briga e dois passando. Número de corpos vira a moeda da partida, que é o
que um TD quer.

## 5.2 Onde está travando hoje

**O culpado principal:** `TroopPathing._movement_is_blocked`
(`scripts/troops/troop_pathing.gd:318`) para a marcha se **qualquer** inimigo
estiver dentro de `stop_range` — sem perguntar de quem é a vaga:

```gdscript
for other in game.troops:
    if ... and ts._combat_distance(troop, other) <= stop_range:
        return true   # <- para TODO MUNDO que chega perto, não só o dono da vaga
```

`TroopBandDodge` existe justamente pra furar isso, mas ele é um **remendo por
cima**: só fura quando consegue provar que a vaga é de outro
(`_enemy_ahead` + `_slot_taken` + `lookahead_cols` 2.4). Toda brecha nessa prova
vira tropa parada.

**O segundo culpado (removido nesta passada):** `TroopPathing._ally_ahead` —
melee fazia **fila** atrás de melee. Era literalmente a fila que a torre
metralhava.

## 5.3 O que fazer

**Primeira passada aplicada em 2026-09-14:** a marcha agora para somente quando
a própria tropa é dona da vaga; aliado não bloqueia; e o estado separado de
`combat_overtake/passing` foi retirado. O desvio lateral continua apenas como
ajuste visual para atravessar o sprite da luta.

1. **Inverter `_movement_is_blocked` — feito.** Em vez de "tem inimigo perto?", ele
   pergunta **"eu sou o dono da vaga contra esse inimigo?"** — a conta já existe
   pronta em `TroopBandDodge._slot_taken`. Essa é a mudança que resolve o
   amontoado.
2. **Apagar `_ally_ahead` — feito.** Aliado deixa de bloquear passagem. A separação
   entre tropas continua existindo pelo espaçamento de spawn no eixo X
   (`TowerReinforcements`) e pela separação visual — não precisa de fila.
3. **Aposentar a máquina de estado do desvio — feito.** Com (1) e (2), `combat_overtake`
   / `passing` / `pinned_grace_seconds` / `pass_clearance_cols` /
   `_overtake_still_required` **deixam de ser necessários**: "estou
   ultrapassando" era um estado só porque parar era o padrão. Agora andar é o
   padrão e parar é a exceção. Menos 5 knobs e ~150 linhas.
4. **O desvio lateral fica**, mas só como estética: a tropa que passa escorrega
   pro lado dentro da própria metade pra não atravessar o sprite da briga.
   Continua sendo `TroopBandLock` + coleira de 48px.

## 5.4 A pergunta que fica

**Alcance e especial param pra atirar, ou atiram andando?**

Hoje eles param (`stop_range` = o alcance deles, 2.0), e foi pra consertar o
engarrafamento que isso causa que a ESCOLTA (§19.4) foi inventada. Se eles
passarem a **atirar andando**, a escolta inteira fica sem motivo e some junto.

- **Só melee para** → a linha nunca trava, e o atirador vira o que ele deveria
  ser (dano de apoio em movimento). Quebra a regra antiga "anda ou bate, nunca
  os dois", que passaria a valer só pra porrada/elite.
- **Todo mundo para** → mantém a regra antiga, mas a escolta precisa continuar
  existindo pra desentupir.

Recomendação: **só melee para.** Casa com a §3 (o alcance ataca de fora, não
entra na briga) e apaga um sistema inteiro.


---

# 6. O FPS — por que caiu ao virar duas faixas (2026-09-14)

Relato dele: *"depois que dividiu em duas lanes o FPS está baixando muito; antes
não abaixava nem com duas instâncias do jogo rodando."*

Não é coincidência com a §5 — **é a mesma coisa.**

## 6.1 A causa

Os laços de combate são **O(n²)** e quase todos começam com o mesmo filtro:
`TroopReach._direct_troop_combat_allowed` → `TroopBandLock.same_grid`.

Com 4 faixas, dois corpos quaisquer estavam na mesma faixa ~25% das vezes. Com
2, são ~50%. **Dobrou tudo o que vem DEPOIS do filtro** — distância, posse de
vaga (que é outro laço O(n) por dentro), resolução de golpe, VFX.

E aí compõe, que é o que faz não ser só "2× mais lento":

```
mais pares na mesma faixa
  -> _movement_is_blocked dá true mais vezes
  -> mais tropa PARADA
  -> quem para não chega no núcleo, não morre, não sai da lista
  -> n CRESCE
  -> e os laços são O(n²)
```

O engarrafamento da §5 e a queda de FPS são o **mesmo bug**, medido de dois
jeitos.

## 6.2 A CHAVE DE MEDIÇÃO

`MarchBandTuning.band_count` no Inspector: **2** (atual) ou **4** (exatamente o
de antes). Virar e comparar o FPS na mesma virada responde o que não dá pra
responder lendo código — ver `troops__march_band.md#band-count`.

- FPS volta com 4 → é DENSIDADE: metade do espaço vertical = o dobro de tropa
  perto = o dobro de briga simultânea e de VFX. Aí o remédio é a §5.
- FPS **não** volta com 4 → a divisão está inocente e a caça é noutro lugar
  (medir com `tools/PerfProbe.tscn`).

## 6.3 O que já foi feito (2026-09-14, sem rodar o jogo)

Alocação por chamada nos caminhos quentes, que era custo puro:

- `MarchBand.all_bands()` devolvia um Array NOVO por chamada — agora é cache,
  refeito só quando o `.tres` muda (`troops__march_band.md#cache-das-faixas`).
- `TroopBandLock.grid_index()` montava esse Array e varria pra achar a faixa
  mais perto — agora é uma comparação com `MarchBand.midpoint()`
  (`troops__troop_band_lock.md#grid-index-sem-laco`).
- `TroopBandLock.half()` recalculava a coleira por tropa por quadro com um
  `range()` dentro — agora tem cache (`#cache-da-coleira`).
- **`TroopReach._direct_troop_combat_allowed` não passava o `ts`** pro
  `TroopBandLock` — e sem ele o lock caía em `game.get("troop_system")`, uma
  busca de propriedade **por nome** num Node, DUAS vezes por par de tropas. Essa
  é a função mais chamada do jogo: todo laço de combate começa nela. Agora o
  `ts` desce explícito, aqui e em `TroopPathing` (3 lugares) e `TroopBandDodge`.

Isso tira a pressão de coletor, mas **não resolve o 6.1**: o custo real é
quantos pares sobrevivem ao filtro, e quantos corpos ficam vivos parados.

## 6.4 O que resolve de verdade

1. **A §5.** Menos tropa parada = menos briga simultânea = menos VFX = e,
   principalmente, **n menor**, porque quem passa chega no núcleo e sai da
   lista. É o remédio, não um paliativo.
2. **Índice espacial por faixa.** Hoje todo laço varre `game.troops` inteiro e
   descarta ~50% no filtro. Manter duas listas (uma por faixa), remontadas uma
   vez por quadro igual `TroopTargeting.begin_frame()` já faz por time, corta o
   n² pela metade de graça. Barato e mecânico.
3. **Só então medir.** `tools/PerfProbe.tscn` dá a linha PERF (nós, partículas,
   fps) — mas quem roda é ele, no editor que já está aberto.
