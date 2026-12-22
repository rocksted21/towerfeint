# Notas de `scripts/troops/troop_separation.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
troop_separation.gd — O ESPAÇO DE CADA CORPO (2026-09-17).
```

─── O PEDIDO ───
"Montoeira de tropas no mesmo pixel... como fazer com que as tropas tenham o
seu próprio espaço e não trave ao tentar passar pelas aliadas ou inimigas?
Quando tem 3 ou mais juntas parecem de papel sulfite."

─── O DIAGNÓSTICO ───
Dois furos em `TroopPathing._drift_inside_wide_lane`:

1. Tropa BRIGANDO saía antes da separação (`if ts._is_engaged: return`). O
   alinhamento de melee cola os dois na mesma altura antes do golpe, e daí
   ninguém mais os afastava — pilha exata no mesmo pixel.
2. A separação só empurrava na VERTICAL. Cada metade tem 48px de coleira e o
   corpo tem 16px: cabem 3. O 4º não tinha pra onde ir, e ninguém era empurrado
   pra trás no eixo da marcha.

─── A REGRA ───
Colisão macia 2D entre círculos de `body_radius_pixels`. Quem se sobrepõe é
empurrado na direção do vetor entre os dois centros, na vertical
(`speed_rows_per_second`) E no eixo da marcha (`speed_cols_per_second`).

Quem está BRIGANDO é ÂNCORA (`engaged_is_anchor`): só abre na vertical, nunca
recua no x — senão saía do alcance do golpe, parava de ser engaged, andava de
novo e oscilava. Quem chega por trás é que é empurrado pra trás e pro lado; o
desvio de faixa (`TroopBandDodge`) leva ele adiante.

Corpos no MESMO pixel usam o índice da fila pra escolher o lado, sem sorteio
(igual antes). Varredura a `rescan_seconds` por tropa, escalonada
(`TroopAttackStagger`); só o vetor já calculado é aplicado por quadro.

`TroopPathing._apply_wide_separation` virou só repasse. Os knobs estão em
`tuning/troop_separation_tuning.tres`.

<a id="metade-vizinha"></a>
## A METADE VIZINHA NÃO EMPURRAVA (2026-09-17)

`_scan` pulava todo corpo que não fosse da mesma grid
(`TroopBandLock.same_grid`). Só que os limites das duas metades **se tocam**:
`movement_bounds` deixa a metade norte chegar em `midpoint()` e a sul começar
nele. Dois corpos, um de cada lado, podiam ficar exatamente sobrepostos em cima
do vão central e nada os afastava — é onde a pilha da print aparecia.

Agora o vizinho de outra grid empurra, mas **só na vertical**
(`separate_across_grids`): o eixo da marcha continua sendo assunto interno de
cada metade, senão uma briga do norte passaria a frear a marcha do sul. Como os
dois já estão na borda do próprio corredor, o efeito líquido é cada um voltar
pro seu lado do meio.

Isto é o terceiro dos três furos do bololo — os outros dois estão em
[[troops__troop_body_corridor]]#cabecalho e
[[troops__troop_pathing]]#ima-de-alinhamento.

<a id="nomes-das-chaves"></a>
## OS NOMES DAS CHAVES E A REDE (2026-09-17)

O cache desta varredura mora em duas chaves do dicionário da tropa:
`_sep_push` (Vector2) e `_sep_next_scan_at` (float). As duas são **decisão
local do host** e não podem viajar no retrato — elas estão em
`NetMatch._SKIP_KEYS` (ver net__net_match.md#skip-keys).

Quando este módulo saiu de `TroopPathing._apply_wide_separation` os nomes
encurtaram (`_wide_separation_push` -> `_sep_push`) e a lista do NetMatch ficou
pra trás, apontando pros nomes velhos. Resultado: os dois caches voltaram a ser
enviados por tropa a cada retrato, sem erro nenhum na saída — os dois tipos são
aceitos pelo `_sanitize`. Corrigido no mesmo dia, junto com `tools/MicroBench.gd`
(que apagava `_wide_separation_push` pra forçar o `_scan` e por isso vinha
medindo o caminho BARATO, com número falsamente baixo) e com
`tests/troop_avoidance_runtime_probe.gd`, que monta esse dicionário à mão pra
provar que só o estado do corredor sincroniza.

**Quem renomear uma chave daqui mexe nos quatro lugares**: o módulo, o
`_SKIP_KEYS`, a MicroBench e a probe.

<a id="quem-flanqueia-e-ancora"></a>
## QUEM FLANQUEIA TAMBÉM É ÂNCORA (2026-09-17)

`TroopPathing._drift_inside_wide_lane` dava `return` no ramo `flanking` antes
de chamar a separação — a elite em manobra não era empurrada por ninguém e
podia dividir o pixel com outra. Agora ela passa por aqui, como ÂNCORA: o eixo
da marcha dela é rota própria (`TroopFlank._flank_step_toward`), e empurrá-la
pra trás faria a manobra tremer contra o próprio destino; na vertical ela abre
espaço como qualquer corpo.

Vale saber a força real disto: o passo do flanco corre a 3x a marcha
(`FLANK_SPEED_MULT`) e o empurrão vertical a `speed_rows_per_second` (0,9
fileira/s). Contra duas elites indo pro MESMO destino, o flanco ganha a
disputa e as traz de volta — quem resolve esse caso é a vaga de flanco
([[troops__troop_flank]]#vaga-de-flanco). Aqui é rede de segurança pra corpos
que só passaram perto.

<a id="desvio-e-ancora"></a>
## QUEM DESVIA ANDAVA PARADO NO LUGAR (2026-09-17)

─── O SINTOMA ───
"Quando a tropa desvia do caminho do 1x1 de outra tropa, ela passa do lado, dá
uma enroscadinha e fica andando parada no lugar."

─── A CONTA ───
Não era travamento nem bloqueio — a animação de marcha continuava rodando
porque a tropa **estava** andando. Andando quase nada:

| | células/s |
| --- | --- |
| avanço de quem desvia | `troop_speed` 1,0 × `dodge_speed_mult` 0,8 = **0,80** |
| empurrão da separação pra TRÁS | `speed_cols_per_second` = **0,60** |
| líquido no pior caso | **0,20** — 25% da marcha |

E o pior caso era o caso comum: `push` soma o vetor de TODOS os corpos
sobrepostos (`push += dir * ...`), então passar ao lado de uma briga de dois
corpos já satura o `clampf(push.x, -1.0, 1.0)` em -1 e cobra os 0,6 inteiros.
Quem briga é âncora e não recua, então a conta caía toda em cima de quem estava
tentando passar — justamente a tropa que o sistema de desvio existe pra fazer
andar.

─── A REGRA ───
`anchored` deixou de significar "está brigando" e passou a significar **"tem
rota própria no eixo da marcha"**. São três estados: BRIGANDO (não pode sair do
alcance do golpe), FLANQUEANDO (o x é a rota de `_flank_step_toward`) e
DESVIANDO (o x é a ultrapassagem). Os três abrem espaço na vertical
normalmente — que é o eixo que de fato tira um corpo da frente do outro.

Quem marcha solto continua levando empurrão nos dois eixos: é ele que forma a
fila atrás de uma briga, e isso não mudou.

─── O EFEITO ───
Contornar passou de 0,20 para 0,80 célula/s — 4x. O desvio lateral não mudou.

<a id="corpo-oval"></a>
## CORPO OVAL (2026-09-24)

─── O PEDIDO ───
Print com 3 orcs amontoados em cima de um 1x1: "eles deveriam andar um pouco
mais pra cima... o que está à frente ir um pouco mais acima pra não invadir o
espaço do que está abaixo dele".

─── A CONTA ───
O corpo era um CÍRCULO de `body_radius_pixels` (12px no .tres): dois corpos
paravam de se empurrar a 24px de centro a centro, nos dois eixos. Só que o
sprite é mais alto que largo, e o y-sort desenha a cabeça de quem está embaixo
por cima dos pés de quem está em cima — 24px na vertical ainda se invade.

─── A REGRA ───
`vertical_radius_scale` (1,4): a distância vertical conta dividida por ele, então
a folga em Y vira 24 × 1,4 ≈ 34px e o empurrão aponta mais pra cima/baixo. 1,0
devolve o círculo. A metade do campo continua mandando (`clamp_to_home`): se
não couber 34px, os dois param nas bordas da metade — o máximo possível.

<a id="desvio-cede-ao-aliado"></a>
## QUEM DESVIA CEDE AO ALIADO DA FRENTE (2026-09-24)

Mesma print: o orc de trás entrava no corpo do orc da frente. Os dois estavam
DESVIANDO (passando ao lado da briga), e desvio é âncora no x
(ver #desvio-e-ancora) — ninguém recuava.

A âncora existe pra não cobrar o empurrão de quem passa rente a uma BRIGA.
Aliado que só anda na frente não é briga: com `dodger_yields_to_ally_ahead`,
quem desvia recebe o empurrão pra TRÁS (só pra trás) quando o outro é do mesmo
time, não está engajado e está à frente na marcha. Briga continua não cobrando
nada.
