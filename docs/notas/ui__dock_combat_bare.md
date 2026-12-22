# Notas de `scripts/ui/dock_combat_bare.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
dock_combat_bare.gd — no COMBATE os botões apagados da dock perdem o PREÇO
(2026-09-23). Pedido do usuário, com print da fase de combate: só 3 botões
acendem ali (ULTIMATE, EMOTE, INTERROMPER) e o resto "polui". Ele pesou
tirar os outros e manter pela simetria e pela memória dos botões.

O que pesou na escolha:
  - SUMIR com os botões quebra duas coisas: a memória de onde cada um mora e
    o CLIQUE GUARDADO (tocar na dock durante o combate pré-arma a jogada da
    próxima janela, ver TurnPhase.buffer). Botão invisível não recebe toque.
  - ALFA 50% deixaria eles MAIS visíveis que hoje: o apagado do combate já é
    o locked_tint (0.20, 0.20, 0.26), ou seja ~20% de brilho.
  - O que ainda sujava eram os NÚMEROS de preço (o elemento mais claro de um
    botão apagado). No combate preço não serve pra nada.

Então: no combate, botão apagado fica com ícone escuro + nome, sem chip de
preço. Ficam INTEIROS o INTERROMPER (o botão do combate, com a régua de
cargas) e o botão com clique GUARDADO (o "seu dedo já está aqui").

Mecânica: esconde CostChip/ActionCost/CostLabel e guarda a visibilidade de
antes em meta — EVOLUIR/ENVIAR nunca mostram preço e continuam sem na volta.
Sai cedo quando o estado do botão não mudou (o dock redesenha a 20 Hz).
Desliga em relight_tuning.tres -> locked_hide_price. Pra apagar ainda mais,
o número é o locked_tint (mesmo arquivo).
```
