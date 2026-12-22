# despixellab — tirar o "cheiro de PixelLab" de um sprite

`tools/pixelart/despixellab.py`. Pos-processamento determinístico, sem IA e sem
gastar geração.

## o que estava errado (medido 2026-09-16)

A queixa era "contorno grosso demais" comparado ao CraftPix. Medindo a mão do
PixelLab (48×48) contra a torre CraftPix (`Torre_Infernal_Alcance_Nivel1`, 80×96):

| | CraftPix | PixelLab |
|---|---|---|
| cores | 23 | 53 |
| borda em preto puro `(0,0,0)` | 31% | 91% |
| espessura do contorno | 2,79 px | **1,64 px** |

O contorno do PixelLab é mais FINO. O que lê como pesado é ele ser **preto
absoluto em volta de tudo**, e o miolo ter o dobro de cores (degradê onde o
CraftPix é chapado). Gerar em canvas maior não conserta isso — só destrói o
estilo.

## as duas passadas

1. `recolor_contorno` — pixel de borda quase-preto vira um tom escuro da cor
   vizinha do miolo. A busca pela amostra **cresce** de raio 2 até 6: arte
   escura (a base infernal nível 2 tem só 42% dos pixels acima do limiar, contra
   55% da mão) não acha vizinho claro perto e ficava com a borda intacta.
2. `achatar_paleta` — quantiza pra 23 cores, sem dither, preservando o alpha.

## como medir o resultado

`medir()` devolve (n_cores, % da borda quase-preta). **Cuidado**: em arte
escura o "% quase-preto" continua alto DEPOIS do tratamento, porque o marrom
escuro legítimo também é escuro. O número que julga é **preto PURO `(0,0,0)`**
— esse vai a 0%, igual ao CraftPix.

## quem já passou por aqui

- Torre Infernal de Alcance, os 3 níveis (`*_Mao/east_animations/`)
- Torre Infernal Base, os 3 níveis — 71 PNGs tratados **no lugar**, nenhum
  `.tres` ou cena mudou.

## importa_mao.py

`tools/pixelart/importa_mao.py` baixa uma animação do PixelLab, passa o
despixellab em cada frame e escreve o `SpriteFrames`. O Backblaze devolve 403
pro user-agent padrão do urllib — o script manda `curl/8.0`.
