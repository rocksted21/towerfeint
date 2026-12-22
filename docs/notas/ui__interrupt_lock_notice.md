# Notas de `scripts/ui/interrupt_lock_notice.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
Caixa AO LADO (à esquerda) do INTERROMPER dizendo por que ele apagou mesmo
com carga: há um blefe SEU de pé, e a regra é "ou blefa, ou interrompe"
(FeintLock, 2026-09-22). Pedido do usuário 2026-09-23: "o botão apaga e se
eu clicar não funciona — está certo, mas tem que aparecer o motivo".

Aparece só quando os três valem juntos: fase em que dá pra interromper
(TurnPhase.can_interrupt), carga na mão (charges > 0) e FeintLock bloqueando.
Sem carga o motivo já é a régua de recarga no próprio botão, então não fala.
Mesmo corpo da frase embaixo da barra do meio (20, fonte pixel), vermelho do
INTERROMPER, fundo escuro atrás pra ler em cima da lane. Texto, corpo, fundo
e folga em action_button_tuning.tres, grupo "Aviso do INTERROMPER travado".
Por quadro só lê duas coisas baratas; o nó só é mexido quando o estado muda.
```

<a id="so-no-toque"></a>
## `so-no-toque`

```
Mesmo dia, 2ª passada (ele: "é pra aparecer somente se clicar em cima, não
ficar direto; aparecer de forma elegante e sumir também"). A caixa não fica
mais de pé enquanto o blefe durar: nasce no TOQUE no INTERROMPER travado
(gui_input do botão — desabilitado não emite `pressed`), com bipe de erro.
Entra deslizando da direita + crescendo 0,9 -> 1 + acendendo (in_seconds),
fica hold_seconds, e sai sumindo e encolhendo um tico (out_seconds). Tudo em
relógio de parede (o combate pode estar em 3x). Se o blefe acabar no meio,
pula direto pra saída. Texto: "OU BLEFA, OU INTERROMPE!".
```

<a id="ultimate"></a>
## `ultimate` (2026-09-23)

```
A mesma caixa serve o ULTIMATE (build(game, "ultimate")): texto
ultimate_lock_text, dourado ultimate_lock_color, e sai pro lado de DENTRO da
dock esquerda (à direita do botão), deslizando espelhada. Aparece quando: não
é fase de decisão, ainda tem uso e FeintLock.blocks_ultimate.
```

<a id="reta-final"></a>
## RETA FINAL (2026-09-23)

```
A mesma caixa explica a RETA FINAL (InterruptFinalStretch): aparece sozinha
quando as tropas ficam a até 2 grids da chegada → sai
"NÃO DÁ MAIS / PRA INTERROMPER" (interrupt_stretch_text, multilinha, no
action_button_tuning.tres). O toque no botão depois também pode chamá-la.

O texto agora é escolhido NO TOQUE (_reason / _set_reason_text), não na
montagem. Ordem: o blefe só é motivo com o verbo aberto (can_interrupt), e a
reta final fecha o can_interrupt — então os dois nunca disputam. Sem carga e
fora da reta final, a caixa continua calada: o motivo já está na régua.
```
