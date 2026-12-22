extends Node2D
## projectile_canhao.gd — bala do canhão do túmulo (Torre_Vampire_MeleeBase,
## nó "torre1/Nivel1/canhao" + boca "Tiro1"). Pedido do usuário 2026-08-27.
##
## Ao contrário de TODO outro projétil de torre — que tween-a até a posição do
## alvo em core._fire_tower_projectile e portanto sempre acerta — esta bala
## viaja RETO num rumo fixo, capturado no instante do disparo, e pode passar
## batido sem tocar em ninguém. Sem homing, sem perseguição: o canhão gira o
## cano pra mirar (ver VampireTower._vampire_cannon_fire) e cospe a bala pela
## linha em que o cano parou. Se a tropa andar pra fora dessa linha no meio do
## voo, a bala erra — e tudo bem, faz parte do jogo.
##
## launch() recebe o rumo já pronto, o time dono do tiro (pra não acertar
## aliado), a referência da partida e o golpe como Callable(troop) — mesmo
## padrão `on_hit` das outras torres (o dano/limpeza continua morando em
## tower_system, aqui só se resolve a geometria). get_parent() também é o
## "game" (game.add_child(bala)), mesmo padrão de projectile_caixao_vampire.gd.
##
## ALCANCE: nenhum (pedido do usuário 2026-09-07). A bala NÃO morre por
## distância nem por tempo curto — ela atravessa o campo inteiro e só some
## quando sai da tela (ver _is_off_screen, medido no espaço de tela, então
## acompanha zoom/movimento de câmera). LIFETIME sobrou só como rede de
## segurança pra bala órfã (câmera sumiu, partida acabou), não como alcance.
##
## SPEED/LIFETIME/HIT_RADIUS são em pixels de tela e ficam pra afinar depois.

const SPEED := 260.0
const LIFETIME := 12.0
const HIT_RADIUS := 12.0
## Folga além da borda da tela antes de apagar a bala, em pixels de tela.
const OFF_SCREEN_MARGIN := 64.0

var _dir := Vector2.RIGHT
var _team := ""
var _game: Node = null
var _on_hit := Callable()
var _life := 0.0
var _spent := false
## CLIENTE ONLINE (2026-09-07): bala de enfeite — mesmo voo, mesma velocidade,
## mesmo sumiço na borda da tela, mas sem `_game`, sem varredura de tropa e sem
## golpe. Quem simula combate é só o host (ver CLAUDE.md); aqui a bala existe
## pro jogador do outro lado VER o tiro atravessar o campo. Ligado por
## launch_visual (NetVfxReplay._replay_straight_shot).
var _visual_only := false

@onready var _sprite: AnimatedSprite2D = $AnimatedSprite2D

func launch(direction: Vector2, team: String, game: Node, on_hit: Callable) -> void:
	_dir = direction.normalized() if not direction.is_zero_approx() else Vector2.RIGHT
	_team = team
	_game = game
	_on_hit = on_hit
	rotation = _dir.angle()
	if _sprite != null and _sprite.sprite_frames != null and _sprite.sprite_frames.has_animation("bola"):
		_sprite.play("bola")

## CLIENTE ONLINE: só o rumo — o resto (dano, dono, partida) não existe deste
## lado. Ver launch() acima pro caminho do host.
func launch_visual(direction: Vector2) -> void:
	_visual_only = true
	_dir = direction.normalized() if not direction.is_zero_approx() else Vector2.RIGHT
	rotation = _dir.angle()
	if _sprite != null and _sprite.sprite_frames != null and _sprite.sprite_frames.has_animation("bola"):
		_sprite.play("bola")

func _process(delta: float) -> void:
	if _spent:
		return
	_life += delta
	if _life >= LIFETIME:
		queue_free()
		return
	position += _dir * SPEED * delta
	if _is_off_screen():
		queue_free()
		return
	if _visual_only:
		return
	if _game == null or not is_instance_valid(_game):
		queue_free()
		return
	var troops = _game.get("troops")
	if not (troops is Array):
		return
	var troop_system = _game.get("troop_system")
	if troop_system == null:
		return
	for troop in troops:
		if not (troop is Dictionary) or str(troop.get("team", "")) == _team:
			continue
		if troop_system._group_count(troop) <= 0:
			continue
		if troop_system._troop_world_position(troop).distance_to(global_position) <= HIT_RADIUS:
			_spent = true
			if _on_hit.is_valid():
				_on_hit.call(troop)
			_burst()
			return

## A bala saiu do campo de visão? Mede em coordenadas de TELA
## (get_global_transform_with_canvas) em vez de mundo, pra valer com qualquer
## zoom/posição de câmera sem precisar saber o tamanho do mapa.
func _is_off_screen() -> bool:
	var viewport := get_viewport()
	if viewport == null:
		return false
	var screen_rect := viewport.get_visible_rect().grow(OFF_SCREEN_MARGIN)
	return not screen_rect.has_point(get_global_transform_with_canvas().origin)

func _burst() -> void:
	_spent = true
	set_process(false)
	# As duas animações da cena têm loop=1, então animation_finished nunca
	# dispara — deixa o estouro rodar um instante e apaga por tempo.
	if _sprite != null and _sprite.sprite_frames != null and _sprite.sprite_frames.has_animation("bola_impacto"):
		_sprite.play("bola_impacto")
		get_tree().create_timer(0.3).timeout.connect(queue_free)
	else:
		queue_free()
