# Notas de `scripts/ui/settings_button.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
Botão de engrenagem reaproveitado em Title/HeroSelect/MatchHUD — abre
Options.tscn como overlay solto na raiz da árvore (não troca de cena),
pra funcionar em cima do menu OU no meio da partida sem perder estado.
Passa por MenuHotkey (o mesmo autoload que escuta ESC) em vez de
instanciar direto, senão clicar aqui e apertar ESC em seguida abriria
dois overlays empilhados.

─── ÍCONE DESENHADO (2026-09-09) ───
O usuário no CELULAR: "o símbolo de engrenagem não carrega, carrega uns
números no lugar" — o glifo "⚙" (U+2699) não existe na fonte pixel do jogo
(Press Start 2P) e virava tofu / codepoint. Também estava pequeno demais
(font_size 32 num botão de 34px na MatchHUD).

Agora o cog é DESENHADO em _draw(): TEETH dentes (trapézios girando em volta
do centro) + um anel grosso pro corpo, escala com o botão (FILL = 0.94 do
lado menor). Sem fonte, sem asset PNG. SettingsButton.tscn perdeu o
`text = "⚙"` e o override de font_size. A instância da MatchHUD subiu de
34x34 pra 44x44 (offsets ajustados) pra dar alvo de dedo.
```
