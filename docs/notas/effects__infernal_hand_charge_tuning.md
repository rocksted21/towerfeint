# Notas de `scripts/effects/infernal_hand_charge_tuning.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
infernal_hand_charge_tuning.gd — tuning da cerimônia das mãos da Torre
Infernal Alcance (ver infernal_hand_charge.gd e InfernalTower._infernal_
imp_fire), num Resource editável pelo Inspector (regra do projeto: valor
de ajuste vira .tres, não const espalhada pelo script).
Instância padrão em res://tuning/infernal_hand_charge_tuning.tres.

Pedido do usuário 2026-09-05, junto com a arte nova da torre (duas mãos
demoníacas em chamas ocupando dois tiles): "soltasse fogo no meio delas e
criasse um ponto de energia onde então desse ponto disparasse algo". São
três batidas — brasa em cada mão, convergência no Centro, estouro de onde
sai o sopro que a torre já tinha.

O ORÇAMENTO DE TEMPO É A COISA MAIS IMPORTANTE AQUI: a Alcance é a
metralhadora do Infernal (INFERNAL_IMP_COOLDOWN = 0.54s, meio-dano), e
quem carrega-e-solta neste time é o Beholder (Torre_Vampire_Especial).
A cerimônia inteira tem que caber no tempo morto que já existia entre o
disparo e o golpe — subir `converge_duration` muito acima de ~0.15
começa a transformar esta torre num Beholder ruim.
```

<a id="converge-duration"></a>
## `converge_duration`

```
Quanto tempo as duas brasas levam da mão até o Centro. É também o atraso
que InfernalTower coloca ANTES do sopro nascer (e, junto, antes do golpe
cair — ver INFERNAL_DRAGON_BREATH_HIT_DELAY, que continua contando a
partir do sopro). Ler o aviso de orçamento no topo antes de subir.
```

<a id="flash-to-breath-delay"></a>
## `flash_to_breath_delay`

```
A PAUSA entre o estouro no Centro e o sopro sair (pedido do usuário
2026-09-05: "assim dá a impressão que o fogo saiu ali da fagulha mesmo").
Sem ela o clarão e o cone nascem no mesmo frame e o olho lê como uma coisa
só; com ela lê como causa e efeito. O clarão SEGURA o pico durante esta
janela em vez de já começar a apagar (ver _collide), senão a pausa vira um
buraco escuro entre as duas coisas.

Entra SOMADA a converge_duration no orçamento de tempo — ler o aviso no
topo. Com os dois no padrão a cerimônia dá 0.16s, contra 0.54s de cooldown.
```

<a id="swirl-px-by-level"></a>
## `swirl_px_by_level`

```
Quanto as brasas "arqueiam" pro lado no caminho até o Centro, em pixels,
por nível da torre (1/2/3). Zero = linha reta. As duas arqueiam pro mesmo
lado de rotação, então o que se lê é um redemoinho fechando, não duas
curvas espelhadas. É o degrau visual de nível 2/3 pedido: nível 1 é seco
e direto, nível 3 gira antes de estourar.
```

## hand-release-frame

Em qual frame da animação `attack` da mão o fogo é solto (0-based). O
`InfernalRangeHandAnimator` estica ou encolhe o `speed_scale` da animação pra
esse frame cair no mesmo instante que o sopro nasce
(`converge_duration + flash_to_breath_delay`). Com os 9 frames vindos do
PixelLab, o meio da abertura é o frame 3.

`hand_speed_scale_range` é a trava: um `charge_delay` curtíssimo faria a
animação virar borrão e um longo demais faria ela congelar.
