# Notas de `scripts/rituals/stage_hide.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
stage_hide.gd — "sai da frente": um valor 0..1 que sobe enquanto uma cena
dramática está no ar e desce quando ela sai, andando por RELÓGIO DE PAREDE.

Existe porque a cena do INTERROMPER (ver cancel_scene.gd) roda com
Engine.time_scale = 0: nesses segundos `delta` é literalmente zero, então
qualquer fade que dependa dele fica congelado no meio do caminho — inclusive
o recolhimento do nome do herói, que já existia e é dirigido por delta (ver
hero_nameplate_fold.gd). Aqui o passo sai da diferença de Time.get_ticks_msec
entre dois frames, que continua andando com o mundo parado.

Um por camada que precisa sumir (a placa do herói, as bandeiras das torres).
Guardar o valor em vez de recalcular a partir do relógio da pausa é o que dá
a VOLTA de graça: quando o congelamento acaba não existe mais âncora de
tempo nenhuma pra contar a saída, e a camada voltaria num piscar.
```
