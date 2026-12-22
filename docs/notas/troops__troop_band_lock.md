# Notas de `scripts/troops/troop_band_lock.gd`

<a id="same-grid-live"></a>
## `same_grid_live` — voltou com elite CONTRA elite (2026-09-18, mesmo dia)

─── O SINTOMA ───
O cache de 0,3s abaixo (#free-grid-rescan) resolveu o caso porrada-base x
elite, mas o usuário testou de novo e voltou a acontecer com **elite contra
elite** (`melee_especial` dos dois lados): 1 golpe cada, desengatam sozinhos.

─── A CAUSA ───
O cache é POR TROPA (`_free_grid_next_scan_at` guardado no próprio
dicionário). Dois elites em duelo têm relógios de reamostra
INDEPENDENTES — um pode reamostrar num quadro e o outro só reamostrar 0,3s
depois. Nessa janela os dois `wide_offset` já mudaram (o balanço do golpe é
dos dois lados agora, não só de um), e cada leitura cacheada pode achar um
índice de faixa diferente do outro — quebra `same_grid` no par já formado, do
jeito exato do bug de cima, só que os dois lados piscam fora de sincronia em
vez de só um.

─── O CONSERTO ───
`same_grid_live`: mesma pergunta, mas sem passar pelo cache — lê `band_of` dos
DOIS ao vivo, no mesmo quadro. Só o par JÁ FORMADO chama isto
(`TroopPairing._still_paired`), que é O(1) por tropa por quadro (não varre
`game.troops`) — não é o `_rebuild` caro que pediu o cache em primeiro lugar.
`same_grid` (cacheado) continua servindo a varredura geral, que é quem
realmente escaneia todo mundo.

<a id="free-grid-rescan"></a>
## `FREE_GRID_RESCAN_SECONDS` — o elite parava de brigar depois de 1 golpe (2026-09-18)

─── O SINTOMA ───
Orc porrada base x fantasma elite do Vampiro, turno 1: trocaram um golpe cada
e desengataram sozinhos rumo ao núcleo, sem ninguém ter vencido a vaga. Igual
ao "O GOLPE E EMBORA" que `hold()` resolveu (`troops__troop_pairing.md#segura-o-chao`),
mas com o pareamento LIGADO — outra causa.

─── A CAUSA ───
`grid_index` cacheava por quadro pra quem anda no trilho, mas pra quem
`free_roams` (só o ELITE, `melee_especial`) recalculava `band_of` -> `wide_offset`
atual em TODA chamada, sem cache nenhum. Durante a briga o `wide_offset` do
elite balança alguns pixels (recuo do golpe, deriva normal) e cada leitura
podia devolver um índice de faixa diferente. `TroopPairing._still_paired` exige
`TroopBandLock.same_grid` dos dois lados — o índice piscando fazia o par se
desfazer sem o elite ter de fato perdido a vaga pra ninguém, e sem par nem
`_direct_troop_combat_allowed` os dois voltavam a marchar.

─── O CONSERTO ───
Cache por tempo (`FREE_GRID_RESCAN_SECONDS = 0.3s`) no ramo `free_roams` de
`grid_index`, mesmo padrão que `TroopReach._ranged_exists_cache` já usa. Além
de tirar a piscada, isto REDUZ trabalho (a leitura crua acontecia em toda
chamada, não só por quadro — `same_grid` é a função mais chamada do combate).
0,3s ainda pega a virada de faixa de verdade (flanco, `_start_flank_maneuver`)
dentro do prazo do próprio pareamento (`tick_seconds` = 0,5s).

<a id="coleira-48"></a>
## A COLEIRA SUBIU PRA 48px (2026-09-14, à tarde)

Com o campo cortado em DUAS faixas (`troops__march_band.md#duas-faixas`) cada
faixa passou a ter 2 fileiras = 64px. A coleira antiga de 32px deixaria a
tropa andando num trilho fino no meio de um terreno gordo — e, pior, o desvio
lateral de ±0,5 fileira ficava ABAIXO dos 0,7 de
`TroopPathing.CONVERGE_MAX_ROWS`, então quem desviava continuava alinhado com
a briga e parava do mesmo jeito.

48px = ±0,75 fileira: passa do limiar de alinhamento, e a tropa excedente
passa AO LADO do 1x1 em vez de fazer fila tomando tiro de torre.

O teto de segurança (`half()`, metade da distância entre faixas vizinhas)
subiu junto de 0,28 pra 0,66 da lane, então quem manda no número agora é o
`lock_pixels` do Inspector, não o cap.

<a id="cabecalho"></a>
## `cabecalho`

```
troop_band_lock.gd — A TRAVA DE FAIXA (2026-09-14).
```

─── O PEDIDO ───
"Ao construir a torre eu decido em que grid a tropa nasce, certo? Porém
conforme ela anda, ela sai do grid e acaba indo pros outros. Que acha da gente
travar as tropas naquele grid? Elas não precisam andar sempre em linha reta,
mas podem andar dentro daquele raio do grid, 32 pixels! E agora sim o elite
vai brilhar podendo furar essa regra."

─── O QUE MUDA NO JOGO ───
A faixa deixa de ser sugestão e vira TRILHO. A leva nasce numa das 4 faixas
(ver [[troops__march_band]]) e morre nela — então escolher a fileira na hora
de plantar a torre passa a valer a partida inteira, em vez de se dissolver no
primeiro alinhamento com um inimigo da faixa vizinha. E a ELITE, única que
atravessa, vira a peça que quebra a leitura do outro lado.

O que empurrava a tropa pra fora do grid era o `_wide_converge_offset` (ela se
alinha com a altura do inimigo mais perto, até `CONVERGE_MAX_ROWS` = 0.7
fileira) somado à separação entre corpos e ao desvio de faixa. Nada disso foi
mexido: a coleira só clampa o resultado.

─── UM LUGAR SÓ ───
`apply()` roda no topo do laço da marcha, logo depois de
`_drift_inside_wide_lane` — quando ela chega, todo mundo que mexe na altura já
rodou. Clampar aqui evita espalhar `clampf` por cinco funções diferentes.

─── QUEM FURA ───
- a **elite** (`melee_especial`, knob `elite_ignores_lock`) — é o pedido;
- quem está **flanqueando** e o **corredor** da faixa de virada, que têm rota
  vertical própria e já são exceção no resto do laço;
- quem está em **intro/outro** (nascendo, sendo puxado pra caverna, sugado);
- o **afunilamento do núcleo**: dentro de `CORE_FUNNEL_CELLS` a coleira sai,
  senão a tropa chega na porta do núcleo presa na altura errada e nunca
  encosta nele. Este é o furo que quebra a partida se alguém remover.

─── A CONTA DOS 32 PIXELS ───
`wide_offset` é 0..1 sobre a lane larga inteira: `CELL` (32) × `FIELD_SPAN`
(3) = 96 px. A coleira de 32 px vira ±0.167 em volta da faixa de nascimento.
As 4 faixas estão em 0.08 / 0.36 / 0.64 / 0.92 — 0.28 de distância entre
vizinhas, então as coleiras quase se tocam sem se misturar.

─── CASA ───
`home_band` é carimbado no berço (`TroopSpawn._make_troop`) com o mesmo
`wide_offset` que a torre pediu. Quem nasce por outro caminho (divisão do
Slime, reanimação) adota a altura do momento como casa na primeira chamada —
sem isso ela ficaria sem coleira nenhuma.

<a id="elite-atravessa"></a>
## A ELITE ATRAVESSA (2026-09-14, segunda passada)

`elite_ignores_lock` nasceu desligado pra leitura da grid ficar limpa no teste
da PORRADA base. Fechada a base, ele LIGOU — é o pedido original ("e agora sim
o elite vai brilhar podendo furar essa regra"), e virou §19.2 do GAME_DESIGN.

Só tirar a coleira não bastava. `grid_index` respondia pela faixa de
NASCIMENTO (`home_band`), então a elite atravessava o campo e continuava
pertencendo, pro combate, à grid de onde saiu: ela chegava do outro lado e não
podia brigar com ninguém de lá. Agora existe `band_of`:

- quem anda no trilho → a faixa de nascimento (estável: encostar na beirada da
  própria grid nunca vira a grid vizinha);
- quem `free_roams` (a elite) → a altura de AGORA. Onde ela está é onde ela
  luta, dos dois lados.

`free_roams` é mais estreito que "não tem coleira" de propósito: corredor,
intro e outro também saem da coleira, mas continuam pertencendo à grid onde
nasceram — o combate deles não muda.

O par disto vive em [[troops__troop_band_dodge]] (`_elite_band`): perder a
vaga manda a elite CAÇAR briga com vaga livre nas outras faixas, em vez de
procurar espaço vazio como as outras.

---

<a id="cache-da-coleira"></a>
## CACHE DA COLEIRA (`half`) — 2026-09-14

`half()` roda por tropa por quadro (`apply`, `clamp_to_home`, `_steer`,
`TroopFlank`) e varria a lista de faixas com um `for ... in range(...)` — que no
GDScript também aloca. As quatro entradas cacheadas são `CELL × FIELD_SPAN`,
`MarchBand.min_march_gap()`, `lock_pixels` e `neighbor_clearance_pixels`; o
resultado só recalcula quando uma delas muda.

<a id="folga-entre-trilhos"></a>
## FOLGA ENTRE TRILHOS (2026-09-15)

Os caminhos de marcha vizinhos deixavam só ~1 px de vão no pior caso: a
coleira permitia ocupar 48% de cada lado do espaço entre eles. `half()` agora
reserva `neighbor_clearance_pixels` (8 px por padrão) entre esses caminhos.
Na geometria anterior, com campo de 96 px e menor distância 0,22, o passeio
máximo caiu de ~10 px para ~6,6 px por lado. A folga não muda a faixa de origem
nem as exceções da elite, do corredor e do afunilamento do núcleo.

O novo valor também entra no cache de `half()`, que é consultado a cada quadro.

<a id="vao-central"></a>
## VÃO CENTRAL FIXO (2026-09-15)

O clearance de 8 px acima limitava quanto as tropas podiam derivar, mas não
afastava os pontos onde elas nasciam. `MarchBandTuning.midfield_gap_fraction`
agora mantém 48 px entre as rotas norte/sul; a trava aplica o mesmo limite
depois da deriva. Assim os corpos não se encostam no meio mesmo quando tentam
se alinhar para atacar. A elite atravessa quando `elite_ignores_lock` está
ligado no tuning; a configuração existente desse botão permanece respeitada.

<a id="grid-index-sem-laco"></a>
## `grid_index` SEM LAÇO (2026-09-14)

Era o laço mais executado do jogo: chamado pelas duas tropas de cada par dentro
de laços O(n², e montava um Array (`MarchBand.all_bands()`) pra achar a faixa
mais próxima. Com DUAS faixas a resposta é só de que lado do meio a tropa está:

```gdscript
return 0 if band_of(game, troop, ts) < MarchBand.midpoint() else 1
```

**Não carimbar o resultado no dicionário da tropa.** O dicionário viaja na rede
(delta/keyframe do Photon, ver [[project_photon_fusion_migration]]) e uma chave
a mais por tropa custa mais do que a conta que ela evita.
(Revisto em 2026-09-16: as chaves agora ficam fora do retrato — ver #grid-por-quadro.)

**O que este cache NÃO conserta:** o custo de verdade não é a conta, é quantos
PARES sobrevivem ao filtro. Ver `PLANO_tropas.md` §5.

<a id="grid-por-quadro"></a>
## `grid_index` GUARDADO POR QUADRO (2026-09-16, auditoria de FPS)

Medido: `same_grid` era chamada ~20 mil vezes por quadro com 80 tropas, a
2 µs cada (cadeia `band_of` -> `free_roams` -> fachada do slot + leituras de
Resource em `MarchBand._refresh_band_cache`). Com o índice guardado caiu pra
0,7 µs.

A regra "não carimbar no dicionário" (ver #grid-index-sem-laco) caiu porque o
motivo dela sumiu: `_grid_gen`/`_grid_idx`/`_grid_home` estão em
`NetMatch._SKIP_KEYS` e não viajam.

Guardas que mantêm a resposta igual:
- vale só na geração atual (`TroopTargeting.begin_frame()` sobe `_grid_gen`);
- vale só se `home_band` ainda é o mesmo — ele mudava no fim do PORTALANTE
  (variante removida em 2026-09-18); hoje muda na
  reanimação, no fim da caminhada de entrada e no holograma duplicado do ECO;
- quem ANDA SOLTO (`free_roams`, a elite com `elite_ignores_lock` ligado)
  nunca entra no cache, porque a grid dela é a altura de AGORA.

<a id="corredor-com-prazo"></a>
## O CORREDOR VIROU EMPRÉSTIMO COM PRAZO (2026-09-17)

`clamp_to_home` tinha dois modos: o TRILHO (`half()`, ~±12px em volta do
nascimento) e o CORREDOR (`movement_bounds`, a metade inteira), e o que
escolhia era a chave `wide_body_unlocked`. Essa chave era **porta só de ida** —
ninguém voltava pro trilho. Como quem a abria era a separação de corpos, no
primeiro encostão do berço, na prática o trilho durava segundos e a leva
inteira andava solta pela metade.

Agora quem manda é [[troops__troop_body_corridor]]: o corredor tem prazo, e
vencido ele o LIMITE encolhe até virar o trilho de novo.

Duas contas ficaram explícitas aqui por causa disso:

- o trilho já sai com `MarchBand.clamp_to_selected_lane` aplicado nas PONTAS —
  antes o corte só acontecia no valor final, e o corredor fechava num intervalo
  mais largo que o trilho, com a tropa saltando os últimos pixels no quadro
  seguinte;
- o corredor é a UNIÃO dele com o trilho. A metade começa a um raio de corpo da
  borda do campo (`movement_bounds`), e a tropa que nasce colada nessa borda
  (sub-trilho externo, altura 0.0) pulava 8px cada vez que o corredor abria ou
  fechava.

Quem está no meio de um desvio (`dodge_band`) conserva o corredor inteiro: o
prazo só corre depois que a manobra acaba.
