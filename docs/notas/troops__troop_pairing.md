# Notas de `scripts/troops/troop_pairing.gd`

<a id="segura-os-dois-eixos-juntos"></a>
## `hold` virou UM `move_toward` só, nos dois eixos (2026-09-18, 6ª rodada — o conserto definitivo)

─── O SINTOMA (relatado pelo usuário, sem log desta vez) ───
"Os dois entram em briga, um parece que tá querendo fugir, e o outro não
consegue bater porque ele tá saindo do lugar." Bate com o log da rodada 5
(`troops__troop_band_lock` #segura-a-altura-sem-cruzar): `orc_berserker.row`
descendo em passos de 0,003-0,007 a cada MEIO SEGUNDO — muito mais devagar
que `TROOP_SPEED` correria se rodasse todo quadro.

─── A CAUSA RAIZ (as duas rodadas anteriores estavam tratando sintoma, não causa) ───
As correções de [[#segura-a-altura]] e [[#segura-a-altura-sem-cruzar]] só
tentavam fechar a ALTURA, e só quando `absf(dx) < 0.05` (x já EXATAMENTE
alinhado). Mas o `x` quase nunca fica exatamente alinhado sozinho: enquanto
`hold()` não entra nesse bloco, ele devolve `false`, e aí a MARCHA NORMAL
(fora do pareamento) continua mexendo no `x` da tropa — que pode empurrar
pra frente, recuar, desviar. Resultado: só uns quadros raros, por acaso, é
que `dx` batia certinho o bastante pra corrigir a altura — o resto do tempo
a marcha normal "puxava" a tropa de um lado pro outro (o "fugir" que o
usuário viu) sem nenhum dos dois eixos convergir de verdade.

─── O CONSERTO ───
Trocado TUDO por uma régua só: assim que a dupla está dentro de
`reach + MELEE_IMPACT_REACH_GRACE` mas ainda não na distância de parada,
`hold()` anda os DOIS EIXOS (x e altura) numa `Vector2.move_toward` só, na
linha reta até o par — exatamente como `TroopFlank._flank_step_toward` já
faz pro flanco. Sem condição de "só se alinhou"/"só se cruzou": corre todo
quadro que a dupla estiver perto o bastante, e SÓ desiste (`unlink`) se a
COLEIRA recusar os dois eixos ao mesmo tempo (aí sim é travamento de trilho
de verdade). As duas tentativas anteriores ficam de HISTÓRICO — a raiz era
"dois eixos, dois blocos, duas condições diferentes"; a resposta certa era
UM eixo diagonal só, dono do próprio prazo, do jeito que o flanco já provou
que funciona.

<a id="segura-a-altura-sem-cruzar"></a>
## `hold` corrige altura MESMO SEM cruzar em x (2026-09-18, 5ª rodada, com prova)

─── A PROVA ───
`[SEM ALVO PAREADA] ... ghost x=4.4 row=0.3001 -> par ... orc_grunt x=4.4
row=0.1250 | dist=0.525 reach=0.531` repetido por MAIS DE 5 SEGUNDOS
(`clock` 33.66 a 39.23): `orc_grunt.row` congelado em `0.1250` — o mesmo
valor, byte a byte, em toda linha —, `ghost.row` chacoalhando ±0,004 em
volta de `0.30` sem tendência nenhuma, e `dist` preso a milésimos de
`reach` pra sempre. `x` dos dois IDÊNTICO (`4.4`) — dx=0.

─── A CAUSA ───
[[#segura-a-altura]] (a correção de ontem) só rodava dentro do bloco
"PASSOU DO PAR", que começa com `if dx * forward >= 0.0: return false` —
ou seja, só entra ali quem já CRUZOU o par em x. Aqui os dois chegaram
perfeitamente ALINHADOS em x (dx=0, sem cruzar: `0 >= 0` é verdade) —
o código saía por aquele `return false` ANTES de chegar no trecho que
corrige a altura. Resultado: a checagem de alcance de verdade
(`_attack_target_index`, que só olha distância crua) nunca via os dois
"perto o bastante", e nenhum dos dois nunca sequer começava um golpe —
travados lado a lado pra sempre.

─── O CONSERTO ───
Moveu o bloco de correção de altura pra ANTES do `return false` de
"não cruzou ainda" — agora ele roda sempre que `absf(dx) < 0.05` (aproximação
normal OU depois de cruzar, tanto faz), e só o bloco de perseguir X que
continua exclusivo de quem cruzou de verdade (`dx*forward<0`). Mesma
garantia de sempre: só desiste (`unlink`) se a coleira recusar mexer a
altura nem um passo.

<a id="debug-removido"></a>
## Chaves de debug REMOVIDAS depois de confirmado o conserto (2026-09-18)

`IA SÓ ELITE`, `LOG DE DUELO` (`[DUELO QUEBROU]`) e `[GOLPE NO VAZIO]` — as
três nasceram e morreram no mesmo dia, só pra caçar as rodadas 3 e 4 do bug
"1 golpe e vai embora" (ver [[#log-de-duelo]], [[#segura-o-corredor]]). O
usuário confirmou o resultado e pediu pra tirar do menu DEBUG e devolver a
IA ao comportamento normal (constrói todos os slots de novo, menos
`especial`, como sempre foi). Removido de `MatchDebug`, `RitualAI` e dos dois
`print` em `troop_pairing.gd`/`troop_combat.gd`. As notas abaixo ficam como
HISTÓRICO da investigação (mesmo padrão de `project_iluminacao_noturna` na
memória do usuário) — os consertos de verdade continuam no código:
`TroopBandLock.same_grid_live`, `hold()` renovando o corredor e puxando a
altura.

<a id="golpe-no-vazio"></a>
## LOG "GOLPE NO VAZIO" — sintoma NOVO, ainda sem causa confirmada (2026-09-18, 4ª rodada)

─── O SINTOMA ───
Depois de [[#segura-o-corredor]] o par não se desfez mais (nenhum
`DUELO QUEBROU` no log até o inimigo morrer de verdade), mas o usuário viu o
elite **parado, sem atacar, levando 3 golpes sem revidar** antes de vencer.
Nenhuma das duas chaves de log (`_still_paired`, `hold`) capturava isto —
não é uma quebra de par, é uma tropa PAREADA que nunca consegue completar o
próprio golpe.

─── A SUSPEITA (não confirmada) ───
`_resolve_pending_melee_impacts` (`troop_combat.gd`) reavalia o alvo NO
FRAME DO IMPACTO (de propósito — não acerta quem já fugiu durante a
animação). Se `_attack_target_index` devolver -1 nesse instante (o alvo
saiu do alcance calculado por `TroopReach._combat_distance`, mesmo que só
por um instante), o golpe é descartado em silêncio: sem dano, sem VFX, sem
som, sem log — do lado de fora parece "não atacou". Pode ser efeito de
[[#segura-a-altura]] convergindo devagar (um passo de `TROOP_SPEED` por
quadro pode ser lento demais pra fechar a ALTURA antes do inimigo completar
o próprio ciclo de ataque), ou pode ser outra causa nem tocada ainda.

─── O LOG NOVO (2026-09-18, 5ª rodada — repost depois de remover cedo demais) ───
Duas linhas em `troop_combat.gd`, SEM chave de menu (o usuário pediu pra
tirar as chaves do menu DEBUG depois da 4ª rodada, achando resolvido — não
estava). Ligam sozinhas em `OS.is_debug_build()`, cada uma com trava de 0,5s
por tropa pra não inundar o console:
- `[SEM ALVO PAREADA]`: dentro do laço principal de `_troops_fight`, quando
  `_attack_target_index` já devolve -1 no gate MAIS CEDO (a tropa nem começa
  a mirar) e ela tem um par vivo. Se aparecer repetido pro mesmo par, a tropa
  nunca sequer inicia o golpe — o `hold()`/coleira está mantendo os dois
  "engajados" sem que a checagem de alcance de verdade concorde.
- `[GOLPE NO VAZIO]`: dentro de `_resolve_pending_melee_impacts`, quando
  `enemy_index < 0` só NO INSTANTE DO IMPACTO (a tropa tinha começado a
  mirar, perdeu o alvo entre o início do golpe e o impacto).
Os dois imprimem `dist`/`reach` (e o primeiro também `allowed`, o resultado
de `_direct_troop_combat_allowed`) pra separar "nunca chegou perto o
bastante" de "achou que tinha chegado e não tinha". Se NENHUM dos dois
aparecer enquanto o sintoma acontece, o problema está em outro lugar
inteiramente (`attack_clock`/`stagger`/animação) e o log seguinte precisa
mirar ali.

<a id="segura-o-corredor"></a>
## `hold` renova o CORREDOR — a causa de verdade do "1 golpe e vai embora" (2026-09-18, 3ª rodada)

─── A PROVA ───
Log da lane NORTE: `ghost` home=`0.0000` (sub-faixa EXTERNA) x `orc_berserker`
home=`0.1700` (a faixa "norte" central) — mesma metade larga
(`same_grid_live` bate), mas SUB-TRILHOS diferentes dentro dela (ver
`MarchBand.tower_spawn_bands`: uma torre alterna reforços entre duas
sub-faixas da própria metade). `hold: aligned_out_of_reach ... (coleira
travou a altura)`: o conserto de [[#segura-a-altura]] tentou puxar a altura e
a COLEIRA (`TroopBandLock.clamp_to_home`) recusou — greu de propósito, não é
bug daquele conserto.

─── A CAUSA ───
Duas sub-faixas da mesma metade só se tocam com o CORREDOR LARGO aberto
([[troops__troop_body_corridor]], o "empréstimo com prazo" que troca o
trilho de 48px pela metade inteira). Quem abre o corredor é
flanco/desvio/separação (ver `TroopBodyCorridor.open`) — `hold()` nunca
abria nem renovava. Então: o par se forma e briga enquanto o corredor de uma
manobra ANTERIOR ainda vale, troca um golpe cada, o prazo vence NO MEIO da
briga, o trilho fecha pro sub-trilho estreito de nascimento — que não
alcança o do outro — e o par morre por "impossível de verdade", exatamente
como [[#segura-a-altura]] devia detectar (e detectou).

─── O CONSERTO ───
`hold()` agora chama `TroopBodyCorridor.open(game, troop)` a cada quadro em
que o duelo está ativo (logo depois de confirmar `_direct_troop_combat_allowed`,
antes de medir distância) — o duelo em si passa a ser dono do prazo, não só
manobras de tempo limitado. Efeito colateral aceitável: qualquer par pareado
mantém a metade inteira disponível enquanto dura a briga, e o corredor volta
a encolher sozinho (sem chamada nova) assim que o par se desfaz de verdade.

<a id="segura-a-altura"></a>
## `hold` também segura a ALTURA (2026-09-18, achado pelo LOG DE DUELO)

─── O SINTOMA (com prova, desta vez) ───
`[DUELO QUEBROU] ... motivo=hold: aligned_out_of_reach distance=0.601
reach=0.588` — repetido em duas viradas, sempre com `dx` já alinhado (~0) mas
`distance` teimando ~0,01-0,02 acima do alcance. Bate com o "1 golpe e vai
embora": ORC berserker x GHOST elite, os dois na MESMA faixa larga
(`same_grid_live` batendo) mas em ROW (`wide_offset`) bem diferente — o `row`
de um `0.16`, o do outro `0.36`, apesar de nascerem no mesmo `home_band`
(`0.17`). Faixa larga é LARGA: estar na mesma banda não é estar na mesma
altura.

─── A CAUSA ───
`hold()` só corrigia o eixo X (`troop.x = move_toward(...)`) na recuperação de
"PASSOU DO PAR". A distância de combate é euclidiana nos dois eixos
(`TroopReach._combat_distance`), então um par que se alinhou em x mas ficou
com gap de ROW nunca fechava sozinho — `hold` só sabia desistir
(`unlink`), nunca sabia puxar a altura.

─── O CONSERTO ───
O mesmo bloco agora também move `wide_offset` na direção do par, um passo por
quadro (`TROOP_SPEED` convertido pra unidade de `wide_offset` via
`_lane_row_span`), sempre passando pela coleira (`TroopBandLock.clamp_to_home`)
— não inventa altura fora do trilho/corredor de ninguém. Só desiste
(`unlink`) se o clamp devolver a MESMA altura de antes: aí é a coleira
travando de verdade (banda estreita demais, sem corredor aberto), não falta
de tentativa. Continua O(1) por par ativo — mesmo custo do ajuste de x que já
existia.

<a id="log-de-duelo"></a>
## LOG DE DUELO + IA SÓ ELITE (2026-09-18)

O bug "1 golpe e vai embora" voltou uma terceira vez mesmo depois de
[[troops__troop_band_lock]]#same-grid-live, e sem log não dava pra saber qual
dos motivos de `_still_paired`/`hold` é o culpado desta vez. Duas chaves
novas em `MatchDebug`, nas Opções → DEBUG:

- **IA SÓ ELITE** (`ai_only_elite`): filtra `RitualAI._ai_tower_slot_allowed`
  pra só `melee_especial` — reproduz o duelo elite×elite sem depender de
  sorte de fileira/ordem de construção da IA.
- **LOG DE DUELO** (`pairing_break_log`, salvo em `user://debug_settings.cfg`
  igual às outras chaves — BUG PRÓPRIO em 2026-09-18: nasceu marcado "não vai
  pro disco" e o código seguiu a etiqueta à risca, `_save()`/`_load()` nunca
  liam a chave, então ela voltava pra `false` na abertura seguinte do jogo
  mesmo com o botão marcado; corrigido, ver `MatchDebug`): toda quebra de par
  imprime uma linha
  `[DUELO QUEBROU] virada=.. clock=.. time/tipo x=.. row=.. x time/tipo... | motivo=..`
  pelos pontos em `_still_paired` (mate_ref_mismatch, group_count_zero, busy,
  grid com os dois índices ao vivo, gap fora da faixa) e em `hold`
  (`direct_combat_not_allowed`, `aligned_out_of_reach`). É só um `if` fora do
  modo debug — sem custo em partida normal.

<a id="cabecalho"></a>
## `cabecalho` — O PAREAMENTO (2026-09-17)

─── O PEDIDO ───
*"A detecção de um combate poderia ser feita um pouco antes de chegar no range
de verdade da tropa... a uns 3 grids isso já ser definido e as tropas irem se
organizando melhor o caminho pra não travarem atrás. Caso a tropa engajada
morrer antes do combate, faz uma nova verificação."* + a linha visível entre
os dois (ver [[rendering__duel_line_layer]]). Com o cuidado de sempre: nada de
varredura por quadro ([[feedback_checagem_a_cada_meio_segundo]]).

─── POR QUE TRAVAVA ATRÁS ───
A vaga de briga era decidida NO CONTATO: `TroopBandDodge._slot_taken` conta
aliados mais perto do inimigo **que já estão no alcance deles**. A 2–3 células
ninguém está no alcance, então a vaga parece livre pra TODO MUNDO; quem vem
atrás só descobre que perdeu quando encosta — e aí embola. Metade dos remendos
da vaga (trava de alvo, golpe pendente, desempate por índice, o dono que perdia
a própria vaga) existe porque o dono era recalculado a cada pixel.

─── A REGRA ───
Cada corpo ganha UM par do outro time, na mesma metade, a até
`pair_range_cols` (3) de distância. Par é mútuo → 1x1 de graça.
- **com par:** se alinha com ele e só para por ele;
- **sem par:** um inimigo pareado é vaga ocupada → o desvio já começa a
  `pair_range_cols` (o lookahead do desvio sobe junto, ver `_enemy_ahead`);
- **par desfeito** (morte, saída da lista, fusão, se cruzaram, rota própria)
  antecipa o próximo pareamento — o "faz uma nova verificação".

<a id="vaga"></a>
## A vaga lê daqui

`TroopBandDodge._slot_taken` pergunta `verdict` DEPOIS da regra do dono
(`_owns_slot`) e ANTES da régua de distância. Ela SUBSTITUI a arbitragem, não
empilha: todo chamador (marcha, mira, engajado, desvio, bloqueio) passa a ler o
par sem mudar uma linha. A régua antiga só responde quando `verdict` devolve
UNDECIDED:
- **quem atira** (alcance/especial com `ranged`): vaga de apoio/alcance própria,
  regra antiga. Atirador ainda VIRA par (é alvo), só não decide a vaga dele por aqui;
- **DOBRA-BRIGA sem par:** entra como segunda numa briga, capacidade 2 antiga;
- **ninguém pareado ainda:** até o próximo pareamento.

E na régua antiga, corpo a corpo com par em OUTRO inimigo não conta como dono
da vaga deste.

─── CONTATO VENCE INTENÇÃO ───
O par é intenção. Um corpo a corpo que ENCOSTOU num inimigo (no alcance) toma a
vaga se o par dele ainda não chegou (`_contact_steal`): o porrada que
intercepta quem vinha no arqueiro dele fica com a briga. Atirador nunca segura
vaga contra quem encosta. Quem já está em contato com o próprio par não troca.

─── ESTABILIDADE ───
A varredura NÃO refaz par que ainda vale — só casa quem está sem par. Assim a
linha não pula de alvo a cada meio segundo. Casamento por metade, da FRENTE pra
trás (azul de maior x com vermelho de menor x), custo = distância no eixo da
marcha + `row_weight` × diferença de altura; quem já tem trava de alvo no outro
fica junto.

<a id="alinhamento"></a>
## Alinhamento (`TroopPathing._wide_converge_offset`)

Com pareamento, o ímã de alinhamento deixa de mirar "o inimigo mais perto à
frente" (que empilhava a leva na altura do mesmo inimigo): corpo a corpo mira
o MEIO entre ele e o par (os dois andam um pro outro e se encontram), ou a
altura do par quando o par é atirador. **Sem par, não alinha** — não é puxado
pra briga dos outros, que é o que deixava o caminho de passagem livre.

─── CUSTO (a pergunta do Lucian) ───
- por quadro: `tick` é uma comparação de relógio; `partner` é O(1) (vivo,
  mútuo, mesma metade, distância no eixo). **Nenhum laço novo por quadro.**
- varredura: `tick_seconds` (0,5s) ou evento, com piso de
  `event_min_gap_seconds` (0,1s). Uma passada + ordenação por metade.
- ganho: a régua antiga era um laço por aliado dentro de outro laço, a 5–10 Hz;
  quem tem par responde sem laço nenhum.

─── EVENTOS ───
- `TroopSpawn._set_troops`: corpo com nó que saiu da lista → `on_removed`
  (os sem nó a varredura acha pelo carimbo `_duel_seen`);
- `TroopSpawn._merge_troop_groups`: o grupo fundido → `on_removed`;
- `TroopFlank._start_flank_maneuver`: a elite larga o par da frente (a briga
  dela vira a vaga de costas, [[troops__troop_flank_back_slot]]);
- ROUBA-POSTO: `transfer` — a elite herda o par do porrada.

─── REDE ───
Decisão só do host. `duel_ref` (referência viva), `_duel_seen` e
`_duel_line_key` estão em `NetMatch._SKIP_KEYS`. O par viaja como `duel_id`
(net_id do par), escrito SEMPRE em `build_snapshot` — 0 quando não tem, porque
`_reconcile_troops` só copia chave que chega e nunca apaga.

─── COMPARAR / REVERTER ───
- `tuning/troop_pairing_tuning.tres` → `enabled = false`: regra antiga inteira;
- Opções → DEBUG → **PAREAMENTO** (só contra a IA, some no build exportado).

<a id="segura-o-chao"></a>
## SEGURA O CHÃO — `hold` (2026-09-17, mesmo dia)

─── OS SINTOMAS ───
*"O elite está dando um golpe, para o combate e começa a avançar pro núcleo"* e
*"os melee estão lutando muito próximos um do outro, acho que deveria aumentar
uns 4 pixels"*.

─── MUITO PRÓXIMOS ───
Quem para a marcha é `TroopPathing._movement_is_blocked`, com cache de 0,2s
(`BLOCKING_RESCAN_SECONDS`). Os dois se aproximam a ~2 células/s somados: entre
entrar no alcance (0,78 = 25px) e a próxima checagem, andavam até 0,4 célula a
mais. Média ~19px centro a centro, pior caso ~12px.

Agora o corpo a corpo PAREADO para por quadro quando o par chega a
`melee_stop_pixels` (23px, teto = alcance do golpe). Custa O(1): só mede a
distância até o PRÓPRIO par — nenhuma varredura nova. Sem par, regra antiga.

─── O GOLPE E EMBORA ───
O flanco terminava na BORDA do alcance (≤ 0,78) e com a elite ALÉM do alvo:
os dois de costas um pro outro. Na frente-a-frente, se um destrava ele anda
PRA DENTRO do outro e trava de novo (estável). De costas, cada um anda pro seu
lado (instável): 1px de deriva ou o cache de 0,2s vencendo com os dois a
0,79 = briga acabada, elite marchando pro núcleo.

`hold` resolve os dois lados: par ATRÁS de mim e ainda a até alcance + folga
(0,78 + 0,5) → eu volto até ele no eixo da marcha em vez de ir embora. Alinhado
em x e mesmo assim fora do golpe (trilhos longe demais) → o par se desfaz, pra
não virar dois parados se olhando pra sempre.

Quem segura o chão perde o desvio (`TroopBandDodge.clear`) — quem desvia não
bate — e ganha as marcas de briga (`engaged_since/tick`) que a torre e a
investida pós-vitória leem.

<a id="par-a-uma-celula"></a>
## PAR A UMA CÉLULA (2026-09-24)

Print do orc x zumbi no 1x1 com os sprites um dentro do outro. O par parava a
23px (`melee_stop_pixels`) e o teto era o alcance do golpe, 0,78 célula ≈ 25px —
não dava pra afastar sem mexer no alcance. Ele pediu ~+7px ("fechar 32").

- `TROOP_MELEE_RANGE` 0,78 -> **1,03** (as DUAS cópias: `troop_registry.gd` e
  `arcane_feint_match.gd`). Vale pra todo corpo a corpo: mira, golpe e parada.
- `melee_stop_pixels` 23 -> **32** (teto do slider subiu pra 33).
  `stop_distance` = min(32px, alcance − 0,02) = 1,0 célula.
- `fade_end_cols` da linha de duelo 0,9 -> **1,15**: ela tem que sumir ANTES do
  contato, e o contato agora é 1,0.

Atirador (alcance 2,0) fica igual; a folga dele atrás da infantaria diminuiu de
~1,2 pra ~1,0 célula.
