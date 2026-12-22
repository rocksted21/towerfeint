# Notas de `scripts/troops/troop_flank_stun.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
troop_flank_stun.gd — O AGARRÃO DO FLANCO (2026-09-17).
```

─── O PEDIDO ───
"Vamos fazer com que quando ele engaje, ele faça o flanco mas STUNE o inimigo
até chegar nele. Aí eles começam a luta. Isso vai arrumar muitas
inconsistências de movimento, não é?"

─── POR QUE ARRUMA ───
O destino do rodeio é calculado UMA vez, em `_start_flank_maneuver`:
`goal_x` e `goal_row` viram números fixos no instante do disparo. Só que o alvo
continuava marchando — a elite rodeava **pra onde o inimigo estava**. Quatro
sintomas saíam daí, e os quatro morrem com o alvo parado:

1. a curva do rodeio lendo como zigue-zague;
2. `FLANK_TIMEOUT` (4,5s) estourando e abortando a manobra, com 2,5s de
   `FLANK_COOLDOWN` gastos à toa;
3. o teste `passed` ("já ultrapassei o alvo em x?") medindo contra um x que
   mudou desde a conta;
4. `_break_formation(target)`, o prêmio do fim, caindo em quem já saiu dali.

─── A PEÇA É EMPRESTADA ───
Nada de congelamento novo: reusa [[troops__troop_hit_stop]], o mesmo que a
torre de ALCANCE usa. Ele congela UMA tropa — não anda
(`TroopMovement`), não revida (`TroopCombat`), pose de dor garantida
(`hurt_started`) — enquanto o mundo inteiro continua correndo. **Hit stop não é
time stop.** E `hitstop_until` já viaja no retrato, então o cliente vê o mesmo.

─── O TETO E O RECIBO ───
"Até chegar nele" é duração ABERTA: caminho travado prenderia o inimigo a
partida inteira. Então o congelamento sai com `stun_seconds` (1,2s) de teto e é
SOLTO quando a manobra acaba — chegando no alvo **ou** abortando. Os dois casos
passam pelo mesmo `_finish_flank_maneuver`, que é a saída única do estado
`flanking` (timeout, alvo morto, cerco fechado, e a reta final do núcleo em
`TroopMovement`).

O release lê `flank_target_ref` (a referência VIVA), e não o `target` do
parâmetro — ele vem vazio quando a manobra aborta, e o alvo precisa voltar a
andar dos dois jeitos.

**O recibo (`flank_stun_until`) existe pra não roubar congelamento alheio.** Se
uma torre de alcance congelar o mesmo alvo por mais tempo no meio do rodeio, o
`hitstop_until` do alvo deixa de bater com o que este flanco carimbou, e o
release desiste — o congelamento da torre corre inteiro. Sem isso, a elite
chegando encurtaria a pancada da torre.

─── O QUE ISTO **NÃO** RESOLVE ───
A montoeira de elites. Ela não vem do alvo se mexer: vem de a leva inteira
calcular o MESMO `goal_row` (`theirs + side * arc`, com o desempate do lado em
`home < 0.5`), de `_flank_opportunity` LIBERAR mais flanco quanto mais aliado
já estiver brigando (`fight_exists`), e de quem flanqueia sair da separação de
corpos (`TroopPathing._drift_inside_wide_lane` dá `return` antes dela) e pular
a vaga 1x1 (`TroopMovement` dá `continue` antes do `TroopBandDodge.tick`).

Com o alvo congelado num ponto fixo, elas convergem pra um ponto que agora nem
foge — **tende a empilhar mais**. A VAGA DE FLANCO era o par que faltava, e
entrou no mesmo dia, logo depois deste módulo: ver
[[troops__troop_flank]]#vaga-de-flanco. Com ela, só quem pega a vaga rodeia e
agarra; as outras seguem a marcha e o dodge as leva pro próximo inimigo.

─── EFEITO COLATERAL COMBINADO ───
O alvo agarrado fica indefeso pra TODO MUNDO, não só pra elite que o agarrou —
qualquer tropa no alcance bate num corpo parado que não revida. É consequência
direta do pedido; se virar demais, o knob é `stun_seconds`.

─── KNOBS ───
`res://tuning/troop_flank_stun_tuning.tres`. `enabled = false` devolve o alvo
andando de antes. `release_on_arrival = false` faz o congelamento correr o teto
inteiro sempre — útil pra enxergar o número no playtest.

Se a elite MORRER no meio do rodeio, `_finish_flank_maneuver` nunca roda e o
alvo descongela pelo teto. É pra isso que o teto existe.
