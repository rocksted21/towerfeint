# Notas de `scripts/ui/confirm_prompt.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
confirm_prompt.gd — a janelinha de "tem certeza?" do jogo, em UIKit.

Nasceu do pedido do usuário 2026-09-05: "coloca uma janela de confirmação
pra o player dar OK ou cancelar informando a derrota caso ele queira". O
VOLTAR do menu de pausa, numa partida online, deixou de ser uma saída e
virou DESISTIR (ver scripts/net/net_surrender.gd) — ou seja, um clique
sozinho passou a PERDER a partida. Isso não pode acontecer sem uma pergunta
no meio.

Genérico de propósito (título/texto/rótulos vêm de fora) porque é o mesmo
desenho do aviso NOVO JOGADOR do lobby (scripts/ui/lobby/new_player_prompt.gd)
e a próxima confirmação do jogo não precisa reinventá-lo. Diferença pro
aviso do lobby: aquele é uma pergunta de sala com regra própria; este é só
sim/não.

─── DETALHE QUE IMPORTA: ÁRVORE PAUSADA ───
Quem mais usa isto é o menu de opções, que roda com `get_tree().paused =
true`. O véu herda o `process_mode` do pai (o menu já é PROCESS_MODE_ALWAYS),
mas quando o pai NÃO for, os botões nasceriam mortos — daí o ALWAYS
explícito abaixo, que custa nada e vale em qualquer parente.
```

<a id="build"></a>
## `build`

```
Monta a pergunta dentro de `root` (qualquer Control ou CanvasLayer) e
devolve o véu, pra quem chamou poder fechá-la por fora se precisar.
`on_confirm` / `on_cancel` recebem a resposta; `on_cancel` pode vir vazio
(aí CANCELAR só fecha).
```
