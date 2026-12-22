# Notas de `scripts/ui/board_ring/ring_gold_core.gd`

<a id="cabecalho"></a>
## `cabecalho`

2026-10-01, pedido dele com print do anel de construção (todos os preços em
vermelho, opções transparentes): "o que acha da gente colocar o gold que temos
bem no meio do anel? e ainda subindo conforme vai ganhando... se tiver 24 e
completar 25, o 25 de gold interligando no 25 de custo da torre... deixa sua
mente livre e faz algo foda".

**O cofre.** Placa escura com aro dourado no centro do anel, o número do ouro
(o mesmo do painel: `GoldFlowFx.shown_gold`) e a moedinha coroando por cima.
O número é o caça-níquel (`GoldReel`) e o cofre pulsa a cada mudança (aro que
abre + a moeda pula no ganho; vermelho no gasto). Ele nasce no centro e é
empurrado pelo lado mais curto pra fora do que tampar — no anel da TORRE o
preço do EVOLUIR fica logo acima do centro, então o cofre desce um pouco. Se
não couber em 5 empurrões (ex.: `ring_radius` bem menor), não aparece.

**A ignição.** Quando o ouro alcança o preço de uma opção trancada com o anel
aberto (`BoardRing._refresh_paid_options` a cada 5 quadros vê o `short` zerar;
`BoardRingView.set_enabled` passa pro cofre):

1. o número do cofre gira até o preço; `launch_delay` depois,
2. uma moeda sai da coroa do cofre num arco (bezier erguido `fly_lift_px`),
   virando no ar, crescendo no alto e deixando rastro, puxando um FIO dourado
   do cofre até o preço — é o "25 interligando no 25";
3. no pouso: o preço vira dourado com flash e pulo (`price_bump`), a opção sai
   do cinza pra cor (`pop_seconds`, shader de dessaturar animado), dá um pulo
   (`option_pop`) e um flash branco, um aro dourado abre em volta e faíscas
   saem em leque (morrem até alfa zero); o fio pisca e apaga.

Várias destravando de uma vez (renda de +15 abrindo 20, 25 e 30) saem em fila
(`stagger_seconds`), da mais barata pra mais cara. A opção já vale pro toque
desde o instante em que destravou — a festa é só desenho. Se o ouro cair no
meio da festa, o fim dela devolve o visual que a regra mandar (`_finish`).

Custo: o cofre olha o ouro a 20 Hz (`UiRefresh`) e só redesenha por quadro
durante giro/pulso/ignição (< 1 s), e só existe com o anel aberto (morre junto).
Sem som (ele já cortou som de ouro em renda/compra).

Ajuste: `tuning/ring_gold_core_tuning.tres` (`enabled` false = anel sem cofre).
Backup: `../backups/anel-cofre-2026-10-01/` (o antes reconstruído + LEIA.txt).
Não conferido rodando.

<a id="cinza"></a>
## Trancada = cinza opaca (2026-10-01)

"Não quero transparente... volte a opacidade normal; pra sinalizar que não pode
escolher, deixa cinza o botão que não tem dinheiro; o preço em vermelho também."
`BoardRingTuning.disabled_grey` (true): toda opção trancada do anel fica opaca e
CINZA (`shaders/adorno_desatura.gdshader` no botão, ícone com
`use_parent_material`; o preço fica FORA do cinza e segue vermelho quando é o ouro).
`locked_saturation` 0 / `locked_brightness` 0,7. Vale pra qualquer trancada do anel
(não cabe, 1 especial, sem mana): um "não dá" só, o preço vermelho diz quando é ouro.
`disabled_grey` false volta o alfa (`disabled_alpha`).
