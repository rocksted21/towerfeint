# Ícones das 4 ações — prompts do PixelLab

Os quatro botões do dock direito (FEINT / CAPTURAR / PROFANAR / INTERROMPER).
Gerado no PixelLab pela web, ajustado no Aseprite depois com a paleta do verbo
(`icone_<verbo>.gpl`, nesta mesma pasta — ver
`tools/palette/build_icon_palette.py`).

## Regras que valem pros quatro

**Objeto, nunca cena nem personagem.** No jogo o ícone aparece num espaço de
94×42px acima da tarja do nome. Personagem some, cena vira textura. Um objeto
só, centralizado, com silhueta fechada, é o que sobrevive.

**O neutro carrega o material, o acento carrega a magia.** Não pedir o objeto
inteiro pintado da cor do verbo — isso vira adesivo monocromático. O osso é
osso, o aço é aço; a cor do botão entra como brilho, energia, pano ou fenda
acesa. É assim que o ícone bate com o anel do botão sem virar uma mancha só.

**As cores** são as mesmas de `tuning/action_button_tuning.tres` — o ícone e o
anel do botão têm que ser o MESMO tom, não dois parecidos. Estão copiadas à
mão em `ACCENTS`, no topo de `tools/palette/build_icon_palette.py`: mudou a
cor do anel no `.tres`, muda lá também e roda o script de novo.

A ferramenta **UI Elements** (creator > UI > UI Elements) tem um campo
`Color palette (optional)`, texto livre no formato "cor e cor". A cor vai
ALI, e NAO no prompt -- repetir nos dois satura demais.

| verbo | cor do anel | campo `Color palette` |
|---|---|---|
| feint | `#59E0FF` | `bone white and bright cyan` |
| capturar | `#FFCC59` | `grey stone and golden yellow` |
| profanar | `#BF6EFF` | `grey stone and violet purple` |
| interromper | `#FF5959` | `steel grey and red` |

Neutro primeiro, acento depois -- e o neutro tem que dominar. Se sair
monocromatico demais, inverter pra `bright cyan accents on bone white` e
comparar.

## Configuração

- Canvas **64×64**. Não 32 (o desenho não cabe e o jogo estica) e não 128 (o
  botão só mostra ~42px de altura, detalhe demais vira ruído).
- Fundo **transparente**.
- Contorno: **escuro, uma cor só** — o ícone fica sobre painel preto, sem
  contorno ele sangra no fundo.
- Sombreamento: **médio**. Sombreamento pesado a 64px vira sujeira.
- **Mesma seed** nos quatro, se der: é o que faz os quatro parecerem da mesma
  mão.

Os outros geradores do PixelLab (Create/Objects) tem controle de paleta POR
ARQUIVO ("Limit colors used" / "Force colors" / "Color reduction palette").
O UI Elements nao -- so o campo de texto acima. Nao faz falta no fluxo
escolhido: a paleta de verdade entra depois, no Aseprite, com a `.gpl`.

## Os prompts

### FEINT — máscara

```
a single theatrical mask, hollow empty eye slits glowing from inside, one
hairline crack across the cheek, thick dark outline, centered single object,
transparent background, strong readable silhouette
```

Por que máscara: é o símbolo universal de blefe, e foi o único que apareceu
em 432 ícones dos packs. O brilho ciano nos vazios do olho é o que amarra com
o anel — a máscara em si continua osso.

### CAPTURAR — bandeira fincada

```
a banner flag planted into the top of a stone tower, cloth furling to the
right, dark iron pole, thick dark outline, centered single object,
transparent background, strong readable silhouette
```

Este é o que mais importa acertar: é o único dos quatro sem substituto
decente nos packs (hoje é uma seta verde que lê "melhorar", não "tomar"). A
bandeira fincada é o desenho que diz território tomado sem depender do
rótulo.

### PROFANAR — selo rachado

```
a round carved stone seal disc with a rune in the center, cracked down the
middle, glowing ooze seeping out of the crack, thick dark outline, centered
single object, transparent background, strong readable silhouette
```

Selo e não caveira: profanar SELA a torre por N viradas (`PROFANAR_BEATS`).
O ícone conta a regra em vez de só dizer "coisa macabra". Caveira já é o
vocabulário do necromante no resto do jogo.

### INTERROMPER — espadas quebrando

```
two crossed swords forming an X, the front blade snapping in half at the
middle, energy flashing at the break, shards flying outward, thick dark
outline, centered single object, transparent background, strong readable
silhouette
```

O X é a forma; a lâmina quebrando é o que diferencia de "duelo". Cancelar
tem que ter destruição — é a única ação do jogo que DESFAZ algo.

## Depois de baixar

1. Salvar como `ui/icones/botoes_ui/acao_<verbo>.png` (sobrescrevendo os
   atuais, que são de pack). Os nomes já estão em
   `TowerStats.ACTION_ICONS` — não precisa mexer em código.
2. Aseprite: `Load Palette` → `paletas/icone_<verbo>.gpl`.
3. Se o ajuste manual ficar chato, `tools/palette/recolor_with_ramp.py` faz o
   casamento por degrau de luminosidade automaticamente (nunca sobrescreve,
   gera `_rico.png` do lado).
4. `godot --headless --path . --import` — PNG novo nasce sem `.import`.
