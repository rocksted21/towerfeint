extends RefCounted
## kill_bounty.gd — OURO DE ABATE (2026-09-28): tropa que morre paga ouro pro
## time rival (quem matou) e a moedinha voa do corpo até o OURO dele.
## Host paga; o cliente só vê a moeda (retrato "kcoin").
## ver docs/notas/match__kill_bounty.md#cabecalho
const TUNING: KillBountyTuning = preload("res://tuning/kill_bounty_tuning.tres")
const ChipScript = preload("res://scripts/ui/gold_gain_chip.gd")
const CHIP_NAME := "GoldGainChip"
## O painel de OURO conta todo ganho sozinho (gold_flow_fx.gd, 2026-10-01).
const FLOW_TUNING = preload("res://tuning/gold_flow_fx_tuning.tres")


## Do funil de morte (TroopCombatDamage._on_group_killed).
static func on_killed(game: Node2D, troop: Dictionary) -> void:
	if not TUNING.enabled or game.game_over:
		return
	if game.net_match != null and game.net_match.is_client():
		return
	var amount: int = amount_for(troop)
	if amount <= 0:
		return
	var killer: String = "red" if str(troop.get("team", "")) == "blue" else "blue"
	if killer == "blue":
		game.blue_gold += amount
	else:
		game.red_gold += amount
	var at: Vector2 = game.troop_system._troop_world_position(troop)
	show_coin(game, killer, at, amount)
	if game.net_match != null:
		game.net_match.record_kill_coin(at, killer, amount)


## Quanto esta tropa paga (0 = nada).
static func amount_for(troop: Dictionary) -> int:
	var skip_types_value: Variant = TUNING.get("skip_types")
	if skip_types_value is PackedStringArray and skip_types_value.has(str(troop.get("type", ""))):
		return 0
	if not bool(TUNING.get("pay_split_children")) and int(troop.get("slime_generation", 0)) > 0:
		return 0
	var table_value: Variant = TUNING.get("gold_by_level")
	if not table_value is PackedInt32Array:
		return 0
	var table: PackedInt32Array = table_value
	if table.is_empty():
		return 0
	var level: int = clampi(int(troop.get("visual_level", 1)), 1, table.size())
	return maxi(int(table[level - 1]), 0)


## O selo "(moeda) +N" ao lado do OURO (host aqui; cliente pelo retrato).
## Só o do time local, salvo `show_rival_chip`.
static func show_coin(game: Node2D, team: String, _at: Vector2, amount: int) -> void:
	if not TUNING.show_chip or amount <= 0 or game.hud == null:
		return
	# Com o painel contando todo ganho, o +N já sai de lá — aqui sairia dobrado.
	if FLOW_TUNING.enabled and FLOW_TUNING.chip_gains:
		return
	if team != game._local_build_team() and not TUNING.show_rival_chip:
		return
	var chip = game.hud.get_node_or_null(CHIP_NAME)
	if chip == null:
		chip = ChipScript.new()
		chip.name = CHIP_NAME
		chip.setup(game, TUNING)
		game.hud.add_child(chip)
	chip.add(team, amount)
