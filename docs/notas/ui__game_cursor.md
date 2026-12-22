# Notas de `scripts/ui/game_cursor.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
Autoload global: troca o cursor do sistema pelo cursor de jogo assim que o
jogo abre — pedido do usuário 2026-08-28: com a tela cheia de tropas o
mouse padrão do SO se perde no meio da arte. Vale pra qualquer tela
(Título, menus, partida), não só pra dentro da partida.
```

<a id="cursor-scale"></a>
## `CURSOR_SCALE`

```
Pedido do usuário 2026-08-28: "tá pequeno, vamos aumentar 3x" —
set_custom_mouse_cursor desenha a textura no tamanho nativo dela (sem
parâmetro de escala), então o aumento tem que virar pixels de verdade:
redimensiona a Image em NEAREST (mantém o pixel-art quadriculado, sem
borrão) e monta uma ImageTexture nova nesse tamanho.
```
