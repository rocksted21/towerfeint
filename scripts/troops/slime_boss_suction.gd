extends RefCounted
class_name SlimeBossSuction
## slime_boss_suction.gd — a SUCÇÃO do Slime Chefe, a segunda (e última) skill
## dele. Pedido do usuário 2026-09-05, transcrito em
## slime_boss_suction_tuning.gd junto de todos os números.
## ver docs/notas/troops__slime_boss_suction.md#cabecalho

const TUNING: SlimeBossSuctionTuning = preload("res://tuning/slime_boss_suction_tuning.tres")
const BOSS_TYPE := "slime_boss"
## Marcador do `outro` das vítimas — ver TroopMovement, que interpola, e
## TroopCombat._troops_fight, que as tira da briga.
const SUCKED_OUTRO := "slime_sucked"

var game: Node2D
var ts: TroopSystem

## Sucções em andamento (uma por Chefe, os dois times podem ter a sua). Cada
## entrada: {"boss": Dictionary, "ends": float, "victims": Array[Dictionary]}.
var _sessions: Array = []


func _init(match_node: Node2D, troop_system: TroopSystem) -> void:
	game = match_node
	ts = troop_system


## Um passo por frame. Chamado de TroopCombat._troops_fight, ao lado dos outros
## resolvedores pendentes (_resolve_pending_imp_flights e companhia) — host-only
## como todo o resto de lá.
func tick() -> void:
	_advance_sessions()
	_try_start_suction()


## Um Chefe está sugando agora?
## ver docs/notas/troops__slime_boss_suction.md#is-sucking
static func is_sucking(troop: Dictionary, clock: float) -> bool:
	return float(troop.get("slime_suck_until", -1.0)) > clock


## --- Começar -----------------------------------------------------------
func _try_start_suction() -> void:
	for index in game.troops.size():
		var boss: Dictionary = game.troops[index]
		if str(boss.get("type", "")) != BOSS_TYPE or ts._group_count(boss) <= 0:
			continue
		if is_sucking(boss, game.animation_clock):
			continue
		if float(boss.get("slime_suck_next", 0.0)) > game.animation_clock:
			continue
		# Nunca no meio de outra coisa: quem está sendo arrastado/capturado por
		# outro efeito não abre a boca.
		if str(boss.get("outro", "")) != "" or str(boss.get("intro", "")) != "":
			continue
		var victims := _pick_victims(boss)
		if victims.is_empty():
			# Sem ninguém por perto não gasta o cooldown — ele tenta de novo no
			# próximo frame, em vez de "perder" a skill num campo vazio.
			continue
		_begin(boss, victims)


## Os corpos que esta sucção vai puxar: os mais próximos do Chefe dentro do raio, DOS…
## ver docs/notas/troops__slime_boss_suction.md#pick-victims
func _pick_victims(boss: Dictionary) -> Array:
	var level := clampi(int(boss.get("visual_level", 1)), 1, 3)
	var limit := 1
	if level - 1 < TUNING.victims_by_level.size():
		limit = int(TUNING.victims_by_level[level - 1])
	if limit <= 0:
		return []
	var candidates: Array = []
	for index in game.troops.size():
		var other: Dictionary = game.troops[index]
		if is_same(other, boss) or ts._group_count(other) <= 0:
			continue
		if str(other.get("outro", "")) != "" or str(other.get("intro", "")) != "":
			continue
		# Nada de sugar o especial inimigo (mesma regra que a boca antiga dele
		# já tinha): engolir o Lich/Beholder/Gnoll do outro lado de graça seria
		# forte demais pra uma skill de cooldown curto.
		if ts._troop_slot_of_type(str(other.get("type", ""))) == "especial":
			continue
		var distance := ts._combat_distance(boss, other)
		if distance > TUNING.suction_radius:
			continue
		candidates.append({"troop": other, "distance": distance})
	candidates.sort_custom(func(a, b): return float(a.distance) < float(b.distance))
	var victims: Array = []
	for entry in candidates:
		if victims.size() >= limit:
			break
		victims.append(entry.troop)
	return victims


## Abre a boca: trava o Chefe, marca as vítimas e agenda o fim.
func _begin(boss: Dictionary, victims: Array) -> void:
	var ends: float = game.animation_clock + TUNING.suction_duration
	boss["slime_suck_until"] = ends
	boss["slime_suck_next"] = ends + TUNING.cooldown
	var mouth: Vector2 = ts._troop_world_position(boss)
	for victim in victims:
		victim["outro"] = SUCKED_OUTRO
		victim["outro_started"] = game.animation_clock
		victim["outro_from_x"] = float(victim.x)
		victim["outro_from_lane"] = float(victim.lane)
		# Destino em coordenada de CÉLULA (é o que TroopMovement interpola),
		# congelado no instante do bote: o Chefe fica parado durante a sucção
		# inteira, então o alvo não foge do lugar.
		victim["outro_target_x"] = float(boss.x)
		victim["outro_target_lane"] = float(boss.lane)
		victim["outro_duration"] = maxf(TUNING.suction_duration, 0.001)
	# Som PRÓPRIO da skill, não o Ataque genérico da tropa (ver
	# AudioManager.play_slime_boss_suction): o ataque dele é a Ninhada, que sai
	# no ritmo normal — se os dois soassem igual, a sucção não se anunciaria.
	AudioManager.play_slime_boss_suction()
	_sessions.append({"boss": boss, "ends": ends, "victims": victims, "mouth": mouth})


## --- Terminar ----------------------------------------------------------
func _advance_sessions() -> void:
	var still_running: Array = []
	for session in _sessions:
		var boss: Dictionary = session.boss
		# O Chefe pode ter morrido de boca aberta. As vítimas que estavam a
		# caminho voltam a ser tropas normais no lugar em que pararam — nunca
		# ficam presas num "outro" que ninguém mais vai resolver.
		if ts._group_count(boss) <= 0:
			for victim in session.victims:
				_release(victim)
			continue
		if game.animation_clock < float(session.ends):
			still_running.append(session)
			continue
		_swallow(boss, session.victims)
	_sessions = still_running


## Fim da janela: quem sobreviveu à viagem vira foto e sai do campo; o Chefe
## incha; os cuspes são agendados.
func _swallow(boss: Dictionary, victims: Array) -> void:
	var photos: Array = []
	for victim in victims:
		if ts._group_count(victim) <= 0:
			continue
		photos.append({
			"type": str(victim.get("type", "")),
			"team": str(victim.get("team", "")),
			"level": int(victim.get("visual_level", 1)),
			"hp": maxi(ts._group_total_hp(victim), 1),
			"ally": str(victim.get("team", "")) == str(boss.get("team", "")),
		})
		# Some pela mesma porta de qualquer morte (toca a animação) — pro
		# jogador é o corpo sendo engolido, não um sprite piscando pra fora.
		victim["hp"] = 0
		ts._queue_troop_death(victim)
	if photos.is_empty():
		return
	# Bochecha cheia: reusa o mesmo campo de inchaço que o Chefe já tinha (ver
	# TroopVisuals, fator bulge_scale) — um número, não um efeito novo.
	boss["devour_bulge_until"] = game.animation_clock + TUNING.spit_delay + float(photos.size()) * TUNING.spit_stagger
	for index in photos.size():
		var delay: float = TUNING.spit_delay + float(index) * TUNING.spit_stagger
		var spit := game.create_tween()
		spit.tween_interval(delay)
		spit.tween_callback(_spit_one.bind(boss, photos[index]))


## Solta uma vítima que estava a caminho (o Chefe morreu no meio): limpa só as
## chaves da viagem, e ela volta a marchar/brigar do lugar em que parou.
func _release(victim: Dictionary) -> void:
	if str(victim.get("outro", "")) != SUCKED_OUTRO:
		return
	victim.erase("outro")
	victim.erase("outro_started")
	victim.erase("outro_from_x")
	victim.erase("outro_from_lane")
	victim.erase("outro_target_x")
	victim.erase("outro_target_lane")
	victim.erase("outro_duration")


## --- Cuspir ------------------------------------------------------------ O que sai…
## ver docs/notas/troops__slime_boss_suction.md#spawnling-scene
const SPAWNLING_SCENE := preload("res://scenes/Projectiles/Projectile_Slime_Filhote.tscn")

func _spit_one(boss: Dictionary, photo: Dictionary) -> void:
	if ts._group_count(boss) <= 0:
		return
	var from: Vector2 = ts._troop_world_position(boss)
	var target := _spit_target(boss)
	var to: Vector2 = ts._troop_world_position(target) if not target.is_empty() else _forward_landing(boss, from)
	# Sai pela porta de projétil de tropa de sempre: ela já cuida do arco (a cena do…
	# ver docs/notas/troops__slime_boss_suction.md#level
	var level := clampi(int(boss.get("visual_level", 1)), 1, 3)
	AudioManager.play_slime_boss_spit()
	ts.abilities._launch_beholder_projectile(
		SPAWNLING_SCENE,
		from,
		to,
		level,
		target,
		_land_spit.bind(photo, target, to, boss),
		str(boss.get("team", "neutral")),
		TUNING.spit_travel_time,
	)


## Chegada da slimezinha cuspida: paulada em quem estava lá + a volta da slime
## aliada, se o corpo engolido era um dos nossos. O projétil se apaga sozinho
## (play_impact da própria cena) — aqui só entra o efeito de jogo.
func _land_spit(photo: Dictionary, target: Dictionary, landing: Vector2, boss: Dictionary = {}) -> void:
	if not target.is_empty() and ts._group_count(target) > 0:
		ts._damage_group(target, TUNING.spit_damage, true, DamageNumbers.KIND_HIT, boss)
	if not bool(photo.get("ally", false)):
		return
	# A slime aliada volta VIVA onde caiu (pedido do usuário: "elas voltarem com vida…
	# ver docs/notas/troops__slime_boss_suction.md#lane
	var lane: int = game._nearest_lane(int(round((landing.y - game.ORIGIN.y) / game.CELL)))
	var spawn_x := clampf((landing.x - game.ORIGIN.x) / game.CELL, 0.0, float(game.COLS))
	var revived := ts._make_troop(str(photo.team), lane, spawn_x, str(photo.type), int(photo.level))
	revived["hp"] = maxi(int(round(float(photo.hp) * TUNING.ally_return_hp_ratio)), 1)
	game.troops.append(revived)
	var visual_nodes: Array = revived.get("visual_nodes", [])
	if not visual_nodes.is_empty() and is_instance_valid(visual_nodes[0]):
		ts._update_troop_visual_node(visual_nodes[0], revived)


## Em quem o corpo é arremessado: o inimigo do CHEFE mais próximo dele dentro de…
## ver docs/notas/troops__slime_boss_suction.md#spit-target
func _spit_target(boss: Dictionary) -> Dictionary:
	var best: Dictionary = {}
	var best_distance := TUNING.spit_target_reach
	for index in game.troops.size():
		var other: Dictionary = game.troops[index]
		if other.team == boss.team or ts._group_count(other) <= 0:
			continue
		if str(other.get("outro", "")) != "":
			continue
		var distance := ts._combat_distance(boss, other)
		if distance > best_distance:
			continue
		best_distance = distance
		best = other
	return best


## Ponto de queda quando não há alvo: dois grids à frente, no rumo de avanço do
## time do Chefe.
func _forward_landing(boss: Dictionary, from: Vector2) -> Vector2:
	var direction := 1.0 if str(boss.get("team", "")) == "blue" else -1.0
	return from + Vector2(direction * 2.0 * float(game.CELL), 0.0)
