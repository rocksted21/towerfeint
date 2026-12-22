# Notas de `scripts/events/event_grab_tuning.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
event_grab_tuning.gd — os números da COMEMORAÇÃO DE EVENTO (2026-09-05), num
Resource editável pelo Inspector (regra do projeto: valor de tuning vira
.tres, não const espalhada — mesmo padrão de HeroMovementTuning /
HeroNameplateTuning). Instância padrão em
res://tuning/event_grab_tuning.tres.

─────────────── O QUE ISTO ENCENA ───────────────
Hoje o herói vencedor passa reto pela relíquia (a recompensa já foi resolvida
por INTENÇÃO, ver map_event_system.gd decisão 2) e volta pra base sem nenhum
sinal concreto de "consegui". A comemoração é um TIME STOP curto (o mesmo
Engine.time_scale = 0 do INTERROMPER, ver ritual_system._begin_dramatic_freeze
kind "event_grab") disparado quando o herói CHEGA na célula: o marcador do
chão some em alfa, a arte da conquista sobe acima da cabeça dele
(EventGrabCelebration.tscn) e o herói faz a pose de vitória. Só quando o
congelamento vence é que o prêmio de verdade é entregue
(map_event_system._grant_apply).

Todo tempo aqui é RELÓGIO DE PAREDE — o mundo está parado durante ele. O
progresso 0→1 sai da própria janela de congelamento
(game.freeze_started_ms/freeze_until_ms), que NetMatch._apply_freeze_window já
ancora no relógio local do cliente com a mesma duração do host, então os dois
lados desenham a mesma comemoração sem campo de tempo novo no protocolo.
```

<a id="icon-offset"></a>
## `icon_offset`

```
─────────────────── ARTE ACIMA DA CABEÇA ───────────────────
Deslocamento (em pixels de mundo) do nó da arte em relação à posição
DESENHADA do herói (HeroMotion.draw_pos, que já é a base dos pés). O herói
tem ~64px de altura e é desenhado com -12 de offset, então -72 põe a arte
logo acima da cabeça.
```
