# Notas de `scripts/heroes/hero_ultimate_stage.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
hero_ultimate_stage.gd — a DIREÇÃO DE CENA do ultimate de herói: câmera
(zoom + seguir o herói), tremor de tela, tarjas de cinema e a faixa com o
nome do golpe. Nada de regra de jogo aqui — dano, alvo e cadência moram em
scripts/heroes/hero_ultimate_system.gd, e o que cada herói FAZ mora em
scripts/heroes/ultimates/*.gd.

Existe separado por dois motivos:
 1. o motor não devia crescer pra dentro de câmera/overlay (era esse o
    problema do RECUAR antigo, que morava inteiro no arcane_feint_match.gd);
 2. isto roda em TEMPO REAL (Time.get_ticks_msec), o motor roda no tempo do
    JOGO. Durante o congelamento dramático da entrada o Engine.time_scale é
    0, o game._process corta o mundo inteiro e o `delta` chega zerado — a
    encenação PRECISA continuar andando ali (é justamente o momento mais
    importante dela), o dano não.

Chamada 1x por frame por game._process (uma linha, logo depois de
match_ui._update_event_dim_and_zoom) — inclusive durante o congelamento,
porque está ANTES do corte por time_scale.

O congelamento em si é o mesmo que a RELÍQUIA e o INTERROMPER já usam
(ritual_system._begin_dramatic_freeze), só que com kind "ultimate": esse
nome novo é o que mantém MatchUI._update_event_dim_and_zoom fora do
caminho: o véu/zoom da relíquia ignora kinds que não conhece, e a câmera
fica inteira nas mãos desta classe do começo ao fim do golpe — sem os dois
brigando pelo mesmo Camera2D no mesmo frame.
```

<a id="spotlight-shader"></a>
## `SPOTLIGHT_SHADER`

```
Dessatura tudo menos um círculo em volta do herói — o MESMO shader do véu
da relíquia (ver MatchUI._make_event_dim_overlay). Aqui o círculo é bem
maior: lá ele destaca UMA célula parada, aqui precisa caber o herói e o
estrago em volta dele.
```

<a id="zoom-entry"></a>
## `ZOOM_ENTRY`

```
Zoom RELATIVO ao de repouso (game.camera_base_zoom, hoje 2.0). Neste
projeto valor MAIOR amplia — ver a nota longa em MatchUI.EVENT_ZOOM_FACTOR,
que já custou um zoom invertido no passado.
ENTRY é a chegada — quadro parado, câmera em cima do herói. E é SÓ ali que
existe zoom: assim que o golpe começa a câmera volta inteira pro repouso
(2026-08-31, pedido do usuário: "o zoom deveria sair assim que o herói
começa a fazer o golpe, isso para todos os heróis" — com ele ligado durante
o show a chuva de meteoros do Infernal caía fora de quadro e o próprio
herói ficava espremido na borda da tela).
```

<a id="layer"></a>
## `_layer`

```
Duas camadas, e não uma: o VÉU precisa ficar ABAIXO da HUD (layer 5, ver
MatchHUD.tscn) pra dessaturar só o mundo e deixar os docks coloridos e
legíveis — mesma escolha do véu da relíquia (MatchUI._make_event_dim_overlay,
layer 2). Já as TARJAS e a FAIXA do nome precisam ficar ACIMA da HUD: tarja
de cinema que passa por trás do dock não é tarja de cinema, e a faixa não
pode correr o risco de nascer atrás de um painel.
```

<a id="open"></a>
## `open`

```
Sobe a cena: tarjas entram, véu acende, câmera vai pro herói e o nome do
golpe estoura no meio da tela. Chamada de HeroUltimateSystem._begin, no
mesmo frame do congelamento dramático.
`hero_id` e `entry_seconds` (2026-09-07) são o que o CARTÃO precisa: de quem
é a arte e quanto tempo a abertura dura — ele sai de tela exatamente no fim
dela, que é o instante do pouso e da batida forte da música. Sem hero_id
(chamada antiga) a cena cai na faixa de nome de sempre.
```

<a id="settle"></a>
## `settle`

```
Fim da chegada, começo do golpe: a câmera SAI do zoom e volta pro
enquadramento normal do tabuleiro, e o mundo recupera quase toda a cor. O
destaque que sobra é o facho em volta do herói (que continua seguindo ele) e
as tarjas — o suficiente pra continuar lendo como cena sem esconder o
espetáculo, que é o que o zoom estava fazendo.
```

<a id="bloco-7"></a>
## `bloco-7`

```
Último frame antes do desmonte: volta EXATA ao repouso. Sem isto o
zoom morre num valor quase-igual e a comparação de MatchUI
(`zoom != camera_base_zoom`) fica verdadeira pra sempre, com ela
reescrevendo a câmera todo frame pelo resto da partida.
```

<a id="framed-focus"></a>
## `_framed_focus`

```
O herói é o alvo da câmera, mas o tabuleiro é que manda no enquadramento:
com o herói na coluna 1 (o começo da lane, ver
HeroUltimateSystem.ENTRY_COLUMN), centrar nele de verdade deixaria METADE
da tela fora do mapa. Aqui o alvo é empurrado pra dentro até a moldura
visível caber no tabuleiro.
```

<a id="bloco-9"></a>
## `bloco-9`

```
Os glifos da faixa são SILHUETA preta recolorida por shader, e esse shader
ESCREVE COLOR por cima em vez de multiplicar (ver
PixelWordFont.RECOLOR_SHADER_CODE) — ou seja, o `modulate` do Control não
tem como apagar a faixa sozinho. Quem some com ela é o alfa do próprio
`word_color`, no material que PixelWordFont.build cria uma vez e
compartilha entre todos os glifos daquela palavra (ver _set_banner_alpha).
```

<a id="set-banner-alpha"></a>
## `_set_banner_alpha`

```
Ver a nota em _build_overlay: quem manda no sumiço da faixa é o alfa do
`word_color` do shader de recolorização, não o modulate do nó. O modulate
vai junto de qualquer jeito — é de graça e cobre a hipótese de a faixa um
dia passar a usar um material que respeite modulate.
```

<a id="canvas-xform"></a>
## `canvas_xform`

```
Centro/raio do círculo colorido em PIXEL DE TELA: a câmera está se
movendo e dando zoom durante o próprio efeito, então recalcula todo
frame. get_canvas_transform() já embute posição E zoom (mesma conta de
MatchUI._update_event_dim_and_zoom).
```
