# Notas de `scripts/ui/turn_zero/turn_zero_chest.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
turn_zero_chest.gd — o BAÚ que sorteia o evento da run, 2026-09-03.

Substituiu os dois rolos de caça-níquel da 1ª versão. Pedido do usuário
depois de ver aquilo rodando: a tela de sorteio separada foi descartada
inteira e o sorteio passou a acontecer DENTRO da tela de herói vs herói —
"o VS vai sumir em alpha e quero que no lugar dele entre o baú fazendo
sorteio... daí a gente aproveita mais essa tela". Ele está certo: a tela do
VS é a mais bonita da abertura e ficava 1,4s no ar pra ser trocada por uma
tela de UI.

A ARTE já existia e não precisou de nada novo: chests.png do pacote de
tesouros é uma folha de 10 colunas × 4 linhas de 32×32, em que as COLUNAS
são baús cada vez mais ornamentados e as LINHAS são o quanto de ouro tem
dentro (0 vazio → 3 transbordando). Ou seja, a folha já vinha com uma
animação de "encher" pronta — é ela que o sorteio usa: o baú vai enchendo
conforme a roleta desacelera, e quando para, está cheio. A coluna é
escolhida no Inspector (TurnZeroTuning.chest_column).

Desenhado à mão (`_draw`) e não com AnimatedSprite2D porque o tremor, a
respiração e o brilho são funções contínuas do MESMO progresso 0..1 que o
sistema escreve aqui — com nós seria preciso sincronizar três animações
separadas com um relógio externo.
```
