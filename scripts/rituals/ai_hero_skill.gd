extends RefCounted
## ai_hero_skill.gd — a IA USA A SKILL do herói dela (2026-09-28): TAMBOR/ENCANTO/CHAMADO/
## FUSÃO, com a MESMA recarga do botão do jogador (começa em recarga, conta do fim do
## efeito). A cada pensada, recarregada e com o herói livre, tenta a sorte.
## Preload, não class_name. ver docs/notas/rituals__ai_hero_skill.md#cabecalho
const TUNING = preload("res://tuning/hero_skill_tuning.tres")

var game: Node2D
## Relógio de jogo em que a skill volta (-1 = ainda não começou a contar).
var _ready_at := -1.0
var _start_beat := -1
## Usou e o efeito ainda está no ar: a recarga só começa quando ele acaba.
var _waiting := false
## CHAMADO: quantos a IA já soltou nesta virada (zera quando `game.beat` muda).
var _call_beat := -1
var _calls_this_beat := 0


func _init(match_node: Node2D) -> void:
	game = match_node


## HOST, na pensada da IA. true = soltou a skill (a pensada acaba aqui).
func try_use() -> bool:
	if not ready() or randf() > float(TUNING.ai_skill_chance):
		return false
	return use_at()


## A estratégia consulta a recarga e escolhe o momento, sem sorteio de uso.
func ready() -> bool:
	var skills = game.hero_skills
	if skills == null or not TUNING.ai_uses_skill or skills.skill_of("red") == "":
		return false
	# DEBUG "IA SÓ ATAQUE E DEFESA" (ver match_debug.gd): sem skill.
	if MatchDebug.ai_attack_defense_only:
		return false
	var now := float(game.animation_clock)
	if _waiting:
		if skills.effect_active("red"):
			return false
		_waiting = false
		_ready_at = now + skills.cooldown("red")
	if _ready_at < 0.0:
		if not _opening_done():
			return false
		_ready_at = now + (skills.cooldown("red") if TUNING.start_on_cooldown else 0.0)
	if now < _ready_at or not skills.can_use("red"):
		return false
	var calling: bool = skills.skill_of("red") == "call"
	if calling and not _call_allowed():
		return false
	return true


func use_at(band: float = -1.0) -> bool:
	if not ready() or not game.hero_skills.use("red", band):
		return false
	if game.hero_skills.skill_of("red") == "call":
		_calls_this_beat += 1
	_waiting = true
	return true


## CHAMADO: sem inimigo em campo a tropa nova só atravessa sozinha e segura a virada;
## e no teto por virada pra não encadear com a mana do fim. ver docs/notas/rituals__ai_hero_skill.md#chamado-trava
func _call_allowed() -> bool:
	if _call_beat != int(game.beat):
		_call_beat = int(game.beat)
		_calls_this_beat = 0
	var cap := int(TUNING.ai_call_max_per_turn)
	if cap > 0 and _calls_this_beat >= cap:
		return false
	if not TUNING.ai_call_needs_enemy_troops:
		return true
	for troop in game.troops:
		if str(troop.get("team", "")) == "blue" and not HeroLaneUnit.is_unit(troop) \
				and game.troop_system._group_count(troop) > 0:
			return true
	return false


## Igual ao botão: com start_on_cooldown a conta só começa na virada seguinte à primeira.
func _opening_done() -> bool:
	if not TUNING.start_on_cooldown:
		return true
	if _start_beat < 0:
		_start_beat = int(game.beat)
	return int(game.beat) > _start_beat
