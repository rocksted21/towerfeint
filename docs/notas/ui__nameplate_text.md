# Notas de `scripts/ui/nameplate_text.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
nameplate_text.gd — escreve texto na PLACA DE NOME do herói (ver
scripts/heroes/hero_nameplate_layer.gd) e na linha de ouro/vida embaixo
dela (hero_status_pip.gd), com a fonte do TÍTULO do jogo.

Pedido do usuário 2026-09-04: "essa fonte do nome do herói não está muito
legível, os números também não — é difícil trocar pra fonte do título do
jogo?". Era o pack de glifos soltos (PixelWordFont, o
craftpix-cyberpunk-font-effects): letras de silhueta larga, desenhadas pra
palavra GRANDE de emote no meio da tela, que a 11px em cima de um sprite
viram borrão. A fonte do título é a Press Start 2P (ver
scripts/ui/kit/game_logo.gd), pixel de verdade, desenhada pra tamanho
pequeno — é ela agora.

─── POR QUE ISSO FUNCIONA COM O SHADER DA PLACA ───
O canvas da placa carrega hero_nameplate.gdshader, que descarta o RGB da
textura e usa só o ALFA, tingindo pelo modulate de cada draw. Glifo de
fonte de verdade também chega como alfa (a cobertura da letra no atlas),
então draw_string passa pelo mesmo caminho sem mudar nada: sombra, halo e
texto continuam podendo ter cores diferentes no mesmo CanvasItem, e o
brilho corrido (`sweep_pos`) continua atravessando a palavra.

─── POR QUE LETRA POR LETRA ───
A placa ondula cada letra fora de fase quando o hino/ultimate toca (era o
`wave` do PixelWordFont). draw_string de uma vez não dá acesso a isso, e a
Press Start 2P é MONOESPAÇADA — então avançar caractere a caractere sai
idêntico ao texto inteiro, e ainda dá a onda de graça.
```

<a id="draw"></a>
## `draw`

```
Desenha `text` com o canto superior esquerdo em `origin` (draw_string
ancora pela BASE da linha, então o ascent entra aqui — quem chama pensa em
caixa, não em tipografia).

`wave`/`wave_speed`/`wave_phase`/`clock`: a ondulação por letra. wave = 0
desliga e o texto sai reto.
`ring`: quando > 0, cada letra é desenhada 4 vezes deslocada nas diagonais
em vez de uma vez no lugar — é assim que sai o HALO da placa acesa (o pack
antigo inflava o quad do glifo, o que não existe em fonte de verdade).
```
