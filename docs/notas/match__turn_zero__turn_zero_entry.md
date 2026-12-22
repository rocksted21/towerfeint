# Notas de `scripts/match/turn_zero/turn_zero_entry.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
turn_zero_entry.gd — UMA face do caça-níquel do TURNO ZERO (ver
turn_zero_system.gd), 2026-09-03.

Por que Resource e não const no código: regra do projeto — valor ajustável
vira .tres editável pelo Inspector. Aqui vale em dobro, porque o POOL é
justamente a coisa que vai crescer: as faces novas combinadas com o usuário
(BAÚ/RELICÁRIO e PROFANAÇÃO) entram duplicando uma entrada em
res://tuning/turn_zero_pool.tres, sem código novo nenhum. Ligar/desligar uma
face é o checkbox `enabled`.

O `rule` é a decisão de design mais importante do arquivo: é a ÚNICA
explicação que o jogador recebe sobre o evento sorteado (ver
turn_zero_screen.gd, rodapé do rolo). Se a regra de um evento não cabe em
~5 palavras, ele está complicado demais pra um jogo de 10 minutos — foi o
critério que o usuário usou pra cortar de 3 eventos simultâneos pra 1
sorteado.
```

<a id="id"></a>
## `id`

```
Chave lida pelo código pra ligar/desligar o sistema correspondente. Os ids
que o jogo entende hoje:
  "celulas" — células de força/defesa/velocidade (MapEventSystem
              ATTRIBUTE_PRIZES / attribute_cell_next_beat)
  "wave"    — relíquia WAVE GRÁTIS na célula central (MapEventSystem
              PRIZES / map_event_next_beat)
  "apagao"  — APAGÃO TOTAL (TowerSystem._tick_blackout)
  "forja"   — torre neutra (rolo da esquerda, não é evento)
Um id desconhecido não quebra nada: ele desliga TODOS os eventos, e a
partida roda limpa (é o que acontece com a face nova antes de o sistema
dela existir).
```

<a id="bloco-3"></a>
## `bloco-3`

```
PNG opcional pra face (16x16 ou 32x32, pixel art). Vazio = o rolo desenha
só o `label` grande — que é como ele nasce, porque os ícones de evento de
hoje são TileMapLayer/cena instanciada (ver scenes/EventMarker.tscn), não
textura solta. Apontar isto pra um PNG é o caminho de upgrade visual sem
tocar em código.
```
