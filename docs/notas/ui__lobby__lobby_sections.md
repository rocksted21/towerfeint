# Notas de `scripts/ui/lobby/lobby_sections.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
2026-09-22. A tela ONLINE passou a ter dois assuntos que NÃO aparecem juntos:

  FILA   = o cartaz da ranqueada + o rodapé (temporada, ranking, sala)
  AMIGO  = criar sala, entrar por código e a lista de salas abertas

Antes os dois estavam empilhados na mesma tela, e era isso que achatava a
ranqueada: ela era só o primeiro item de uma lista de oito. Agora a sala de
amigo é uma PORTA no rodapé da fila, e o botão "← FILA" volta.

Entrar numa sala (estado != "livre") apaga os dois lados e acende o painel da
sala; e força a view pra AMIGO, porque é do lado dele que esse painel mora.
Sair da sala deixa o jogador onde ele estava — não teleporta de volta pra
fila no meio de uma tentativa de conectar.

set_room_state (lobby_layout) continua sendo a porta de entrada de quem é de
rede; ele só repassa pra cá. Quem quiser trocar de lado na mão usa
LobbySections.set_view.
```
