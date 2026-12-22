# Notas de `scripts/ui/dock_frames.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
dock_frames.gd — quem responde "quais são as MOLDURAS dos docks agora?"
(2026-09-06, quando a dock quebrou em duas).

Até hoje "LeftDock"/"RightDock" eram os próprios Panel com moldura, e três
arquivos diferentes pegavam `hud.get_node("LeftDock") as Panel` pra pintar
a borda (dock_team_tint), desenhar o relógio de fase em volta
(turn_phase_dock) e saber se o mouse está sobre a HUD (MatchUI).

Agora cada dock é um Control TRANSPARENTE que só agrupa, e a moldura mora
em dois Panel filhos — "Frame_Top" e "Frame_Bottom" (ver MatchHUD.tscn).
Se cada um daqueles três arquivos fosse aprender esses nomes por conta
própria, quebrar o dock em TRÊS um dia daria três bugs em três lugares.
Então a pergunta mora aqui, e só aqui.
```
