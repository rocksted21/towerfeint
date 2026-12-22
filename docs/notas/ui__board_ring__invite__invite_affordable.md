# ui/board_ring/invite/invite_affordable.gd

## cabecalho

"O ouro paga?" com as MESMAS regras do anel (ver `board_ring_options.gd`):

- EVOLUIR: `order_planning.is_valid_target("upgrade", cell)` + nível efetivo (conta
  o EVOLUIR que já está no fogo, igual ao pré-agendamento do anel) < 3 + ouro
  gastável ≥ `_tower_upgrade_cost`.
- CAPTURAR: `_is_capturable_tower` (imunidade, rival capturando etc.) + ouro
  gastável ≥ `CAPTURE_COST`.

Ouro gastável = `spendable_gold` de `hero_plate_metrics.gd` (preload, não é classe global), o mesmo número da plaquinha (a
reserva da ordem selada já sai de fora).

`targets`: a onda acende toda torre sua que o anel abre (menos a que foi ENVIADA e
a Forja já sua — nela o anel não abre) e a relíquia que o anel abre MESMO SEM OURO
(dá pra blefar a captura). O brilho que fica (`keep`) é só onde o ouro paga. O
caldeirão entra sempre (é o PASSAR), só com o clarão.
