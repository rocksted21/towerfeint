extends RefCounted
class_name SlimeFusion
## slime_fusion.gd — FUSÃO do Slime (Lumali, 2026-09-25): a slime que morre se
## junta à slime aliada mais próxima da mesma lane, que ganha vida e cresce.
## Substituiu a Divisão (dava corpo novo = ponto extra no núcleo por PERDER a
## briga). Só tropa com "slime_fusion" nos stats entra aqui.
## ver docs/notas/troops__slime_fusion.md#cabecalho

const TUNING: SlimeFusionTuning = preload("res://tuning/slime_fusion_tuning.tres")
## Vida máxima original de quem recebe (antes da 1ª fusão) — base do teto.
const BASE_MAX_KEY := "fusion_base_max_hp"
## Multiplicador do corpo lido por troop_visuals.gd.
const SCALE_KEY := "fusion_scale"
## Gosma que voa da morta até a aliada.
const BLOB_SCENE := preload("res://scenes/effects/SlimeFusionBlob.tscn")


## Chamado do funil de dano quando `dead` acabou de zerar a vida.
static func fuse_dying(game, ts, dead: Dictionary) -> void:
	if not TUNING.enabled or not bool(ts._troop_stats(dead).get("slime_fusion", false)):
		return
	var target := _nearest_slime(game, ts, dead)
	if target.is_empty():
		return
	var old_max: int = ts._troop_max_hp(target)
	var base_max := int(target.get(BASE_MAX_KEY, old_max))
	target[BASE_MAX_KEY] = base_max
	var gained := maxi(roundi(float(ts._troop_max_hp(dead)) * TUNING.hp_ratio), 1)
	var new_max := mini(old_max + gained, roundi(float(base_max) * TUNING.max_hp_growth))
	if new_max > old_max and old_max > 0:
		target["variant_hp_scale"] = float(target.get("variant_hp_scale", 1.0)) * float(new_max) / float(old_max)
	var hp := int(target.get("hp", 0))
	var healed := mini(hp + gained, ts._troop_max_hp(target)) - hp
	target["hp"] = hp + maxi(healed, 0)
	# O resto é VISUAL e acontece na chegada da gosma (ver slime_fusion_blob.gd).
	var blob := BLOB_SCENE.instantiate() as Node2D
	if blob == null:
		return
	var from: Vector2 = ts._troop_world_position(dead)
	blob.call("launch", game, ts, target, from, maxi(healed, 0))
	game.add_child(blob)
	# Online: o cliente não simula — recebe a gosma como viagem de efeito.
	if game.net_match != null:
		game.net_match.record_ultimate_travel(BLOB_SCENE.resource_path, from, ts._troop_world_position(target), TUNING.blob_seconds, 1)


static func _nearest_slime(game, ts, dead: Dictionary) -> Dictionary:
	var best: Dictionary = {}
	var best_distance := TUNING.radius_cells
	for other in game.troops:
		if is_same(other, dead) or ts._group_count(other) <= 0 or str(other.get("team", "")) != str(dead.get("team", "")):
			continue
		if not bool(ts._troop_stats(other).get("slime_fusion", false)) or not ts._same_lane(dead, other):
			continue
		var distance: float = ts._combat_distance(dead, other)
		if distance > best_distance:
			continue
		best_distance = distance
		best = other
	return best
