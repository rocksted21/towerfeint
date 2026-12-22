# Notas de `scripts/ui/hero_select/loadout_modal.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
loadout_modal.gd — a janela de LOADOUT, aberta pelo botão LOADOUT de um card
da tela de escolha de herói (ver hero_card.gd / hero_select._open_loadout).

─── O QUE ELA MOSTRA ───
Tudo que o jogador LEVA pra partida: a build de tropas (por arquétipo de
torre), o ultimate, o hino e as provocações. Nada disso mora na tela de
herói desde 2026-09-02 — com ULTIMATE + HINO expostos inline nos quatro
cards a coluna esticava mais que a tela e a grade de heróis saía pela
borda. Aqui é por herói, por cima de tudo, e só quando o jogador pede.

─── O REDESENHO DE 2026-09-08 ───
Ela era uma SANFONA: cinco pílulas da largura da janela (TROPAS, TORRES,
ULTIMATES, HINO, EMOTES) e, dentro de TROPAS, mais quatro pílulas iguais
pros arquétipos. Abrir uma escondia as irmãs, porque era a única forma de o
conteúdo caber na altura. Duas queixas do usuário, com print:
  · "tá muito feio, não é intuitivo, tá com layout diferente um do outro" —
    a janela era uma pilha de botões e mais nada, sem uma linha do desenho
    da tela de herói (retrato, nome na fonte da marca, chip);
  · "clico em TROPAS e troca instantaneamente pro menu das tropas, que é
    quase igual à tela anterior... às vezes eu até acho que não mudou de
    tela" — dois níveis de sanfona desenhados com a MESMA peça, e o de
    cima sumindo, davam duas telas idênticas em sequência.

O desenho agora é uma PÁGINA de duas colunas, na largura de tela que a
janela já tinha e nunca usava:

  ┌──────────────────────────────────────────────────────────┐
  │ (retrato)  GORLAS            Dano / Defesa               │
  ├────────────┬─────────────────────────────────────────────┤
  │ ▸ TROPAS   │ TROPAS                a tropa de cada torre │
  │   TORRES   │ [PORRADA][ELITE][DISTÂNCIA][ESPECIAL]       │
  │   ULTIMATES│ ┌──────────┐ ┌──────────┐                   │
  │   HINO     │ │ cartão   │ │ cartão   │                   │
  │   EMOTES   │ └──────────┘ └──────────┘                   │
  ├────────────┴─────────────────────────────────────────────┤
  │                        FECHAR                            │
  └──────────────────────────────────────────────────────────┘

Três decisões carregam o conserto:
  1. a TRILHA da esquerda nunca some (loadout_rail.gd) — trocar de
     categoria muda um lado só, então não existe "a outra tela" com que
     confundir esta;
  2. cada nível de escolha anda num EIXO próprio — categoria desce pela
     esquerda, arquétipo atravessa em cima, conteúdo no meio — e cada um
     tem tamanho e peça própria (RailButton grande, RailButton pequeno,
     MetaCard), então nenhum nível se parece com o outro;
  3. o CABEÇALHO repete o card de herói que foi tocado (retrato animado +
     nome na fonte da marca + chip, ver loadout_hero_header.gd), que é o
     que amarra a janela à tela de onde ela nasceu.

Tudo em código, como o resto dos menus do projeto: a cena é do usuário e
não tem casca pronta pra esta janela (ver project_padrao_layout_telas).
```

<a id="swap-fade"></a>
## `SWAP_FADE`

```
O esmaecer-e-acender da coluna quando a categoria muda. Curto de propósito:
é só o bastante pra o olho registrar que ALGUMA COISA trocou de lugar —
sem isto a troca é instantânea e o jogador não vê que mudou (a queixa do
print). Não é uma transição de tela; a trilha ao lado não pisca.
```

<a id="pane-titles"></a>
## `PANE_TITLES`

```
O título de cada categoria. Só o título: a legenda miúda que ficava à
direita dele ("a tropa que sai de cada torre") saiu em 2026-09-08 a pedido
do usuário — "coisas que não precisam, remova; tá na cara que tropas saem da
torre". Ela era, além de óbvia, o último texto em corpo 15 desta tela (ver a
REGRA ZERO do CLAUDE.md). O que a categoria decide, quem diz é o conteúdo.
```

<a id="bloco-4"></a>
## `bloco-4`

```
set_anchors_and_offsets_preset, NÃO set_anchors_preset (bug encontrado
2026-09-03 medindo a janela: ela tinha tamanho ZERO). set_anchors_preset
recalcula os offsets pra PRESERVAR o retângulo atual — e o retângulo
atual, num Control recém-criado que já tem pai, é 0×0. Os offsets viravam
-960/-540 e a janela nascia com tamanho zero pra sempre. Três coisas
quebravam de uma vez, todas silenciosamente: o CenterContainer não tinha
o que centralizar, o `Dim` não escurecia nem recebia clique, e um
`mouse_filter = STOP` de área zero não bloqueia nada — dava pra trocar de
herói clicando ATRAVÉS da janela aberta.
```

<a id="center"></a>
## `center`

```
CenterContainer, não anchor manual 0.5+offset (2026-09-02, bug com print:
a janela abria deslocada e cortada). A conta "ancora em 50% e desloca
metade do tamanho" depende do tamanho do PAI já estar certo no instante
em que a propriedade é lida — e o painel ainda nem tinha entrado na
árvore quando essas contas rodavam.
```

<a id="bloco-6"></a>
## `bloco-6`

```
O herói grande do fundo entra AQUI, entre a moldura e o conteúdo: ele
tem que ficar por cima do painel e por baixo de tudo que se lê ou se
toca — inclusive do fio do cabeçalho, que passa sobre as pernas dele e é
metade do efeito de "está atrás". Ver loadout_hero_backdrop.gd.
```

<a id="build-frame"></a>
## `_build_frame`

```
Fundo PRÓPRIO e opaco, não UIKit.card() (2026-09-03): a moldura 9-patch do
pack quase não pinta nada no tamanho de uma janela inteira, e a tela de
herói aparecia inteira por trás do texto. Um StyleBoxFlat escuro com borda
resolve, e é a mesma linguagem das pílulas do resto da tela.
```

<a id="build-rule"></a>
## `_build_rule`

```
O fio entre o cabeçalho do herói e a página. É a única peça nova de
desenho da janela: sem ele o retrato do herói e a trilha de categorias
ficam no mesmo bloco, e o cabeçalho perde a função de dizer "isto tudo
abaixo é DESTE herói".
```

<a id="soon"></a>
## `soon`

```
TORRES ainda não tem conteúdo (2026-09-04, pedido do usuário: "faça o
botão, que não temos ainda"). O aviso é um cartão travado da mesma peça
dos outros — a categoria abre e diz honestamente que está vazia, em vez
de abrir pra um branco que parece defeito.

RESOLVIDO em 2026-09-18: o cartão "EM BREVE" saiu e entrou
TowerAimLoadoutRow (ver
docs/notas/ui__hero_select__tower_aim_loadout_row.md) — a mira PADRÃO por
arquétipo, não a torre inteira (alcance/cadência continuam fora do
loadout). "TORRES ainda não recebe herói" (ver #open, abaixo) segue
valendo: a mira padrão é de CONTA.
```

<a id="open"></a>
## `open`

```
Chamado pelo botão LOADOUT de um card (ver hero_select._open_loadout).

TORRES e EMOTES não recebem herói — a build de torres futura é a mesma pros
quatro, e provocação é da CONTA e não do herói (a aba PROVOCAÇÕES do Codex
equipa o mesmo conjunto sem ter herói nenhum selecionado). As outras três
recebem, e TODAS precisam ser reavaliadas a cada abertura: uma variante ou
um golpe pode ter DESTRAVADO na última partida, e a janela é montada uma
vez só no _ready do hero_select e reaproveitada pra sempre.
```

<a id="bloco-11"></a>
## `bloco-11`

```
Uma categoria some quando a linha dela não tem nada a mostrar (herói sem
2º hino, por exemplo — ver o `visible` no fim de show_hero). A linha
escreve isso no próprio `visible`, então é preciso LER antes de o
`_show_category` abaixo reescrever a visibilidade de todas elas.
```

<a id="show-category"></a>
## `_show_category`

```
Mostra UMA categoria: acende a trilha, troca o título e deixa visível só o
nó de conteúdo dela.

`animate` é falso na abertura da janela (a janela inteira já está
aparecendo, um segundo fade por dentro dela só atrasaria a leitura) e
verdadeiro na troca de categoria, que é onde o jogador precisa VER que
alguma coisa mudou.
```
