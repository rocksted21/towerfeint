extends RefCounted
## hero_ult_entry.gd — a ENTRADA TRIUNFAL do ULT (2026-10-04): em vez de descer andando, o
## herói agacha, salta em arco até a lane, cai no pouso de super-herói (tremor + poeira) e
## solta o golpe de entrada dele (Gorlas = BERRO; os outros 6 em scripts/heroes/ult_strikes/,
## 2026-10-05). Só para quem tem as folhas em ART; o resto desce andando como antes.
## Preload, não class_name. ver docs/notas/heroes__hero_ult_entry.md#cabecalho

const TUNING = preload("res://tuning/hero_ult_entry_tuning.tres")
const WinRush = preload("res://scripts/troops/troop_win_rush.gd")
const DUST_SCENE := "res://scenes/Projectiles/GroundSlamEffect.tscn"
const RING_SCENE := "res://scenes/effects/TowerUpgradeShockwave.tscn"

## O golpe de cada herói (o BERRO do Gorlas mora aqui embaixo). ver docs/notas/heroes__ult_strikes.md
const STRIKES := {
	"meteoro": preload("res://scripts/heroes/ult_strikes/ult_strike_meteoro.gd"),
	"revoada": preload("res://scripts/heroes/ult_strikes/ult_strike_revoada.gd"),
	"divisao": preload("res://scripts/heroes/ult_strikes/ult_strike_divisao.gd"),
	"julgamento": preload("res://scripts/heroes/ult_strikes/ult_strike_julgamento.gd"),
	"espinhal": preload("res://scripts/heroes/ult_strikes/ult_strike_espinhal.gd"),
	"arqueiros": preload("res://scripts/heroes/ult_strikes/ult_strike_arqueiros.gd"),
}
const Divisao = preload("res://scripts/heroes/ult_strikes/ult_strike_divisao.gd")

## Viaja no retrato: instante (relógio de animação) em que a entrada começou.
const KEY_AT := "ult_entry_at"
## Viaja no retrato: alias de arte de quem entrou (pose e golpe saem dele).
const KEY_ALIAS := "ult_entry_alias"
## Literais (sem citar as classes do herói em campo: elas preloadam este arquivo).
const HERO_KEY := "hero_lane_team"
## Mesmo chão dos efeitos do ULT (HeroUltimateFx.Z_GROUND).
const Z_GROUND := 1

## alias -> folhas de 1 linha (célula quadrada, quadros = largura / célula) e o golpe.
const ART := {
	"orc": {
		"jump": "res://scenes/herois/Orc/spritesnovos/orc_ult_jump.png",
		"land": "res://scenes/herois/Orc/spritesnovos/orc_ult_land.png",
		"cast": "res://scenes/herois/Orc/spritesnovos/orc_ult_cast.png",
		"cell": 68,
		"effect": "berro",
	},
	"infernal": {
		"jump": "res://scenes/herois/Infernal/sprites/infernal_ult_jump.png",
		"land": "res://scenes/herois/Infernal/sprites/infernal_ult_land.png",
		"cast": "res://scenes/herois/Infernal/sprites/infernal_ult_cast.png",
		"cell": 68,
		"effect": "meteoro",
	},
	"vampire": {
		"jump": "res://scenes/herois/Vampire/sprites/vampire_ult_jump.png",
		"land": "res://scenes/herois/Vampire/sprites/vampire_ult_land.png",
		"cast": "res://scenes/herois/Vampire/sprites/vampire_ult_cast.png",
		"cell": 64,
		"effect": "revoada",
	},
	"slime": {
		"jump": "res://scenes/herois/slime/sprites/slime_ult_jump.png",
		"land": "res://scenes/herois/slime/sprites/slime_ult_land.png",
		"cast": "res://scenes/herois/slime/sprites/slime_ult_cast.png",
		"cell": 56,
		"effect": "divisao",
	},
	"religiosos": {
		"jump": "res://scenes/herois/Religiosos/sprites/religiosos_ult_jump.png",
		"land": "res://scenes/herois/Religiosos/sprites/religiosos_ult_land.png",
		"cast": "res://scenes/herois/Religiosos/sprites/religiosos_ult_cast.png",
		"cell": 68,
		"effect": "julgamento",
	},
	"natureza": {
		"jump": "res://scenes/herois/Natureza/sprites/natureza_ult_jump.png",
		"land": "res://scenes/herois/Natureza/sprites/natureza_ult_land.png",
		"cast": "res://scenes/herois/Natureza/sprites/natureza_ult_cast.png",
		"cell": 68,
		"effect": "espinhal",
	},
	"reino_humano": {
		"jump": "res://scenes/herois/ReinoHumano/sprites/reino_humano_ult_jump.png",
		"land": "res://scenes/herois/ReinoHumano/sprites/reino_humano_ult_land.png",
		"cast": "res://scenes/herois/ReinoHumano/sprites/reino_humano_ult_cast.png",
		"cell": 68,
		"effect": "arqueiros",
	},
}

var game: Node2D
## time -> {at, land, hit, back, trail}: o que já disparou nesta entrada (memória LOCAL, host e cliente).
var _fired := {}
## time -> Node2D da sombra no chão durante o salto.
var _shadows := {}
var _shake_until := 0.0
var _shake_px := 0.0
var _shake_seconds := 0.0


func _init(match_node: Node2D) -> void:
	game = match_node


# ─────────────────────────── leitura ───────────────────────────

## Este herói tem entrada triunfal? (tuning ligado + as 3 folhas existem)
static func available(alias: String) -> bool:
	if not TUNING.enabled or not ART.has(alias):
		return false
	var art: Dictionary = ART[alias]
	for key in ["jump", "land", "cast"]:
		if not ResourceLoader.exists(str(art[key])):
			return false
	return true


## O golpe de quem tem este alias ("berro", "meteoro"...; "" sem entrada).
static func effect_of(alias: String) -> String:
	return str(ART.get(alias, {}).get("effect", ""))


## Quanto dura a pose do golpe (a REVOADA é mais longa: ela some e volta).
static func cast_seconds(alias: String) -> float:
	return TUNING.revoada_cast_seconds if effect_of(alias) == "revoada" else TUNING.cast_seconds


## Em que ponto da pose (0..1) o golpe sai, por herói.
static func hit_at(alias: String) -> float:
	match effect_of(alias):
		"revoada":
			return TUNING.revoada_hit_at
		"divisao":
			return TUNING.divisao_hit_at
		"julgamento":
			return TUNING.julgamento_hit_at
		"espinhal":
			return TUNING.espinhal_hit_at
		"arqueiros":
			return TUNING.arqueiros_hit_at
	return TUNING.cast_hit_at


static func total_seconds(alias: String = "") -> float:
	return TUNING.crouch_seconds + TUNING.air_seconds + TUNING.land_seconds + cast_seconds(alias)


## Segundos desde o começo da entrada até o golpe sair.
static func hit_time(alias: String) -> float:
	return TUNING.crouch_seconds + TUNING.air_seconds + TUNING.land_seconds + cast_seconds(alias) * hit_at(alias)


## Em que parte da entrada ele está: "jump" (agacha + voo), "land", "cast" ou "" (acabou).
static func phase(troop: Dictionary, now: float) -> String:
	if not troop.has(KEY_AT) or str(troop.get("intro", "")) != "walking_in":
		return ""
	var e := now - float(troop[KEY_AT])
	var air_end: float = TUNING.crouch_seconds + TUNING.air_seconds
	if e < air_end:
		return "jump"
	if e < air_end + TUNING.land_seconds:
		return "land"
	if e < total_seconds(str(troop.get(KEY_ALIAS, ""))):
		return "cast"
	return ""


## Ela está virada em morcegos agora? (REVOADA: corpo e barra somem). Host e cliente.
static func hidden(troop: Dictionary, now: float) -> bool:
	if not troop.has(KEY_AT):
		return false
	var alias := str(troop.get(KEY_ALIAS, ""))
	if effect_of(alias) != "revoada":
		return false
	var e := now - float(troop[KEY_AT]) - hit_time(alias)
	return e >= 0.0 and e < TUNING.revoada_away_seconds


## Altura do corpo acima do chão (arco do voo; 0 fora dele).
static func lift_px(troop: Dictionary, now: float) -> float:
	if not troop.has(KEY_AT):
		return 0.0
	var u := (now - float(troop[KEY_AT]) - TUNING.crouch_seconds) / maxf(TUNING.air_seconds, 0.01)
	if u <= 0.0 or u >= 1.0:
		return 0.0
	return TUNING.jump_height_px * 4.0 * u * (1.0 - u)


# ─────────────────────────── host ───────────────────────────

## HOST, no deploy: a descida vira o salto. A marcha da entrada (walking_in) passa a
## durar a entrada inteira e só ANDA na janela do voo (ver TroopMovement, intro_move_*).
func begin(troop: Dictionary, alias: String) -> void:
	var total := total_seconds(alias)
	troop[KEY_AT] = float(game.animation_clock)
	troop[KEY_ALIAS] = alias
	troop["intro_walk_duration"] = total
	troop["intro_move_from"] = TUNING.crouch_seconds / total
	troop["intro_move_to"] = (TUNING.crouch_seconds + TUNING.air_seconds) / total


# ─────────────────────────── corpo ───────────────────────────

## Põe as 3 poses no SpriteFrames do corpo-cena (uma vez; o recurso é o da cena do herói).
static func install(sprite: AnimatedSprite2D, alias: String) -> void:
	if sprite == null or sprite.sprite_frames == null or not available(alias):
		return
	var frames: SpriteFrames = sprite.sprite_frames
	if frames.has_animation("ult_jump_side"):
		return
	var art: Dictionary = ART[alias]
	var cell := int(art.cell)
	_add(frames, "ult_jump_side", load(str(art.jump)), cell, TUNING.jump_fps, -1.0)
	_add(frames, "ult_land_side", load(str(art.land)), cell, 0.0, TUNING.land_seconds)
	_add(frames, "ult_cast_side", load(str(art.cast)), cell, 0.0, cast_seconds(alias))


## fps fixo, ou (fps 0) o que faz a folha inteira caber em `seconds`. Toca 1x e para no último.
static func _add(frames: SpriteFrames, anim: String, tex: Texture2D, cell: int, fps: float, seconds: float) -> void:
	if tex == null:
		return
	var count := maxi(int(tex.get_width()) / cell, 1)
	frames.add_animation(anim)
	frames.set_animation_loop(anim, false)
	frames.set_animation_speed(anim, fps if fps > 0.0 else float(count) / maxf(seconds, 0.05))
	for i in count:
		var atlas := AtlasTexture.new()
		atlas.atlas = tex
		atlas.region = Rect2(i * cell, 0, cell, cell)
		frames.add_frame(anim, atlas)


## O quadro da entrada (host e cliente): pose + arco + sombra + os disparos de uma vez só.
## Devolve false quando a entrada não está rodando (aí a pose normal manda).
func drive(team: String, troop: Dictionary, body) -> bool:
	var now := float(game.animation_clock)
	var current := phase(troop, now)
	if current == "":
		_drop_shadow(team)
		return false
	var lift := lift_px(troop, now)
	var flip := team == "blue"
	var alias := str(troop.get(KEY_ALIAS, ""))
	var squash := Vector2.ONE
	if effect_of(alias) == "divisao":
		squash = Divisao.squash(now - float(troop[KEY_AT]), TUNING.crouch_seconds, TUNING.air_seconds, TUNING.land_seconds, hit_time(alias))
	body.sync_entry(team, "ult_%s_side" % current, flip, lift, not hidden(troop, now), squash)
	_place_shadow(team, lift)
	_fire_events(team, troop, now)
	return true


# ─────────────────────────── disparos ───────────────────────────

func _fire_events(team: String, troop: Dictionary, now: float) -> void:
	var at := float(troop[KEY_AT])
	var memo: Dictionary = _fired.get(team, {})
	if not is_equal_approx(float(memo.get("at", -1.0)), at):
		memo = {"at": at, "land": false, "hit": false, "back": false, "trail": 0.0}
		_fired[team] = memo
	var alias := str(troop.get(KEY_ALIAS, ""))
	var effect := effect_of(alias)
	var e := now - at
	var land_at: float = TUNING.crouch_seconds + TUNING.air_seconds
	# METEORO: rastro de fogo enquanto voa (uma labareda a cada tanto, local).
	if effect == "meteoro" and TUNING.meteoro_trail_every > 0.0 and e >= TUNING.crouch_seconds and e < land_at \
			and e >= float(memo.trail):
		memo.trail = e + TUNING.meteoro_trail_every
		STRIKES["meteoro"].trail(game, _ground_pos(team) - Vector2(0.0, lift_px(troop, now) + TUNING.shadow_offset_px))
	if not bool(memo.land) and e >= land_at:
		memo.land = true
		_on_land(team, effect)
	if not bool(memo.hit) and e >= hit_time(alias):
		memo.hit = true
		_on_cast(team, troop, effect)
	# REVOADA: o fim do sumiço (o bando se junta e ela reaparece lá na frente).
	if effect == "revoada" and not bool(memo.back) and e >= hit_time(alias) + TUNING.revoada_away_seconds:
		memo.back = true
		STRIKES["revoada"].back(game, _ground_pos(team))


## IMPACTO: tremor + poeira no pé. Local dos dois lados (nada vai pro retrato).
## METEORO: o pouso dele é a explosão (estouro local; dano só no host).
func _on_land(team: String, effect: String) -> void:
	var shake: float = TUNING.meteoro_shake_px if effect == "meteoro" else TUNING.land_shake_px
	if shake > 0.0:
		_shake_px = shake
		_shake_seconds = TUNING.land_shake_seconds
		_shake_until = float(game.animation_clock) + _shake_seconds
	if TUNING.land_dust:
		_spawn_local(DUST_SCENE, _ground_pos(team), Color(0, 0, 0, 0))
	if effect == "meteoro":
		STRIKES["meteoro"].land(game, team, _ground_pos(team), _is_host())


## O GOLPE DE ENTRADA. O anel é local; a regra (dano, tropa nova) só roda no HOST.
func _on_cast(team: String, troop: Dictionary, effect: String) -> void:
	if TUNING.cast_ring:
		_spawn_local(RING_SCENE, _ground_pos(team), _ring_color(effect))
	if effect == "berro":
		if _is_host():
			_berro(team, troop)
		return
	if STRIKES.has(effect):
		STRIKES[effect].cast(game, team, troop, _ground_pos(team), _is_host())


func _is_host() -> bool:
	return not (game.net_match != null and game.net_match.is_client())


func _ring_color(effect: String) -> Color:
	match effect:
		"meteoro":
			return TUNING.meteoro_ring_color
		"revoada":
			return TUNING.revoada_ring_color
		"divisao":
			return TUNING.divisao_ring_color
		"julgamento":
			return TUNING.julgamento_ring_color
		"espinhal":
			return TUNING.espinhal_ring_color
		"arqueiros":
			return TUNING.arqueiros_ring_color
	return TUNING.cast_ring_color


## BERRO (Gorlas): toda aliada viva da MESMA lane dispara na ARRANCADA.
## ver docs/notas/heroes__hero_ult_entry.md#berro
func _berro(team: String, hero: Dictionary) -> void:
	var ts = game.troop_system
	# Ainda na entrada: a faixa dele é o ALVO da descida (home_band só nasce no pouso final).
	var target_band := float(hero.get("intro_target_wide_offset", -1.0))
	var mine := MarchBand.band_index_for(target_band if target_band >= 0.0 else TroopBandLock.home(hero))
	for troop in game.troops:
		if str(troop.get("team", "")) != team or troop.has(HERO_KEY) or ts._group_count(troop) <= 0:
			continue
		if str(troop.get("intro", "")) != "" or str(troop.get("outro", "")) != "":
			continue
		if game.wide_central_lane and MarchBand.band_index_for(TroopBandLock.home(troop)) != mine:
			continue
		if not TUNING.berro_includes_ranged and ts.combat.reach._is_ranged_troop(troop):
			continue
		WinRush.grant(game, troop, TUNING.berro_rush_seconds)


# ─────────────────────────── tremor, sombra, efeito ───────────────────────────

## Todo quadro (barato: só mexe no offset da câmera enquanto o tremor dura). O offset é
## do tremor e de mais ninguém — posição/zoom continuam com quem dirige a câmera.
func tick_camera() -> void:
	if _shake_seconds <= 0.0 or game.world_camera == null:
		return
	var left := _shake_until - float(game.animation_clock)
	if left <= 0.0:
		_shake_seconds = 0.0
		game.world_camera.offset = Vector2.ZERO
		return
	var amp := _shake_px * (left / _shake_seconds)
	game.world_camera.offset = Vector2(randf_range(-amp, amp), randf_range(-amp, amp))


func _ground_pos(team: String) -> Vector2:
	return game.hero_lane_unit.world_pos(team) + Vector2(0.0, game.hero_lane_unit.tuning.lane_body_lift_px + TUNING.shadow_offset_px)


func _spawn_local(path: String, at: Vector2, color: Color) -> void:
	if not ResourceLoader.exists(path):
		return
	var scene: PackedScene = load(path)
	var node := scene.instantiate() as Node2D
	if node == null:
		return
	node.position = at
	node.z_index = Z_GROUND
	game.add_child(node)
	if color.a > 0.0:
		if node.has_method("apply"):
			node.call("apply", color)
		else:
			node.modulate = color


func _place_shadow(team: String, lift: float) -> void:
	if not TUNING.shadow_enabled or game.hero_layer == null:
		return
	var held: Variant = _shadows.get(team)
	var node: Node2D = held if is_instance_valid(held) and held is Node2D else null
	if node == null:
		var shadow := _Shadow.new()
		shadow.radius = TUNING.shadow_radius_px
		shadow.color = TUNING.shadow_color
		node = shadow
		node.name = "UltEntryShadow_%s" % team.capitalize()
		game.hero_layer.add_child(node)
		game.hero_layer.move_child(node, 0)
		_shadows[team] = node
	node.position = _ground_pos(team)
	var k := clampf(lift / maxf(TUNING.jump_height_px, 1.0), 0.0, 1.0)
	node.scale = Vector2.ONE * lerpf(1.0, TUNING.shadow_min_scale, k)
	node.visible = lift > 0.5


## O corpo saiu de campo (morte/fim/varredura): a sombra vai junto.
func clear(team: String) -> void:
	_drop_shadow(team)
	_fired.erase(team)


func _drop_shadow(team: String) -> void:
	var node: Variant = _shadows.get(team)
	if node == null:
		return
	_shadows.erase(team)
	if is_instance_valid(node) and node is Node:
		(node as Node).queue_free()


## Elipse escura no chão; desenha 1x (escala/posição mudam, o desenho não).
class _Shadow extends Node2D:
	var radius := 13.0
	var color := Color(0, 0, 0, 0.35)

	func _draw() -> void:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45))
		draw_circle(Vector2.ZERO, radius, color)
