# Notas de `scripts/rituals/cancel_glyph_break.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
INTERROMPER em EVOLUIR, CAPTURAR e VENDER (2026-09-16, pedido do usuário: "que
acha de usarmos o que já temos: a setinha pra cima de evoluir, a seta pro lado
+ o ícone de capturar, e a moedinha de venda?").

A barra de progresso não existe mais na tela (o CastRing ficou só com as
partículas desligadas), mas a cena do cancelamento ainda desenhava anel + barra
tremendo e os cacos dela — uma barra que o jogador nunca tinha visto um quadro
antes. O que ele via era o SELO do ritual. Então é o selo que quebra, no mesmo
lugar e do mesmo tamanho em que estava:

  EVOLUIR   o par "1 -> 2": a seta racha ao meio e as metades caem pros lados,
            o "2" despenca e some antes, o "1" fica até o fim (a torre não subiu).
  CAPTURAR  o ícone de captura embaixo da seta de posse vira quatro cacos. A
            seta de posse fica: é desenhada pela relíquia (TowerHintChips) e
            volta sozinha pra cor/lado do dono assim que o ritual é apagado.
  VENDER    a moeda parte ao meio e o número do troco cai junto.

Mesma gramática do andaime da obra (ObraAndaime): na PREPARAÇÃO o selo inteiro
treme e pisca (mesmo tremor e piscada que a barra tinha), no GOLPE clareia, e
CANCEL_SHATTER_DELAY depois racha. O projétil do golpe (CancelStrike._bar_point)
mira o centro do selo. No blefe mordido os "K" da risada continuam por cima.

Tudo procedural, zero arte nova: os cacos são pedaços da própria textura do
selo (draw_texture_rect_region), com o contorno escuro de 8 direções dos selos
vivos — no corte ele vira a borda da rachadura.

O CARIMBO (mark_fields) sai em ritual_freeze.mark_cancelled_ritual, antes de o
ritual ser apagado, e vai no retrato junto com cancel_marks: "selo" +
"selo_de"/"selo_para" (níveis) ou "selo_ouro" (troco). Ritual PAUSADO não tinha
selo na tela e segue com a barra antiga.

Desligar: InterruptSceneTuning.glyph_break_enabled = false.
```

<a id="center"></a>
## `center`

```
A posição NÃO é carimbada: é recalculada a cada quadro com as mesmas contas do
ritual vivo, que foram separadas em funções pra isso
(RenderOrders.ritual_coin_center_y / ritual_pair_center_y, e
CaptureProgressGlyph.center). Motivo: o par "1 -> 2" é preso na borda de cima da
TELA (_ritual_glyph_visible_y) e o ícone de captura também (_chip_anchor), e no
online cada lado tem a própria câmera — carimbar a posição do host erraria no
cliente.

O topo da barra usado é RenderOrders.RITUAL_WORD_FALLBACK_BAR_TOP (-34): o
CastRing vivo já foi liberado quando a cena desenha, e desde que ele perdeu o
BarBg o ritual vivo também cai nesse mesmo -34 (RenderOrders._cast_bar_top). Se
a barra voltar pro CastRing com outro Y, as duas contas se separam aqui.

A moeda e o par são sempre o 1º selo da pilha: venda não tem ícone de arquétipo
(RitualTypeGlyph.slot_of devolve "") e na evolução o par toma o lugar dele.
```
