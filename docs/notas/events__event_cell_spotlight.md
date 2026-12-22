# Notas de `scripts/events/event_cell_spotlight.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
event_cell_spotlight.gd — O BRILHO da célula do evento (2026-09-09).

A janela de chegada de evento manda "CORRA PRO BRILHO!"
(EventStage.CALL_TO_ACTION) e, até aqui, não brilhava nada: a célula tinha o
ícone do prêmio e o holofote P&B em volta, mas nenhum brilho NA célula.

Este módulo instancia res://scenes/events/destaque.tscn — a cena de brilho que o
usuário fez no editor — colada na posição da célula, com z_index uma casa ABAIXO
do ícone do evento (relativo ao z do marcador, não um número chapado). Vive e
morre junto com o marcador: MapEventSystem._show_marker acende,
MapEventSystem._hide_marker apaga. O GERADOR do apagão não tem marker_node
próprio e sai cedo de _show_marker, por isso o brilho é aceso ANTES daquela
saída — os três eventos brilham igual.

O `preprocess`: o evento nasce com o mundo parado (EventStage.begin põe
Engine.time_scale = 0) e, com delta zero, um CPUParticles2D nunca chega a emitir
a primeira partícula — o brilho ficaria invisível exatamente na janela que pede
pra correr até ele. Pôr `preprocess = lifetime` faz a emissão nascer com o campo
de partículas já cheio, sem depender de um único quadro de tempo passar.
```
