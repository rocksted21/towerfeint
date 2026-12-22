extends RefCounted
## troop_behaviors.gd — registro tipo de tropa -> script de comportamento
## (ver scripts/troops/troop_behavior.gd). Tropa sem entrada aqui não tem
## comportamento próprio nenhum — arcane_feint_match.gd cai no fallback
## genérico de sempre (hoje: projétil do Beholder). Adicionar uma tropa
## nova ao "script por tropa" é só criar o script em scripts/troops/ e
## ver docs/notas/data__troop_behaviors.md#cabecalho
const TROOP_BEHAVIORS := {
	"orc_hunter": preload("res://scripts/troops/orc_hunter_behavior.gd"),
	"lich": preload("res://scripts/troops/lich_behavior.gd"),
}
