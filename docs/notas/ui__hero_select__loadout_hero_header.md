# Notas de `scripts/ui/hero_select/loadout_hero_header.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
loadout_hero_header.gd — o topo da janela de LOADOUT: retrato + nome do
herói + a tag dele (2026-09-08).

─── POR QUE ELE EXISTE ───
A janela abria com o nome do herói escrito na fonte da marca e mais nada —
e o usuário, olhando o print, disse que a tela "não parece o mesmo jogo" da
escolha de herói. Ela não parecia mesmo: a tela de herói é feita de
RETRATO + NOME + CHIP (ver hero_card.gd), e a janela que abre a partir do
botão LOADOUT daquele card não repetia nenhuma das três coisas.

Agora repete, com as MESMAS peças (UIKit.portrait, o mesmo
HeroSpritePreview animado do card, UIKit.chip e HeroSelectCard.HERO_TAGS) —
o card tocado continua na tela, deitado, virando o cabeçalho da janela.
```

<a id="name-font-size"></a>
## `NAME_FONT_SIZE`

```
Mesmo corpo do título da tela de herói (ver hero_select._style_title): a
janela abre POR CIMA dela, e dois títulos na mesma fonte em tamanhos
diferentes, um atrás do outro, é o "parecem dois jogos" que o padrão
existe pra evitar.
```

<a id="bloco-3"></a>
## `bloco-3`

```
O NOME é quem estica, e o chip vai colado na borda direita — o mesmo
cabeçalho do codex (voltar | título elástico | nível à direita, ver
codex_screen._build_header). Na 1ª versão quem esticava era o chip, e
ele acabava CENTRALIZADO na sobra: ficava boiando no meio do vazio,
longe do nome e longe da borda, sem pertencer a nenhum dos dois.
```

<a id="show-hero"></a>
## `show_hero`

```
Redesenha o cabeçalho pro herói dado. Reconstrói retrato e chip em vez de
trocar a textura: o retrato é uma árvore de quatro nós (fundo, recorte,
sprite animado, aro) e o sprite guarda o próprio estado de animação — trocar
a árvore inteira é mais barato de manter que sincronizar cada um deles.
```
