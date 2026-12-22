# Notas de `scripts/towers/feint_card_mark.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
feint_card_mark.gd — o CARIMBO que faz um cartão do menu MENTIR parecer a
mentira DAQUELA torre.

PEDIDO DO USUÁRIO (2026-09-22): "ao clicar em MENTIR eu clico num grid e
abre o menu de construção normal... isso tá confundindo". O menu já era o
de blefe desde 2026-09-17 (feint_only em TowerBuildIconRow.build_pair), mas
era VISUALMENTE o mesmo cartão do CONSTRUIR: ícone do arquétipo cheio,
moeda dourada + 0 no canto e a mesma tarja. Lia como loja.

O que o cartão do MENTIR ganha aqui:
- o ícone do arquétipo vira FANTASMA ciano (é a torre, mas não é de verdade);
- a MÁSCARA do MENTIR carimbada no canto de cima, no lugar que era do chip
  de preço — o ícone da torre + o ícone da mentira em cima, que foi a ideia
  do usuário;
- a palavra MENTIR em ciano em vez do dourado;
- o mesmo anel ciano do botão MENTIR do dock (ActionButtonAccent), que é o
  fio ligando o botão apertado ao menu que abriu.

A moeda + 0 saiu junto (TowerUpgradeIconRow._dock_button perdeu o
`show_zero`): "custa zero" dito com moeda dourada é exatamente o desenho de
uma etiqueta de loja, que é o que a gente estava tentando não parecer.
```

<a id="ghost-tint"></a>
## `GHOST_TINT`

```
Fantasma, NÃO apagado. A ideia original era 40% de alpha, mas 40% é
exatamente a leitura de BOTÃO DESLIGADO neste menu — TowerBuildIconRow.DIMMED
apaga assim o cartão que não cabe na célula ou cuja aposta o ouro não
sustenta. Dois significados na mesma aparência.

Por isso o fantasma é COR + alpha alto (0.72) em vez de alpha baixo: o
cartão continua vivo e clicável à primeira vista, e o que muda é o tom.
O apagado de verdade continua multiplicando por cima (button.modulate),
então cartão bloqueado no menu de MENTIR fica mais fraco ainda.
```
