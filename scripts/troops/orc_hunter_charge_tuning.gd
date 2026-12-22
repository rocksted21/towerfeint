extends Resource
class_name OrcHunterChargeTuning
## orc_hunter_charge_tuning.gd — tuning da investida visual do Caçador Orc
## antes de arremessar a lança (ver troop_visuals.gd/_hunter_charge_phase e
## _hunter_charge_offset), num Resource editável pelo Inspector (regra do
## projeto: valor de ajuste vira .tres, não const espalhada pelo script).
## Instância padrão em res://tuning/orc_hunter_charge_tuning.tres.
## ver docs/notas/troops__orc_hunter_charge_tuning.md#cabecalho

## Quanto avança além da posição de origem, em pixels, no instante do
## arremesso (frame de impacto) — é aqui que a "força" do arremesso aparece.
@export var charge_distance_px: float = 13.0
## Quanto tempo trava no pico da investida, no instante exato do arremesso,
## antes de começar a voltar — a "travadinha" que sinaliza que a lança já
## saiu (pedido do usuário 2026-09-04).
@export var hit_hold_duration: float = 0.08
## Depois da travadinha, quanto tempo leva pra voltar da investida até a
## posição de origem, andando (ts._hunter_is_recovering troca a animação
## pra "walk" durante toda esta janela).
@export var recover_duration: float = 0.2
