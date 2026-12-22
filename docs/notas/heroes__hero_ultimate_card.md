# Notas de `scripts/heroes/hero_ultimate_card.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
hero_ultimate_card.gd — O CARTÃO DE APRESENTAÇÃO DO HERÓI: a faixa que
atravessa a tela na abertura do ultimate, com linhas de velocidade na cor
dele, o nome do golpe e o herói estourando pra fora da faixa.

─────────────── POR QUE ISTO EXISTE (2026-09-07) ───────────────
Pedido do usuário, com duas referências de tela ("é tipo isso, uma
apresentação do herói"): faixa larga inclinada, fundo azul com riscos de
velocidade, título pequeno em cima do título grande, e o personagem
invadindo a faixa pela direita. Depois: "aparecer apenas o herói, com esse
fundo legal — é um card né, com uma arte, e talvez o nome do ultimate
aparecendo também".

Ele SUBSTITUI a faixa de nome antiga (o PixelWordFont solto no meio da tela,
ver HeroUltimateStage._update_banner): dois tratamentos do mesmo nome na
mesma cena competiam entre si. O código da faixa continua lá, intacto, pra
quem quiser voltar atrás.

─────────────── O TEMPO É O DA MÚSICA ───────────────
A abertura dura a intro da faixa do herói (ver HeroUltimateBeatTuning) e ela
traz três pulsos antes da batida forte. O cartão usa os três:
  pulso 1  →  a faixa ENTRA voando da direita
  pulso 2  →  o herói e o nome do golpe estouram dentro dela
  batida   →  clarão branco, o cartão sai de tela e o herói pousa no campo
Herói ainda não sincronizado com a música (`beat = 0`) cai num ritmo fixo
equivalente, contado pra trás a partir do pouso — o cartão funciona pros
quatro desde já.

─────────────── TEMPO REAL, IGUAL AO RESTO DA CENA ───────────────
Não anima sozinho: quem chama `tick(delta)` é o HeroUltimateStage, com o
mesmo delta de relógio de parede que ele já usa (Time.get_ticks_msec). O
mundo está congelado durante a abertura — um Tween ou um `_process` daqui
andariam no tempo do motor e o cartão sairia de compasso com a música no
3x.
```

<a id="band-height"></a>
## `BAND_HEIGHT`

```
─────────────────────── GEOMETRIA DA FAIXA ───────────────────────
Altura da faixa e onde ela cruza a tela (fração da altura). Acima do meio:
o centro exato é onde o herói está pendurado esperando o pouso.
148 -> 200 em 2026-09-07 (pedido do usuário: "o fundo que você fez poderia
ser um pouco mais gordo, maior de cima pra baixo"). São 37% da altura da
tela — cartaz, não tarja.
```

<a id="title-lead-seconds"></a>
## `TITLE_LEAD_SECONDS`

```
Quanto o TEXTO (nome do herói + nome do golpe) se adianta em relação ao
estouro do herói. Sem isso os dois entram juntos no mesmo pulso e o nome
só termina de assentar no finalzinho da abertura — "quase não dá pra ler"
(relato do usuário, 2026-09-08). Com esse adianto o texto entra pela
esquerda enquanto a faixa ainda está deslizando, e já está parado e legível
quando o herói estoura.
```

<a id="bloco-4"></a>
## `bloco-4`

```
O NOME DO GOLPE, LEGÍVEL (2026-09-07, relato do usuário: "a cor da letra
do nome do ult ficou muito igual ao fundo"). Era a cor CRUA do herói em
cima de uma faixa feita da mesma cor — "NOITE DE SANGUE" em vermelho sobre
vermelho. Duas correções, juntas:
 1. a letra usa a cor do herói CLAREADA (mantém a identidade, sai do tom
    do fundo);
 2. uma cópia quase preta entra ATRÁS, deslocada — a sombra dura dos
    cartazes de arcade, que é o que separa letra de fundo em qualquer
    cor que a faixa venha a ter.
```

<a id="build-art"></a>
## `_build_art`

```
A ARTE DO HERÓI no cartão. Se existir um BUSTO dele em
res://ui/retratos/<herói>_busto.png, é ele que entra — arte feita pro cartão,
com o enquadramento e o nível de detalhe que uma faixa de 200px pede.

Sem busto, cai no sprite de batalha animado (HeroSpritePreview): de perfil,
encarando o nome do golpe (a folha do LADO já é desenhada olhando pra
esquerda, ver match_renderer._draw_hero) e no gesto de ATAQUE, porque o
cartão anuncia o golpe e não o herói parado.

É um `if` de arquivo e não uma tabela de propósito: pra ligar o busto de um
herói novo basta soltar o PNG na pasta com o nome certo — ninguém precisa
vir aqui editar código.
```

<a id="word-material"></a>
## `_word_material`

```
Os glifos do PixelWordFont são silhueta recolorida por shader, e esse shader
ESCREVE a cor por cima em vez de multiplicar — então o `modulate` do Control
não apaga a palavra sozinho. Quem some com ela é o alfa do `word_color`, no
material que build() compartilha entre os glifos (mesma armadilha
documentada em HeroUltimateStage._set_banner_alpha).
```

<a id="title-in"></a>
## `title_in`

```
TEXTO: entra pela ESQUERDA, contra o herói — é o encontro dos dois no meio
que faz o cartão parecer uma coisa só em vez de dois enfeites. Ele arranca
ANTES do herói (title_in em vez de pop) pra já estar parado e legível
quando o estouro acontece.
```
