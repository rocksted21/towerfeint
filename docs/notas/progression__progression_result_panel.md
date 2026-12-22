# Notas de `scripts/progression/progression_result_panel.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
progression_result_panel.gd — o bloco de METAPROGRESSÃO da tela de fim de
partida: XP ganho, barra do nível de conta e a lista do que destravou.

Mora aqui e não em MatchUI._show_game_over_screen de propósito: MatchUI.gd
já é um dos arquivos grandes do projeto, e este bloco não sabe nada de
partida — recebe o resultado, pergunta ao autoload Progression e devolve um
Control pronto pra entrar no VBox que já existe naquela tela.

Quem REGISTRA a partida é MatchUI, uma linha antes de chamar aqui: o
registro tem que acontecer mesmo que esta tela um dia deixe de mostrar o
bloco.
```
