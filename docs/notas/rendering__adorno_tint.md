# rendering/adorno_tint.gd — o cenário perde cor pra torre ganhar

## cabecalho

Pedido de 2026-09-09: o adorno de herói (tumbas, ossos, rachaduras, esqueletos
das camadas `Adornos_sair` e `Adornos_fixos`) sai do pack com a MESMA saturação
da arte de jogo. Como ele cobre boa parte da zona de construção, a peça que o
jogador acabou de colocar não se destaca de um crânio pintado que está ali
desde o primeiro segundo.

A saída é abaixar o cenário em vez de subir a torre: a torre não muda em nada,
e mesmo assim "acende", porque agora é a coisa mais colorida do campo. Um
`ShaderMaterial` com `shaders/adorno_desatura.gdshader` (luminância Rec. 709 +
brilho) entra em cada TileMapLayer de adorno, em `TerrainArena._spawn_adorno`,
depois do `_strip`/`_place`.

O material vai só no TileMapLayer. As velas e outros props são filhos Node2D
das camadas e no Godot material não é herdado por filho — então a chama acesa
continua com a cor cheia, que é exatamente o que se quer: um ponto quente num
cenário frio.

`TerrainAdornoSair._sink` copia `material` pro fantasma junto com `modulate`;
sem isso a tumba piscaria em cor cheia no quadro em que a torre a esmaga.

## quanto

Dois pares de knobs no `terrain_arena_tuning.tres`, um pro adorno que sai
(`adorno_sair_*`) e um pro fixo (`adorno_fixo_*`), porque são leituras
diferentes: o que sai fica DEBAIXO da torre e o fixo é moldura de fundo.

Padrão 0.6 de saturação e 0.85 de brilho nos dois. Abaixo de ~0.4 o bioma
começa a virar papel de parede cinza e o campo perde identidade (o ponto do
adorno por herói era justamente ler de longe de quem é a metade); acima de
~0.8 não dá pra ver diferença. Se ainda faltar destaque, mexer em brilho
antes de saturação — escurecer separa camada de camada sem tirar o bioma.

## a armadilha do shader mudo

Primeira versão não mudou NADA na tela. A causa: a variável se chamava `flat`,
palavra reservada de shader. O Godot 4 não avisa em lugar nenhum que importe —
o material cai no padrão e a cena renderiza exatamente como antes, então
"olhar o jogo" dá falso-negativo, e `--headless` usa o renderizador dummy, que
nem tenta compilar.

Bancada pra isso: `tools/shader_probe.gd` (com janela, sem `--headless`) —
põe cada shader num ColorRect e o `SHADER ERROR` sai com arquivo e linha.
Rodar SEMPRE depois de mexer em `.gdshader`.
