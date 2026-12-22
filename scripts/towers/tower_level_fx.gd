extends Node2D
class_name TowerLevelFX
## Camada visual persistente do level da torre. Sem texto ou badges:
## redemoinho no nível 3 e partículas mais intensas no nível 4.


var _tower_level: int = 0
var _team_color: Color = Color("75eaff")
var _owner: String = "blue"
var _time: float = 0.0

var _twirl: Sprite2D
var _motes: CPUParticles2D
var _upgrade_burst: CPUParticles2D

static func sync_tower(tower_node: Node2D, level: int, owner: String) -> void:
	if tower_node == null or not is_instance_valid(tower_node):
		return
	var aura := tower_node.get_node_or_null("TowerLevelAura") as TowerLevelFX
	if aura == null:
		var fx_scene := load("res://scenes/effects/TowerLevelFX.tscn") as PackedScene
		if fx_scene == null:
			return
		aura = fx_scene.instantiate() as TowerLevelFX
		if aura == null:
			return
		aura.name = "TowerLevelAura"
		tower_node.add_child(aura)
	aura.set_tower_level(level, owner)

func _ready() -> void:
	# A torre participa do plano Y-sort dos atores. Esta camada fica poucos
	# planos à frente da arte, relativa à torre e ao pé que define sua ordenação.
	z_as_relative = true
	z_index = 2
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_twirl = get_node("KenneyLevelThreeTwirl") as Sprite2D
	_motes = get_node("KenneyArcaneMotes") as CPUParticles2D
	_upgrade_burst = get_node("KenneyUpgradeBurst") as CPUParticles2D
	# Também aplica se o nó tiver sido preparado antes de entrar na SceneTree.
	set_tower_level(_tower_level, _owner)

func set_tower_level(level: int, owner: String) -> void:
	var previous_level := _tower_level
	_tower_level = clampi(level, 1, 4)
	_owner = owner
	_team_color = _color_for_owner(owner)
	visible = _tower_level >= 2
	_twirl.modulate = Color(_team_color.r, _team_color.g, _team_color.b, 0.32)
	_twirl.visible = _tower_level >= 3
	_motes.amount = 7 if _tower_level == 2 else (12 if _tower_level == 3 else 17)
	_motes.color = Color(_team_color.r, _team_color.g, _team_color.b, 0.92)
	# As partículas ficam reservadas para torres nível 3+.
	_motes.emitting = _tower_level >= 3
	_motes.speed_scale = 1.0 if _tower_level < 4 else 1.22
	_twirl.scale = Vector2(0.065, 0.065) if _tower_level < 4 else Vector2(0.09, 0.09)
	_upgrade_burst.color = Color(1.0, 0.91, 0.66, 1.0)
	if previous_level > 0 and _tower_level > previous_level:
		_upgrade_burst.restart()

func _process(delta: float) -> void:
	if _tower_level < 2:
		return
	_time += delta
	var pulse := 0.5 + 0.5 * sin(_time * 2.8)
	if _tower_level >= 3:
		_twirl.rotation += delta * (0.22 if _tower_level == 3 else 0.34)
		_twirl.modulate.a = (0.22 + pulse * 0.12) if _tower_level == 3 else (0.30 + pulse * 0.16)

func _color_for_owner(owner: String) -> Color:
	match owner:
		"red":
			return Color("ff718b")
		"neutral":
			return Color("ffd47a")
		_:
			return Color("75eaff")
