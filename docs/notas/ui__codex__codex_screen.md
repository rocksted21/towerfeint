# Notas de `scripts/ui/codex/codex_screen.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
codex_screen.gd — a tela do CODEX (scenes/ui/Codex.tscn), aberta pelo botão
do Título. Tela PRÓPRIA e não um painel na escolha de herói: foi a decisão
do usuário em 2026-09-02 — a tela de herói já carrega grade de heróis,
loadout de ultimate, torre extra e dificuldade, e enfiar o mapa inteiro da
metaprogressão lá dentro viraria aperto no celular.

O que ela mostra: tudo que dá pra conquistar, liberado ou não, nos três
eixos (torres / ultimates / provocações), mais o nível de conta no topo.
É também onde o jogador EQUIPA as provocações que vão pro leque da partida.

A cena é só a casca (fundo + este script). Todo o resto nasce aqui, mesmo
padrão de hero_select.gd — e as peças visuais vêm de UIKit, as mesmas da
tela de herói, pros dois lugares parecerem o mesmo jogo.
```

<a id="tab-size"></a>
## `TAB_SIZE`

```
Abas 196×44 (2026-09-03, eram 240×58 com fonte 20): três pílulas enormes
ocupavam a mesma altura que uma linha inteira de cartões, e a tela só
conseguia mostrar dois cartões abaixo delas. A aba é navegação, não
conteúdo — encolher aqui é altura que vai direto pro codex.
4 abas desde 2026-09-03 (entrou EVENTOS): 4x196 + separação passava da
largura base do jogo (960, ver project.godot) e a última pílula encostava na
borda. 168 é o maior valor em que as quatro cabem com folga.
```

<a id="button"></a>
## `button`

```
Pílula, não card() (2026-09-02, padronização): sem a moldura 9-patch
não existe mais "SelectionRing" pra marcar a aba ativa — a marca
vira só o `modulate` (branco = ativa, esmaecida = inativa), MESMA
regra que já marca o card de herói selecionado (ver hero_card.gd:
set_selected) e o painel de cor do pill_button já muda de tom
sozinho no hover, então a diferença continua clara.
```
