# Notas de `scripts/heroes/hero_ultimate_stage_tuning.gd`

<a id="cabecalho"></a>
## `cabecalho`

Eram const dentro de `hero_ultimate_stage.gd`. Viraram Resource em 2026-09-18,
junto do recorte por FAIXA.

Pedido do usuário: *"daí teríamos que mexer no visual do ult também, deixar
mais contido, pensado pra fazer em uma lane só."*

Viraram `.tres` e não const novas porque "quanto contido" é comparação na
tela, não número que se acerta de primeira — e a regra da casa é que valor de
tuning se ajusta no Inspector com o jogo rodando (ver
`feedback_tunable_via_inspector` na memória).

### Os defaults já vieram mais contidos

| campo | antes | agora |
| --- | --- | --- |
| `zoom_entry` | 1.85 | 1.55 |
| `veil_entry` | 1.0 | 0.82 |
| `veil_show` | 0.34 | 0.26 |
| `letterbox_ratio` | 0.105 | 0.072 |
| `spotlight_radius` | 58 | 50 |
| `spotlight_edge` | 52 | 46 |
| `shake_max` | 7.0 | 5.5 |

O golpe agora cai numa FAIXA só, e a moldura de "a tela inteira parou" era
grande demais pro tamanho do que acontece. **Nenhum destes números foi visto
rodando** — são um chute informado pro usuário arrastar no Inspector. Pra
voltar ao de antes é digitar a coluna da esquerda.

O pouso do herói também ficou mais contido por geometria, não por número: a
fileira de entrada agora sai de `HeroUltimateBand.row_of` (a faixa escolhida)
em vez do meio da lane larga, então a câmera já abre olhando pra metade certa
do campo.
