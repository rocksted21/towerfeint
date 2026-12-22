# Notas de `scripts/towers/tower_build_icon_row.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
tower_build_icon_row.gd — o PAR real + blefe dentro do menu de contexto de
uma célula vazia (ver tower_context_menu._render_context_menu).

─── HISTÓRICO ───
2026-08-28: quatro botões de texto ("Feint PORRADA 20"…).
2026-09-06: viraram uma fileira de ÍCONES de arquétipo (80px), só BLEFE.
2026-09-08: o usuário pediu o mesmo esquema do menu de upgrade — "usa o
  mesmo botão de MENTIR que ali está bom, ações reais em cima e as de
  mentira abaixo, o mesmo botão pras [quatro]". Então a fileira única virou
  DUAS fileiras de quatro colunas, e cada célula é o BOTÃO DE DOCK que o
  menu de upgrade já usa (TowerUpgradeIconRow._dock_button): ícone inteiro,
  chip escuro com o preço no canto, tarja preta com UMA palavra no rodapé.
  Fileira de cima = CONSTRUÇÃO real (ícone do arquétipo, palavra CONSTRUIR,
  ids "build:<slot>"); fileira de baixo = o BLEFE (a máscara de MENTIR,
  palavra MENTIR, ids "feint_build:<slot>"). O arquétipo é lido pelo ÍCONE,
  igual EVOLUIR/MENTIR do menu de upgrade — a palavra na tarja diz só o
  verbo.

─── POR QUE APAGADO EM VEZ DE ESCONDIDO ───
Numa célula onde a torre não cabe (alcance/especial num vão de 1), o botão
fica APAGADO, não some: um botão que desaparece ensina que a torre não
existe; um apagado ensina que ELA NÃO CABE AQUI. Quem decide é o próprio
footprint (_resolve_tower_anchor + _is_tower_footprint_free), a mesma
checagem da construção real. O BLEFE também apaga por OURO (exige o valor
em caixa mesmo sem debitar, ver EconomyTuning.feint_charges_stake); a
CONSTRUÇÃO real nunca apaga por ouro — ela pode ficar PRÉ-MARCADA esperando
a renda (ver beat_cycle.consume_blue_queued_order), igual ao botão EVOLUIR.
```

<a id="build-row"></a>
## `build_row`

```
Desenha A fileira em `menu` começando em `y` e devolve a altura ocupada.
`on_press` recebe (id, cell) — hoje só "feint_build:<slot>", resolvido em
tower_context_menu._queue_tower_menu_action.

ERA UM PAR (CONSTRUIR em cima, MENTIR embaixo, com FeintLinkArrow ligando as
colunas) até 2026-09-22. O CONSTRUIR do tabuleiro saiu inteiro nesse dia:
torre nova só nasce pelo dock, e ter o mesmo botão em dois lugares fazia o
jogador ler o menu do MENTIR como "o menu de construção". Junto saíram
`_link_arrows`, `ROW_GAP`, `include_feint`, `feint_only` e `panel_width`
(este último existia só por causa da faixa de MIRA, que também saiu).
```

<a id="sem-numero"></a>
## MENTIR sem número (2026-09-09)

```
O chip dourado no canto era lido como preço de loja ("achei que tinha que
pagar ouro pra blefar"). A aposta continua valendo — ela apaga o cartão —,
ela só não vira etiqueta. Em 2026-09-22 a moeda com "0" que o menu de
MENTIR mostrava no lugar saiu pelo mesmo motivo (ver
docs/notas/towers__feint_card_mark.md).
```

<a id="feint-only"></a>
## `feint-only`

```
MENTIR DO DOCK ABRE O MENU DE CONSTRUÇÃO (2026-09-17, pedido do usuário).

Antes: MENTIR no dock acendia um véu AMARELO (retículo de mira) em toda a
zona e nas torres; tocar numa célula vazia abria o menu "CÉLULA VAZIA" com
as DUAS fileiras (CONSTRUIR real em cima, máscaras MENTIR embaixo). O
amarelo destoava do azul da construção e a dupla fileira confundia.

Agora: MENTIR no dock não desenha véu nenhum — vale a mesma zona azul da
construção (BuildZoneRelightLayer acende com qualquer ação armada, e
render_field._draw_targeting_overlay pula o "feint"). Tocar numa célula
vazia de qualquer fileira da zona abre o menu com `feint_only`:
  • título MENTIR, em ciano desde 2026-09-22;
  • UMA fileira, com o ícone do ARQUÉTIPO (não a máscara) em FANTASMA ciano
    e a máscara carimbada no canto (ver FeintCardMark), e a palavra MENTIR
    na tarja. A moeda + 0 foi embora em 2026-09-22: lia como loja;
  • cartão apagado se a torre não cabe na célula (_slot_fits) ou se o ouro
    não sustenta a aposta (FeintAffordability.can_bluff).
O clique segue o mesmo "feint_build:<slot>" de sempre.

Desde 2026-09-22 este é o ÚNICO menu que uma célula vazia abre — clicar no
chão sem MENTIR armado não abre nada.
```

<a id="cartao-grande"></a>
## `cartao-grande` (2026-09-22)

```
A fileira do MENTIR deixou de usar o cartão 104x84 do menu de torre e passou
a ter o dela: 152x124, tarja do nome 34 e a palavra em corpo 18 (o piso de
rótulo de botão da REGRA ZERO — o 13 de antes era herança do "CONSTRUIR",
palavra comprida que não existe mais aqui).

A CONTA, pra quem for mexer de novo: a área jogável tem 688px (960 de
viewport menos os dois docks de 136). A fileira pede
ROW_MARGIN_X*2 + BTN_W*4 + BTN_GAP*3 = 24 + 608 + 24 = 656 — sobram 32px.
É o teto: não dá pra passar de ~160 de largura por cartão sem quebrar a
fileira em duas linhas.

O menu de uma torre de pé (EVOLUIR/ENVIAR/VENDER) NÃO mudou: continua no
104x84 de TowerUpgradeIconRow. Só o `band_h` virou parâmetro de
_dock_button pra esta fileira poder pedir a tarja maior.
```
