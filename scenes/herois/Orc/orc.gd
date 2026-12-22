# orc.gd
extends "res://scripts/player.gd"
class_name Orc
## orc.gd — classe Orc(a). Esqueleto igual ao archer.gd (ver
## Chars/Archer/archer.gd) — só identidade por enquanto, a diferenciação
## mecânica de verdade (o que faz o Orc jogar diferente do resto) ainda
## está em aberto, ver conversa sobre classes.
##
## CENA: Orc.tscn instancia Scenes/Player.tscn e troca o script, o
## AnimatedSprite2D (idle/walk/run/attack/hurt/death x down/up/side, ver
## Tilesets/enemys/orc-game-character-pixel-art/PNG/Orc1|2|3) — tudo no
## mesmo nó, do jeito que você organizou.
##
## PORRADA, NADA À DISTÂNCIA: o Orc é a única classe melee do jogo (ver
## can_equip_weapon — só deixa equipar arma marcada "melee" no
## ItemDatabase) e a única que CORRE até o monstro pra bater (ver
## is_melee_rusher/rush_to/perform_melee_hit/rush_back_to, chamados por
## CombatManager.attack_monster). Beholder e Esqueleto continuam com o
## combate à distância padrão (projétil, sem correr).

@export var class_name_label: String = "Orc"

## Chance de acerto: 80% no primeiro golpe — o MAIOR do jogo (a
## propriedade mora em player.gd agora; o valor vem de Orc.tscn). Ele é a
## classe de porrada: acerta mais que todo mundo no golpe único, e ainda
## bate 2-3 vezes por ataque — mas cada golpe extra rola com penalidade
## pesada (ver SECOND_HIT_PENALTY/THIRD_HIT_PENALTY), então a sequência
## inteira continua sendo aposta, não garantia.

## Frame (0-based) de "attack_<direção>" onde a arma visualmente conecta
## — é só NESSE frame que o dano é aplicado de verdade (ver
## perform_melee_hit abaixo). "Frame 4" pedido = índice 3 (1-indexado).
## Se a pancada estiver acontecendo cedo/tarde demais na animação, é só
## ajustar esse número.
const ATTACK_IMPACT_FRAME := 3

const RUSH_DURATION := 0.5   # ida E volta correndo pro ataque — rápido, sem enrolar

## Meia-largura VISUAL do Orc (ver Enemy.get_melee_gap — mesmo espírito,
## sprite 64x64 igual à maioria dos monstros). Combinada com o
## get_melee_gap() do ALVO em rush_to() pra achar o ponto de parada —
## antes era uma distância fixa (20px) medida do CENTRO do monstro, que
## não sabia nada sobre o tamanho de nenhum dos dois sprites e deixava o
## Orc quase encavalando o monstro no golpe.
const MELEE_GAP := 18.0
const MELEE_BUFFER := 6.0   # respiro extra além da soma dos dois raios visuais


func get_melee_gap() -> float:
	return MELEE_GAP


func _ready() -> void:
	super._ready()
	level_room_type = MapManager.RoomType.ARMORY   # sobe na Armaria


func is_melee_rusher() -> bool:
	return true


## Só deixa equipar arma marcada "melee": true no ItemDatabase — armas à
## distância nem mostram o botão "Equipar" pra ele (ver
## ItemsPanel._actions_for).
func can_equip_weapon(item_id: String) -> bool:
	return bool(ItemDatabase.get_item(item_id).get("melee", true))


## Motivo mostrado no BagModal quando can_equip_weapon() recusa acima —
## "melee": false na entrada de ItemDatabase.gd, ex. besta.
func equip_block_reason(_item_id: String) -> String:
	return "Orc só luta corpo a corpo — não pode equipar armas à distância."


## Corre (animação RUN, RUSH_DURATION segundos — bem mais rápido que o
## andar normal) até perto do monstro, parando antes de encostar nele —
## a distância de parada soma a meia-largura visual dos DOIS (a do Orc +
## a do alvo, ver target_gap/get_melee_gap) mais um respiro, não um
## número fixo que ignorava o tamanho de qualquer um dos dois sprites.
func rush_to(target_global_position: Vector2, target_gap: float = 0.0) -> void:
	var approach_distance: float = get_melee_gap() + target_gap + MELEE_BUFFER
	var offset: Vector2 = target_global_position - global_position
	var travel: Vector2 = offset
	if offset.length() > approach_distance:
		travel = offset.normalized() * (offset.length() - approach_distance)
	var approach_pos: Vector2 = global_position + travel

	# Rota pelo NavigationPolygon da sala (ver NavWalk/player.move_to) —
	# sala sem região ainda cai pra reta direta até approach_pos.
	var path: PackedVector2Array = NavWalk.find_path(get_world_2d(), global_position, approach_pos)
	var total_length: float = NavWalk.length(path)

	var tween := create_tween()
	for i in range(path.size() - 1):
		var leg_to: Vector2 = path[i + 1]
		var leg_length: float = path[i].distance_to(leg_to)
		if leg_length <= 0.0:
			continue
		var leg_duration: float = RUSH_DURATION * (leg_length / total_length) if total_length > 0.0 else RUSH_DURATION
		tween.tween_callback(func():
			_update_facing(leg_to - global_position)
			_play_animation("run_%s" % _facing))
		tween.tween_property(self, "global_position", leg_to, leg_duration)
	await await_or_timeout(tween.finished, ANIMATION_SAFETY_TIMEOUT)


## UM golpe corpo a corpo: toca "attack_<direção>" e só chama on_impact
## (aplica o dano de verdade — ver CombatManager.attack_monster) quando
## a animação passa pelo ATTACK_IMPACT_FRAME. Espera a animação inteira
## terminar antes de devolver o controle (é isso que dá o respiro entre
## golpe duplo/triplo, ver CombatManager.EXTRA_HIT_PAUSE).
func perform_melee_hit(on_impact: Callable) -> void:
	await _play_animation_with_impact("attack_%s" % _facing, ATTACK_IMPACT_FRAME, on_impact)


## Corre de volta (RUN, mesma RUSH_DURATION) pra onde ele estava antes
## de sair correndo pro ataque.
func rush_back_to(origin_global_position: Vector2) -> void:
	var path: PackedVector2Array = NavWalk.find_path(get_world_2d(), global_position, origin_global_position)
	var total_length: float = NavWalk.length(path)

	var tween := create_tween()
	for i in range(path.size() - 1):
		var leg_to: Vector2 = path[i + 1]
		var leg_length: float = path[i].distance_to(leg_to)
		if leg_length <= 0.0:
			continue
		var leg_duration: float = RUSH_DURATION * (leg_length / total_length) if total_length > 0.0 else RUSH_DURATION
		tween.tween_callback(func():
			_update_facing(leg_to - global_position)
			_play_animation("run_%s" % _facing))
		tween.tween_property(self, "global_position", leg_to, leg_duration)
	await await_or_timeout(tween.finished, ANIMATION_SAFETY_TIMEOUT)

	return_to_idle()


## --- Golpe Duplo (nível 1, sempre ativo) / Golpe Triplo (nível 2+) ---
## Cada golpe extra rola separado (ver CombatManager.attack_monster),
## com chance de acerto MENOR que o golpe anterior — o Orc não é preciso,
## é bruto: acerta o primeiro quase sempre, mas os golpes de sequência
## arriscam mais.
const SECOND_HIT_PENALTY := 25
const THIRD_HIT_PENALTY := 50


func get_attack_roll_count() -> int:
	return 3 if level >= 2 else 2


## Texto curto pros cards de "Nível" do HudSidePanel (ver player.gd).
func get_level_perk_text(target_level: int) -> String:
	if target_level == 2:
		return "Golpe Triplo — ganha um terceiro golpe."
	if target_level == 3:
		return "Empurrão — empurra o monstro pra outra sala."
	return ""


func get_extra_hit_penalty(extra_index: int) -> int:
	return THIRD_HIT_PENALTY if extra_index >= 1 else SECOND_HIT_PENALTY


## --- Empurrão (nível 3, uso único no jogo todo) ---
## Só aparece no botão HABILIDADE (ver HudSidePanel._on_skill_pressed)
## quando tem monstro na sala ATUAL do Orc — um botão por direção
## vizinha livre, igual ao "Selar Porta" do item Lacre de Ferro (ver
## ItemsPanel._actions_for). Reaproveita a mesma coreografia de câmera
## do monstro andando na Vez do Mundo (ver BoardManager.push_monster_to).
var _push_used: bool = false


func get_skill_actions() -> Array:
	if level < 3 or _push_used:
		return []
	if not ThreatManager.has_monster(current_room):
		return []
	var room_data: MapManager.RoomData = MapManager.get_room(current_room)
	if room_data == null:
		return []

	var actions: Array = []
	for dir in room_data.connections.keys():
		var target: Vector2i = room_data.connections[dir]
		if ThreatManager.room_is_full(target):
			continue
		var dir_label: String = MapManager.DIR_LABEL.get(dir, "?")
		actions.append({
			"label": "Empurrar: %s" % dir_label,
			"callback": func(): _do_push(target),
		})
	return actions


func _do_push(target: Vector2i) -> void:
	if not TurnManager.spend_ap_for_item_action(self):
		return
	if BoardManager.push_monster_to(current_room, target):
		_push_used = true
