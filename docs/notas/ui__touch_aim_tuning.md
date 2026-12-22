# Notas de `scripts/ui/touch_aim_tuning.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
touch_aim_tuning.gd — os números da MIRA POR TOQUE (ver
scripts/ui/touch_place_aim.gd) num Resource editável pelo Inspector, regra do
projeto. Instância padrão em res://tuning/touch_aim_tuning.tres.
[[feedback_tunable_via_inspector]]
```

<a id="actions"></a>
## `actions`

```
Quais ações armadas passam pela mira de duas etapas. Só as que têm FOOTPRINT
(o fantasma preso ao dedo) por enquanto; capture/profane/feint em torre miram
uma torre que já está desenhada na tela, então o dedo tem um alvo grande e
visível pra acertar. Pra estender é só somar o nome aqui.
```

<a id="finger-offset"></a>
## `finger_offset`

```
Deslocamento, em pixel de MUNDO, entre o ponto que o dedo encosta e a célula
que a mira aponta. Negativo em Y = a torre nasce ACIMA do dedo, que é o ponto
inteiro: o polegar num celular cobre exatamente o quadrado que ele está
tentando escolher. Vector2.ZERO = mira embaixo do dedo (comportamento antigo).
Uma célula = 32 (game.CELL).
```

<a id="confirm-label"></a>
## `confirm_label`

```
O que está escrito neles. ASCII por padrão pelo mesmo motivo do X da ordem
agendada (scripts/ui/scheduled_order_cancel.gd): a fonte do tema é a Kozuka
Gothic Pro e ninguém conferiu se ela tem os glifos ✓ (U+2713) e ✕ (U+2715) —
um quadradinho vazio no botão que SELA a torre seria o pior lugar possível
pra descobrir que não tem. Quem quiser trocar, troca aqui e confere na tela.
```

## `ghost_alpha`

2026-09-24: o fantasma da torre na mira era `0.55` fixo em
`tower_ghost.gd` ("muito transparente, deixa em 75%"). Virou knob aqui:
`ghost_alpha` 0.75 (mirando) e `ghost_sealed_alpha` 0.35 (ordem AGENDADA,
que já era 0.35 e continua mais apagada pra ler como "ainda não é torre").
