# forge_tuning.gd — a Forja existe?

## cabecalho

2026-09-29, pedido dele: "tô pensando seriamente em tirar a torre neutra... ela tá
deixando o jogo complexo" → "desliga a forja... tira". `enabled = false`:
`MapLayout._move_starting_towers_to_zone` apaga a torre de `towers`/níveis/
arquétipo/variante antes de qualquer nó nascer. `neutral_tower_cell` continua
valendo como "o meio" (eventos e contas de distância usam), só não tem torre.

Some junto, sem código apagado: CAPTURAR (anel, dica CAPTURE, IA), bigorna, leilão
da Forja. A IA pulava pra captura no 1º lance da abertura — agora pula esse estágio
(`ritual_ai.gd`). O vão da Forja virou a CASA DOS DOIS HERÓIS (ver
`heroes__base__hero_base.md#casa-no-meio`).
