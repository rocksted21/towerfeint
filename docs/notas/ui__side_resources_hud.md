# Notas de `scripts/ui/side_resources_hud.gd`

Escrito pelo Codex em 2026-09-26 (sem nota, sem ligar); ligado por Claude na
mesma noite, ver `match__hero_mana.md#painel`. Painel de OURO (+ MANA) abaixo
da engrenagem (azul) e do relógio (vermelho), vida numérica em cima de cada
núcleo. Posição em pixel de tela, sem mexer na câmera; redesenho por sujeira a
20 Hz (`UiRefresh`). Reescreve `game.hero_gold_anchor` e `game.hero_plate_rect`
pra o leilão e os recortes da aula mirarem o painel.

<a id="custos"></a>
## Custo na barra de mana + "não" que treme (2026-09-28)

Pedido: faltava um jeito de mostrar o custo de ATACAR, ESCUDO e INTERROMPER
(os dois primeiros viraram UM TOQUE e perderam o botão com preço). Mockup
aprovado antes:

- Saíram as palavras "OURO" e "MANA": moeda + número numa linha, pips sem
  rótulo. O espaço virou a fileira de ícones, e o painel ficou da MESMA altura
  (`gold_height` 50 + `mana_height` 56 = os 72 + 34 de antes). A engrenagem
  não saiu do lugar.
- Ícones (`scripts/ui/mana_cost_row.gd`): ATACAR, ESCUDO e INTERROMPER em uma
  fileira centralizada dentro do painel; acendem quando os pips cheios pagam,
  apagado = `cost_icon_off`. Mesmos ícones do anel/botão (`attack_icon`,
  `shield_icon`, `ACTION_ICONS.interrupt`). Aparece nos dois painéis (dá pra
  ler a mana do rival).
- Toque sem mana (`SideResourcesHud.refuse_mana`): o painel daquele time treme
  `refuse_seconds` e os pips que faltam ficam vermelhos, com o som "Erro".
  Chamado em: ESCUDO sob ataque, torre inimiga sem mana (a ficha abre igual)
  e botão INTERROMPER na obra.
- Isso SUBSTITUI o ESCUDO AGENDADO: chave `shield_queue` no
  `tower_assault_tuning.tres` (false). Motivo: mana enche 1 pip/10 s e o
  ataque dura 6 s + 1,5 s de aviso, então o agendado quase sempre desistia
  sozinho ("toquei e nada aconteceu"), e ainda escondia a lição de guardar mana.

**2026-09-29 — ícones de custo SAÍRAM** (pedido dele: "pode tirar os ícones dali
sim"): as cartas já mostram o custo dentro (pips). `cost_icons = false` e
`mana_height` 64 → 26 no .tres (o painel acaba logo abaixo dos pips, sem buraco).
O tremor e os pips vermelhos do "sem mana" continuam. Backup:
`../backups/tira-icones-custo-2026-09-29/`.

Knobs no `side_resources_hud_tuning.tres` (`cost_icons`, `cost_icon_size`,
`refuse_*`). Online: só desenho local. Não rodado.

<a id="ouro-se-mexendo"></a>
## Ouro se mexendo + "sem ouro" (2026-10-01)

Com `gold_flow_fx_tuning.enabled`, a moeda e o número do OURO saíram do
`_draw_gold` (que agora só desenha a caixa) e moram no `GoldFlowOverlay`:
caça-níquel quando o número muda, brilho dourado no ganho e vermelho no gasto.
`refuse_gold` é o irmão do `refuse_mana`: o painel treme (os dois tremores
somam em `panel_shake`), o número fica vermelho e o selo diz FALTAM N. Ver
docs/notas/ui__gold_flow_fx.md.


<a id="ouro-na-placa"></a>

## OURO NA PLACA, MANA SÓ NO QUADRO (2026-10-01)

Pedido dele: "a mana já está em dois lugares... não olho a dock inimiga, olho a mana no
meio... tira o gold e a mana da dock, dos dois lados, simétrico; o gold vai à direita da
barra de mana e XP, simétrico ao marcador de nível do outro lado". Os cantos liberados
viraram as cartas +MANA/+OURO (ver heroes__base__hero_home_task.md#cartas).

- `show_mana = false`: a mana sai do canto (fica só no quadro do herói, desenhado pela
  casa). O brilho de carga do canto (`mana_charge_overlay`) e as faíscas casa→painel
  (`hero_house_layer._draw_sparks`) saem junto.
- `gold_on_plate = true`: `gold_rects[team]` deixa de ser o canto e vira uma caixinha
  (`plate_gold_size`, px de tela) à direita do `back` do quadro (`LevelPlate.layout`),
  a `plate_gold_gap` px de MUNDO. Como TUDO do ouro lê `gold_rects`, vai junto: moeda +
  caça-níquel + brilho (`gold_flow_fx`, altura da linha = `line_height(rect)`), o selo
  ±N/FALTAM N (`gold_gain_chip`, sempre à direita da caixinha), o tremor do sem ouro, a
  âncora do leilão (`hero_gold_anchor`) e o recorte do tutorial (`hero_plate_rect`).
- Sem mana no canto, o "não" da mana (carta sem mana) treme a FILEIRA DE MANA do quadro e
  pinta de vermelho os pips que faltam (`hero_house_layer._draw_refusal`,
  `SideResourcesHUD.mana_refusal`); o ouro não treme mais por falta de mana.
- `corner_tops["left"/"right"]`: o topo livre de cada canto, pras cartas de cima.
- VIDA continua no canto, igual.

Voltar ao antigo: `show_mana = true` e `gold_on_plate = false` no .tres.

