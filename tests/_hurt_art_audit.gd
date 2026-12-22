extends Node

const TroopArt := preload("res://scripts/data/troop_art.gd")
const TroopHurtArt := preload("res://scripts/data/troop_hurt_art.gd")

var _seen_paths: Dictionary = {}
var _entries: Array[Dictionary] = []

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/_hurt_art_baked"))
	for troop_type in TroopArt.TROOP_BODY_PATHS:
		_audit(str(troop_type), str(TroopArt.TROOP_BODY_PATHS[troop_type]))
	for troop_type in TroopArt.TROOP_TYPE_BODY_PATHS:
		_audit(str(troop_type), str(TroopArt.TROOP_TYPE_BODY_PATHS[troop_type]))
	var manifest := FileAccess.open("res://tests/_hurt_art_baked/manifest.json", FileAccess.WRITE)
	manifest.store_string(JSON.stringify(_entries, "\t"))
	get_tree().quit()

func _audit(troop_type: String, scene_path: String) -> void:
	if _seen_paths.has(scene_path):
		return
	_seen_paths[scene_path] = true
	var packed := load(scene_path) as PackedScene
	if packed == null:
		push_error("[HurtAudit] cena ausente: %s" % scene_path)
		return
	var root := packed.instantiate()
	var sprites := root.find_children("*", "AnimatedSprite2D", true, false)
	if sprites.is_empty():
		push_error("[HurtAudit] AnimatedSprite2D ausente: %s" % scene_path)
		root.free()
		return
	var sprite := sprites[0] as AnimatedSprite2D
	var before := _hurt_animation_count(sprite.sprite_frames)
	for facing in ["down", "side", "up"]:
		for level in range(1, 4):
			var animation := "hurt_%s_lvl%d" % [facing, level]
			if not sprite.sprite_frames.has_animation(animation):
				push_error("[HurtAudit] clipe ausente em %s: %s" % [scene_path, animation])
	TroopHurtArt.ensure(sprite.sprite_frames, troop_type)
	var after := _hurt_animation_count(sprite.sprite_frames)
	print("[HurtAudit] %s | %s | hurt %d -> %d" % [troop_type, scene_path, before, after])
	var baked := PackedScene.new()
	var pack_error := baked.pack(root)
	var output_path := "res://tests/_hurt_art_baked/troop_%02d.tscn" % _entries.size()
	var save_error := ResourceSaver.save(baked, output_path) if pack_error == OK else pack_error
	if save_error != OK:
		push_error("[HurtAudit] falha ao salvar %s: %s" % [scene_path, error_string(save_error)])
	else:
		_entries.append({"type": troop_type, "source": scene_path, "output": output_path})
	root.free()

func _hurt_animation_count(frames: SpriteFrames) -> int:
	var count := 0
	for animation in frames.get_animation_names():
		if str(animation).begins_with("hurt_"):
			count += 1
	return count
