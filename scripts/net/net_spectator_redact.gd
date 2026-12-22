extends RefCounted
## net_spectator_redact.gd — o retrato da PLATEIA sem segredo de ninguém
## (2026-09-25, "visão neutra"): cada lado aparece pra quem assiste do jeito
## que o RIVAL o vê. Mentira vira a obra que ela imita, o ouro já vem com a
## aposta escondida, o PREPARAR vira só "tem preparo" e a janela de revelação
## perde a marca de BLEFE. Sem class_name de propósito (regra em net_stream_pacer.gd).
## ver docs/notas/net__net_spectator_redact.md#cabecalho

## Rituais que viajam com `type` (obra, evolução, captura...).
const _RITUAL_KEYS := [
	"blue_active", "red_active", "blue_project", "red_project",
	"blue_paused_project", "red_paused_project",
]
## A mentira e a ação de verdade que ela imita (o que o rival lê).
const _LIE_TO_TRUTH := {
	"feint": "tower", "feint_upgrade": "upgrade", "feint_capture": "capture",
	"feint_profane": "profane", "feint_sell": "sell", "feint_send": "send",
}
const _ENTRY_KEYS := ["reveal_entries", "combat_intro_entries"]

## Cópia rasa de `full` com só as chaves de segredo trocadas — `full` é o
## mesmo retrato do convidado e NUNCA é tocado aqui.
static func neutral(full: Dictionary) -> Dictionary:
	var out := full.duplicate(false)
	for team in ["blue", "red"]:
		# Mesma conta de HeroPlateMetrics.spendable_gold (só desconta se cabe).
		var stake := _lie_stake(full, team)
		var gold := int(full.get(team + "_gold", 0))
		if stake > 0 and gold >= stake:
			out[team + "_gold"] = gold - stake
	for key in _RITUAL_KEYS:
		if full.has(key):
			out[key] = _as_truth(full[key])
	for key in _ENTRY_KEYS:
		if full.has(key):
			out[key] = _entries_as_truth(full[key])
	if full.has("hero_prepare"):
		out["hero_prepare"] = _prepare_shell(full["hero_prepare"])
	return out

## O ouro que a placa do RIVAL esconde por causa de uma mentira em pé — a
## mesma conta de GoldLedger.reserved_display pro lado que não é o local.
static func _lie_stake(full: Dictionary, team: String) -> int:
	for key in [team + "_active", team + "_project"]:
		var ritual: Variant = full.get(key)
		if ritual is Dictionary and str(ritual.get("type", "")).begins_with("feint"):
			return int(ritual.get("cost", 0))
	return 0

static func _as_truth(ritual: Variant) -> Variant:
	if not ritual is Dictionary:
		return ritual
	var kind := str(ritual.get("type", ""))
	if not _LIE_TO_TRUTH.has(kind):
		return ritual
	var copy: Dictionary = ritual.duplicate()
	copy["type"] = _LIE_TO_TRUTH[kind]
	return copy

static func _entries_as_truth(entries: Variant) -> Variant:
	if not entries is Array:
		return entries
	var out: Array = []
	for entry in entries:
		if entry is Dictionary:
			var copy: Dictionary = _as_truth(entry).duplicate()
			copy["bluff"] = false
			out.append(copy)
		else:
			out.append(entry)
	return out

## PREPARAR: de cada lado só "tem preparo" (a virada), nunca O QUÊ.
static func _prepare_shell(state: Variant) -> Variant:
	if not state is Dictionary:
		return state
	var out := {}
	for team in state:
		var side: Variant = state[team]
		if side is Dictionary and not side.is_empty():
			out[team] = {"beat": int(side.get("beat", 0))}
	return out
