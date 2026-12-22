extends Node2D
class_name TowerProjectileConfig

## As janelas de ritual congelam Engine.time_scale para manter a simulação
## parada, mas a arte das torres continua viva. O _process ainda é chamado
## durante essa pausa; por isso usamos relógio de parede apenas para avançar
## os idle das torres, sem mexer no tempo do jogo.
var _last_unscaled_animation_ms := -1

## Mesmo nome de TowerMarch.RISING_ANIM (scripts/towers/tower_march.gd) — o
## congelamento "tower_rise" para o mundo inteiro PARA ELA continuar surgindo
## na tela. ver docs/notas/towers__tower_march.md#congelamento-de-saida
const RISING_ANIM := "legs_emerge"

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func _process(_delta: float) -> void:
	if Engine.time_scale > 0.0:
		_last_unscaled_animation_ms = -1
		return
	var now := Time.get_ticks_msec()
	if _last_unscaled_animation_ms < 0:
		_last_unscaled_animation_ms = now
		return
	var elapsed := minf(float(now - _last_unscaled_animation_ms) / 1000.0, 0.1)
	_last_unscaled_animation_ms = now
	if elapsed <= 0.0:
		return
	for sprite in find_children("", "AnimatedSprite2D", true, false):
		if sprite is AnimatedSprite2D and (sprite.animation.contains("idle") or sprite.animation == RISING_ANIM):
			_advance_idle_unscaled(sprite as AnimatedSprite2D, elapsed)

func _advance_idle_unscaled(sprite: AnimatedSprite2D, elapsed: float) -> void:
	if sprite.sprite_frames == null or not sprite.sprite_frames.has_animation(sprite.animation):
		return
	var count := sprite.sprite_frames.get_frame_count(sprite.animation)
	var fps := sprite.sprite_frames.get_animation_speed(sprite.animation)
	if count <= 1 or fps <= 0.0:
		return
	var position := float(sprite.frame) + sprite.frame_progress + elapsed * fps
	if sprite.sprite_frames.get_animation_loop(sprite.animation):
		position = fmod(position, float(count))
	else:
		position = minf(position, float(count - 1))
	sprite.set_frame_and_progress(int(position), position - floor(position))

## Configuração visual da torre. Cada campo aparece no Inspector da raiz da
## cena e pode apontar para qualquer cena em res://scenes/Projectiles.

const LazyArt := preload("res://scripts/data/lazy_art.gd")

@export_category("Ataque à Distância")
## Nome do perfil correspondente em AudioManager/Torres.
@export var tower_audio_id: String = "Torre1"
@export var level_1_projectile_scene: PackedScene = preload("res://scenes/Projectiles/Projectile_ArcoIniciante.tscn")
@export var level_2_projectile_scene: PackedScene = preload("res://scenes/Projectiles/Projectile_ArcoLongo.tscn")
@export var level_3_projectile_scene: PackedScene = preload("res://scenes/Projectiles/Projectile_BestaPesada.tscn")
## Segundo projétil do nível 3, pra torres que disparam de MAIS de um ponto
## na mesma rajada (ex.: Torre_Vampire_Alcance nível 3 = marcadores "tiro1" e
## "tiro2", cada um com um caixão diferente — ver get_projectile_scene_for_shot
## e _fire_tower_projectile). Deixa vazio pra torre continuar usando o mesmo
## projétil nos dois tiros.
@export var level_3_projectile_scene_2: PackedScene
## Caminho sob demanda pro projétil de nível 2/3/3-secundário — só pra torres
## cujo projétil daquele nível é DIFERENTE do nível 1 (ver
## docs/notas/torres__tower.md#lazy-projectile-paths). Quando preenchido,
## tem prioridade sobre o campo PackedScene de cima (que numa torre migrada
## fica com o default do script, nunca usado). Nas torres que não mudam, o
## campo PackedScene continua valendo — mesmo recurso de sempre.
@export_file("*.tscn") var level_2_projectile_scene_path: String = ""
@export_file("*.tscn") var level_3_projectile_scene_path: String = ""
@export_file("*.tscn") var level_3_projectile_scene_2_path: String = ""
## Nível 1 também por caminho (2026-09-19): é como a SKIN troca o projétil
## (TowerLevelArt._apply_projectile_paths escreve os 3) — sem este campo o
## nível 1 da skin atirava o projétil padrão. Vazio = o PackedScene de cima.
@export_file("*.tscn") var level_1_projectile_scene_path: String = ""
## Projétil da perna de SUPORTE (buff no aliado) das torres que fazem as duas
## coisas na mesma rajada — hoje o Bastião do Orc (Torre_Orc_MeleeBase, ver
## OrcTower._orc_bastion_fire) e o Furioso/Brutamontes (Torre_Orc_MeleeEspecial).
## Deixa vazio pra torre continuar usando o projétil do nível na perna de
## suporte também, como era antes.
@export var support_projectile_scene: PackedScene
## Skin do armor POR NÍVEL do Bastião do Orc (2026-09-02, pedido do usuário:
## "são 7 projéteis, cada um tem skin diferente" — só o 2º escudo do nível 3
## repete a skin do 1º, o resto é tudo distinto). Deixa vazio num nível pra
## ele cair em `support_projectile_scene` — ver
## OrcTower._orc_bastion_support_scene.
@export var support_projectile_scene_level_1: PackedScene
@export var support_projectile_scene_level_2: PackedScene
@export var support_projectile_scene_level_3: PackedScene

func get_projectile_scene(level: int) -> PackedScene:
	match level:
		2:
			if not level_2_projectile_scene_path.is_empty():
				return LazyArt.scene(level_2_projectile_scene_path)
			return level_2_projectile_scene
		3:
			if not level_3_projectile_scene_path.is_empty():
				return LazyArt.scene(level_3_projectile_scene_path)
			return level_3_projectile_scene
		_:
			if not level_1_projectile_scene_path.is_empty():
				return LazyArt.scene(level_1_projectile_scene_path)
			return level_1_projectile_scene

## shot_index é 0-based (0 = primeiro tiro da rajada, 1 = segundo...). Só o
## nível 3 tem uma cena própria pro segundo tiro hoje; qualquer outro
## índice/nível cai em get_projectile_scene(level) normal.
func get_projectile_scene_for_shot(level: int, shot_index: int) -> PackedScene:
	if level == 3 and shot_index == 1:
		if not level_3_projectile_scene_2_path.is_empty():
			return LazyArt.scene(level_3_projectile_scene_2_path)
		if level_3_projectile_scene_2 != null:
			return level_3_projectile_scene_2
	return get_projectile_scene(level)
