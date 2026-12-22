# Notas de `scripts/ui/dock_team_tint.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
Cor das MOLDURAS dos dois docks laterais da HUD (MatchHUD.tscn LeftDock /
RightDock).

Até 2026-09-04 a cena vinha com LeftDock azul fixo (Style_Blue) e RightDock
vermelho fixo (Style_Red), herança da época em que o vermelho era "o outro
lado". Só que os DOIS docks são do JOGADOR LOCAL — esquerdo = construir,
direito = ações de ritual (ver MatchUI._build_hud) — e mostrar o jogo pra
alguém de fora deixou isso claro: quem olhou de fora achou que o dock
vermelho era o do adversário (pedido do usuário 2026-09-04).

Agora os dois seguem a cor do time de QUEM ESTÁ OLHANDO A TELA
(`_local_build_team()`): host/IA/tutorial = azul nos dois, cliente online
(que joga de vermelho) = vermelho nos dois. Assim a cor da moldura vira
"isto é seu", e não "isto é do time vermelho".

visual_theme.gd não tem class_name (é DADO puro, ver o cabeçalho lá) — todo
mundo no projeto chega nele por preload, igual arcane_feint_match.gd faz.
```

<a id="apply"></a>
## `apply`

```
`team` = time do jogador LOCAL. Os DOIS docks ficam na cor dele porque os
dois são dele: esquerdo constrói, direito age. Nada do adversário mora aqui
desde 2026-09-04 — o ouro e a vida dele foram pra placa do herói no
tabuleiro (ver scripts/heroes/hero_status_pip.gd).
```
