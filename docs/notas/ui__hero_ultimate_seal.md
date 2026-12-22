# Notas de `scripts/ui/hero_ultimate_seal.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
hero_ultimate_seal.gd — o SELO do botão de ultimate: a moldura dourada que
racha e o contador "1/1". Só isso; o brilho/pulso/partículas do botão são
do HeroUltimateButtonFx e a regra é do HeroUltimateSystem. Arquivo próprio
pra não engordar mais o MatchUI.gd (mesmo motivo do FX).

Pedido do usuário 2026-09-06, junto com a queda da carga (o ultimate virou
UM uso por partida liberado o jogo inteiro, ver
HeroUltimateSystem.BUTTON_TITLE): "moldura que se rompe e coloca 1/1 no
botão, de um jeito legível... algo simples que sinalize bem". Nada de texto
explicando que o golpe é defensivo — decisão dele: "ele vai saber; se não
souber vai testar e sabe na próxima".

A leitura que isto precisa dar, em 1 segundo e sem tutorial:
  1. "tem alguma coisa aqui que os outros botões não têm" → a moldura
     dourada, que só este botão usa no dock inteiro;
  2. "é UM, e é contável" → 1/1 no mesmo cantinho onde os outros botões
     põem o preço (ver MatchUI._style_dock_button, bloco do CostChip) — o
     olho já procura número naquele canto;
  3. "acabou" → a moldura racha em cacos no instante do uso e o contador
     cai pra 0/1. O botão apagado sozinho não dizia se tinha acabado ou se
     ainda ia voltar.

Estado por-botão em meta (set_meta/get_meta), igual HeroUltimateButtonFx.
```

<a id="crack"></a>
## `_crack`

```
O rompimento: 8 cacos dourados saindo da borda + a moldura sumindo. Roda
UMA vez, no frame em que `used` vira true (ver update). Os cacos nascem no
PAI do botão porque o botão tem clip_contents=true (ver
MatchUI._style_dock_button) e cortaria tudo na borda — mesmo motivo do
_leak_emitter do HeroUltimateButtonFx.
```

<a id="contador-grande"></a>
## O "1/1" cresceu (2026-09-20)

```
"Esse número dele tá meio apagado e pequeno, dê um jeito nisso, é um jogo pra
celular."

O rótulo não tinha override de FONTE — caía na fonte do tema em corpo 15, que
no celular vira borrão ao lado do 2/2 vermelho do INTERROMPER. Agora é a fonte
pixel do jogo em corpo 18 e o chip cresceu de 30x22 pra 62x26 pra caber.
A cor gasta (SPENT) continua: 0/1 apagado é a leitura de "já usei".
```
