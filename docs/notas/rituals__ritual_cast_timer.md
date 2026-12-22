# Notas de `scripts/rituals/ritual_cast_timer.gd`

<a id="cabecalho"></a>
## `cabecalho`

2026-09-26, logo depois do SÓ COMBATE (ver `match__live_orders.md`). O
usuário perguntou se a torre devia subir na hora; a resposta foi não — o
tempo de obra é o que dá vida ao FEINT (sem ritual não há o que interromper
nem como mentir). Ele topou "dar mais uma chance": **5 segundos de cast, barra
visível na torre**.

Antes: `CombatPhaseTuning.cast_bar_seconds` (7 s) era COSMÉTICO — a barra
enchia em 7 s mas o ritual só fechava no começo da virada seguinte, ou seja,
quando a onda acabava (podia passar de 30 s). Ninguém lia aquilo.

Agora, com `TurnPhaseTuning.combat_only` e `cast_seconds > 0`:
- toda obra (torre, evoluir, capturar, vender, enviar, profanar e os blefes
  de cada uma) enche a barra em `cast_seconds` enquanto o herói está do lado;
- cheia, fecha na hora (`RitualProgress._complete_project`), no meio da luta;
- blefe que enche sem ser mordido é revelado na hora, com o atordoamento de
  sempre;
- sem o limite de "uma obra por onda": o herói fica livre e a próxima ordem
  guardada entra (ver `live_orders.gd`). Quem limita é o ouro.

Fora do cronômetro: INTERROMPER (é investida, não ritual) e HINO (segura
viradas inteiras, `HeroAnthemTuning.hold_beats`).

<a id="tick"></a>
## `tick`

HOST, todo quadro. Só dois dicionários (um ritual por time), então fica
dentro da regra de FPS. Progresso em `project.progress` (0 ->
`PROJECT_TICKS`), o mesmo campo de sempre — a barra
(`RitualLabels._project_progress_ratio`) e o retrato online leem dali sem
conta nova; o pedaço da virada NÃO é somado quando o ritual é cronometrado.

A virada ainda passa por `_advance_projects` pra: decair/soltar ritual com o
herói longe, derrubar mentira abandonada e ABRIR A DISPUTA de captura (os dois
no mesmo alvo). Na disputa a barra para em 99% e o leilão da virada decide.

<a id="pendente"></a>
## Pendente

- Nada rodado. O cliente online vê a barra andar no ritmo do retrato.
- Um número só pra tudo (pedido antigo dele: "um tempo só"). Se precisar,
  tempo por tipo de obra vira dicionário no .tres.
