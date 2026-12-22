extends RefCounted
## ult_strike_kit.gd — peças comuns dos GOLPES DE ENTRADA do ULT (2026-10-05): quem são os
## inimigos da lane do herói, dano em % da vida, posição de desenho e espera com prazo.
## Só helper estático; o que cada herói faz mora em ult_strike_<golpe>.gd. Preload, não class_name.
## ver docs/notas/heroes__ult_strikes.md#kit

const DAMAGE_SCALE := 10


## Pra que lado o time avança no x (azul vai pra direita).
static func forward(team: String) -> float:
	return 1.0 if team == "blue" else -1.0


static func enemy_of(team: String) -> String:
	return "red" if team == "blue" else "blue"


## A faixa (lane sul/norte) do herói: na entrada ainda vale o ALVO da descida.
static func hero_band(hero: Dictionary) -> float:
	var target := float(hero.get("intro_target_wide_offset", -1.0))
	return target if target >= 0.0 else TroopBandLock.home(hero)


## A tropa está na mesma lane do herói? (campo largo: mesma faixa; mapa de lanes: mesma lane)
static func same_lane(game: Node2D, hero: Dictionary, troop: Dictionary) -> bool:
	if game.wide_central_lane:
		return MarchBand.band_index_for(TroopBandLock.home(troop)) == MarchBand.band_index_for(hero_band(hero))
	return int(round(float(troop.get("lane", -1)))) == int(game.FIELD_LANE)


## Viva, em campo de verdade (sem entrada/saída rodando).
static func on_field(game: Node2D, troop: Dictionary) -> bool:
	if game.troop_system._group_count(troop) <= 0:
		return false
	return str(troop.get("intro", "")) == "" and str(troop.get("outro", "")) == ""


## Inimigos vivos da lane do herói, do mais perto pro mais longe (no x), até `limit`.
static func lane_enemies(game: Node2D, team: String, hero: Dictionary, limit: int = 99) -> Array:
	var foe := enemy_of(team)
	var hero_x := float(hero.get("intro_walk_target_x", hero.get("x", 0.0)))
	var found: Array = []
	for troop in game.troops:
		if str(troop.get("team", "")) != foe or not on_field(game, troop):
			continue
		if same_lane(game, hero, troop):
			found.append(troop)
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return absf(float(a.x) - hero_x) < absf(float(b.x) - hero_x))
	return found.slice(0, mini(limit, found.size()))


## Inimigos vivos a até `radius_px` de `center` (qualquer lane), em pixel de mundo.
static func enemies_near(game: Node2D, team: String, center: Vector2, radius_px: float) -> Array:
	var foe := enemy_of(team)
	var found: Array = []
	for troop in game.troops:
		if str(troop.get("team", "")) != foe or not on_field(game, troop):
			continue
		if troop_pos(game, troop).distance_to(center) <= radius_px:
			found.append(troop)
	return found


## Onde a tropa está desenhada agora (pé no chão do grid).
static func troop_pos(game: Node2D, troop: Dictionary) -> Vector2:
	return game.troop_system._troop_world_position(troop)


## HOST: tira `pct` da vida MÁXIMA da tropa (passa pela armadura, como todo dano).
static func hit_pct(game: Node2D, troop: Dictionary, pct: float) -> void:
	if pct <= 0.0 or game.troop_system._group_count(troop) <= 0:
		return
	var max_hp := float(game.troop_system._troop_max_hp(troop))
	game.troop_system._damage_group(troop, max_hp * pct / float(DAMAGE_SCALE), false)


## Tira de campo quem morreu no golpe (mesmo fecho do meteoro antigo).
static func purge(game: Node2D) -> void:
	if game.tower_system != null:
		game.tower_system._purge_dead_troops()


## Roda `callback` daqui a `seconds` (relógio do jogo: pausa junto), se a partida ainda existir.
static func after(game: Node2D, seconds: float, callback: Callable) -> void:
	if seconds <= 0.0:
		callback.call()
		return
	game.get_tree().create_timer(seconds).timeout.connect(func() -> void:
		if is_instance_valid(game) and game.is_inside_tree():
			callback.call())


## Efeito LOCAL (não vai pro retrato): os dois lados disparam pelo mesmo relógio.
## `props` entram ANTES do add_child (o _ready do efeito já nasce com elas).
static func spawn_local(game: Node2D, scene: PackedScene, at: Vector2, z: int = 3, size: float = 1.0, props: Dictionary = {}) -> Node2D:
	if scene == null:
		return null
	var node := scene.instantiate() as Node2D
	if node == null:
		return null
	for key in props:
		if key in node:
			node.set(key, props[key])
	node.position = at
	node.z_index = z
	if not is_equal_approx(size, 1.0):
		node.scale = Vector2(size, size)
	game.add_child(node)
	return node


## Efeito no ALVO, decidido no host: nasce aqui e vai pro retrato (o cliente repete).
## O z do cliente é o da própria cena — por isso as cenas de ult_strikes trazem o z certo.
static func spawn_net(game: Node2D, scene: PackedScene, at: Vector2, z: int, size: float = 1.0, props: Dictionary = {}) -> void:
	spawn_local(game, scene, at, z, size, props)
	if game.net_match != null and scene != null:
		game.net_match.record_ultimate_fx(scene.resource_path, at, z, size, props)


## Objeto que VIAJA de `from` a `to` (morcego, flecha): local no host + gravado pro cliente.
static func travel(game: Node2D, scene: PackedScene, from: Vector2, to: Vector2, seconds: float, z: int = 4) -> void:
	var node := spawn_local(game, scene, from, z)
	if node == null:
		return
	var tween := node.create_tween()
	tween.tween_property(node, "position", to, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(node.queue_free)
	if game.net_match != null:
		game.net_match.record_ultimate_travel(scene.resource_path, from, to, seconds, z, 1.0)
