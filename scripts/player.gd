# player.gd
extends CharacterBody2D
## player.gd — peão do jogador. Sem WASD, sem move_and_slide livre.
## A posição só muda quando algo chama move_to() (BoardManager ao trocar de
## sala, ou um Interactable ao levar o peão até um spot).
##
## v4 — is_moving: flag pública que fica true enquanto um move_to() está
## em andamento. Usada por Door.gd/Chest.gd em _resolve(): se o player
## já chegou no spot ANTES do "Executar" ser clicado (caso comum), não
## precisa esperar nada; se ainda está andando, aguarda move_finished
## de verdade antes de resolver a ação.

signal move_finished
signal incapacitated
signal leveled_up(player: Node, new_level: int)

## Geometria dos pips de ferimento desenhados sobre o personagem (ver
## _draw_wound_pips) — mesmo espaço que a barra de HP antiga usava, só
## que agora a quantidade de pips vem de WoundManager.pips_per_tier(),
## não mais de um max_hp fixo.
const WOUND_BAR_SIZE := Vector2(32.0, 5.0)
const WOUND_BAR_TOP := -30.0

## Limite de segurança pra qualquer espera de animação/tween de combate
## (ver await_or_timeout) — bem acima da duração real de qualquer
## animação/corrida, só existe pra nunca travar o jogo de vez.
const ANIMATION_SAFETY_TIMEOUT := 3.0

@export var move_duration: float = 1.75   # 1/5 da velocidade original (era 0.35)

## Chance de acerto BASE da classe, em % (ver CombatManager.get_hit_chance
## — arma/item de mão/sorte somam em cima disso). Fica AQUI na base, não
## em cada classe, porque antes só Orc e Arqueiro declaravam a
## propriedade: Beholder, Esqueleto e Vampiro caíam no DEFAULT_HIT_CHANCE
## do CombatManager e acertavam 100% dos golpes — combate sem tensão
## nenhuma. Cada cena de classe sobrescreve o valor no Inspector:
##   Orc 80 (mas 2-3 golpes por ataque, cada extra com penalidade forte,
##           ver orc.gd — é o melhor golpe único do jogo de propósito)
##   Esqueleto 75 · Vampiro 70 · Beholder/Arqueiro 65
## Ninguém passa do Orc: ele é a classe de porrada, os outros pagam
## precisão pelas habilidades que têm fora do combate.
@export_range(0, 100) var hit_chance: int = 70

## Qual marcador de Spots/ (P1, P2, P3, P4 na cena da sala) é a "casa"
## deste personagem — pra onde ele volta depois de interagir com um baú
## (ver Chest._resolve() / return_to_spot()). Hoje só existe 1 player em
## jogo, então isso fica 0 (P1) por padrão; quando o grupo tiver vários
## personagens ao mesmo tempo, cada um recebe seu próprio índice aqui.
@export_range(0, 3) var spot_index: int = 0

## Sala (MapManager.RoomType) onde uma ação bem-sucedida sobe esse
## personagem de nível — cada classe define a sua no Inspector (ver
## Chars/Orc/orc.gd, Chars/Beholder/beholder.gd,
## Chars/Esqueleto/esqueleto.gd). -1 = classe sem sala de nível própria.
@export var level_room_type: int = -1

var current_room: Vector2i = Vector2i.ZERO
var is_moving: bool = false

## --- Animação direcional (idle/walk/attack/death x down/up/side) ---
## Procura "AnimatedSprite2D" como filho direto — TODAS as cenas de
## classe (Orc.tscn, Beholder.tscn, Esqueleto.tscn, e a base
## Scenes/Player.tscn) têm um nó com esse nome exato, então funciona
## pra qualquer uma sem precisar de @export nem setup manual. Se uma
## animação pedida não existir ainda no SpriteFrames daquela cena
## (ex: "attack_down" antes de alguém desenhar o ataque), _play_animation()
## simplesmente não faz nada — nunca quebra por falta de arte.
@onready var _sprite: AnimatedSprite2D = get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D

var _facing: String = "down"        # "down" | "up" | "side"
var _facing_flipped: bool = false   # side foi desenhado olhando pra ESQUERDA — flip quando anda/olha pra DIREITA

## --- Nível (1 a 3) ---
## Dois gatilhos independentes, cada um só conta 1 vez, e o nível é
## sempre 1 + quantos desses já dispararam — não importa a ordem:
## - "banco": TurnManager.banked_milestone_reached (guardou PA sem usar)
## - "sala": executou uma ação com sucesso na level_room_type da classe
## Os dois só valem a partir de TurnManager.MIN_LEVEL_ROUND — sem isso
## dava pra upar tudo nas primeiras rodadas, rushando rápido demais.
## Ver TurnManager._on_banked_milestone_reached() e
## TurnManager.execute_turn() pra onde isso é chamado.
const MAX_LEVEL := 3

var level: int = 1
var _leveled_via_bank: bool = false
var _leveled_via_room: bool = false


func grant_level_via_bank() -> void:
	if _leveled_via_bank:
		return
	_leveled_via_bank = true
	_recalc_level()


func grant_level_via_room() -> void:
	if _leveled_via_room:
		return
	_leveled_via_room = true
	_recalc_level()


func has_leveled_via_bank() -> bool:
	return _leveled_via_bank


func has_leveled_via_room() -> bool:
	return _leveled_via_room


## Texto curto (uma frase) descrevendo o que a classe ganha ao alcançar
## 'target_level' (2 ou 3) — usado pelos cards de "Nível" do
## HudSidePanel (ver HudSidePanel._level_reward_roadmap) pra explicar a
## recompensa antes/depois de upar. Base = "" (sem habilidade nova nesse
## nível); cada classe sobrescreve pros níveis que importam (ver
## Chars/Orc/orc.gd, Chars/Beholder/beholder.gd, Chars/Esqueleto/esqueleto.gd).
func get_level_perk_text(_target_level: int) -> String:
	return ""


func _recalc_level() -> void:
	var new_level: int = 1 + int(_leveled_via_bank) + int(_leveled_via_room)
	new_level = min(new_level, MAX_LEVEL)
	if new_level == level:
		return
	level = new_level
	_apply_level_skin()
	leveled_up.emit(self, level)


## --- Skin por nível (1/2/3) ---
## Todo pack de arte das classes vem em três variações do mesmo
## personagem, e a única diferença entre elas no caminho do arquivo é um
## dígito (Skeleton1/2/3, Orc1/2/3 — "orc1_"/"orc2_" no nome do arquivo
## também —, Vampires1/2/3, Beholder1/2/3). Todas têm exatamente o mesmo
## tamanho de sheet e a mesma grade de frames, então subir de nível é
## literalmente trocar a TEXTURA de cada frame, mantendo região, ordem,
## velocidade e loop das animações montadas na cena da classe.
##
## Nada disso mexe no SpriteFrames original: ele é guardado inteiro em
## _base_skin_frames e SEMPRE serve de molde. Isso importa por dois
## motivos: as sub-resources de um PackedScene são COMPARTILHADAS entre
## as instâncias (mutar direto pintaria todo mundo da mesma classe de uma
## vez), e derivar sempre do nível 1 evita erro acumulado de 1->2->3.
const SKIN_PACK_PATTERN := "(?i)(skeleton|orc|vampires|beholder)[123]"

## Os packs não são 100% simétricos no NOME do arquivo: o Orc nível 1
## chama a folha de ataque em corrida de "run_attack_front", os níveis
## 2 e 3 chamam de "run_attack" (mesma folha, mesmo tamanho, mesma
## grade). Sem esse apelido o Orc trocava idle/walk/run/hurt/death de
## skin e mantinha o ataque na arte do nível 1 — o personagem "voltava"
## pro visual antigo bem na hora de bater. Cada par é tentado nos dois
## sentidos, quando o caminho traduzido direto não existe.
const SKIN_FILENAME_ALIASES := [
	["_run_attack_front_", "_run_attack_"],
]

var _base_skin_frames: SpriteFrames = null


func _apply_level_skin() -> void:
	if _sprite == null or _base_skin_frames == null:
		return

	# Guarda o que está tocando pra retomar no mesmo ponto — sem isso a
	# troca reinicia a animação e o personagem "pisca" pro frame 0.
	var current_anim: StringName = _sprite.animation
	var current_frame: int = _sprite.frame
	var was_playing: bool = _sprite.is_playing()

	_sprite.sprite_frames = _build_skin_frames(level)

	if _sprite.sprite_frames.has_animation(current_anim):
		_sprite.animation = current_anim
		_sprite.frame = min(current_frame, max(_sprite.sprite_frames.get_frame_count(current_anim) - 1, 0))
		if was_playing:
			_sprite.play(current_anim)


## Monta um SpriteFrames NOVO a partir de _base_skin_frames com as
## texturas do nível pedido. Frame cuja arte equivalente não existir
## naquele nível fica com a original (os packs não são 100% simétricos —
## ex: o Orc1 tem "run_attack_front", o Orc2/3 têm "run_attack").
func _build_skin_frames(target_level: int) -> SpriteFrames:
	if target_level <= 1:
		return _base_skin_frames

	var frames := SpriteFrames.new()
	var base_animations: PackedStringArray = _base_skin_frames.get_animation_names()

	for anim in base_animations:
		if not frames.has_animation(anim):
			frames.add_animation(anim)
		frames.set_animation_speed(anim, _base_skin_frames.get_animation_speed(anim))
		frames.set_animation_loop(anim, _base_skin_frames.get_animation_loop(anim))
		for i in _base_skin_frames.get_frame_count(anim):
			frames.add_frame(
				anim,
				_reskinned_texture(_base_skin_frames.get_frame_texture(anim, i), target_level),
				_base_skin_frames.get_frame_duration(anim, i)
			)

	# SpriteFrames.new() já nasce com "default" — tira se a base não tinha.
	if frames.has_animation(&"default") and not _base_skin_frames.has_animation(&"default"):
		frames.remove_animation(&"default")

	return frames


## 'path' se ele existir; senão a variação equivalente de
## SKIN_FILENAME_ALIASES que exista; senão "" (o chamador mantém a arte
## original daquele frame).
func _existing_skin_path(path: String) -> String:
	if ResourceLoader.exists(path):
		return path
	for alias in SKIN_FILENAME_ALIASES:
		for pair in [[alias[0], alias[1]], [alias[1], alias[0]]]:
			if not path.contains(pair[0]):
				continue
			var candidate: String = path.replace(pair[0], pair[1])
			if ResourceLoader.exists(candidate):
				return candidate
	return ""


func _reskinned_texture(source: Texture2D, target_level: int) -> Texture2D:
	var atlas_texture := source as AtlasTexture
	if atlas_texture == null or atlas_texture.atlas == null:
		return source

	var source_path: String = atlas_texture.atlas.resource_path
	if source_path == "":
		return source

	var regex := RegEx.new()
	if regex.compile(SKIN_PACK_PATTERN) != OK:
		return source
	# "${1}" e não "$1": com nível 2 o replacement viraria "$12", que o
	# PCRE lê como o grupo 12 (inexistente) e some com tudo.
	var target_path: String = _existing_skin_path(regex.sub(source_path, "${1}%d" % target_level, true))
	if target_path == "" or target_path == source_path:
		return source

	var target_atlas: Texture2D = load(target_path)
	if target_atlas == null:
		return source

	var reskinned := AtlasTexture.new()
	reskinned.atlas = target_atlas
	reskinned.region = atlas_texture.region
	reskinned.margin = atlas_texture.margin
	reskinned.filter_clip = atlas_texture.filter_clip
	return reskinned


## --- Ganchos de combate pra classes que mudam como o ataque funciona
## (ver Chars/Orc/orc.gd — "Golpe Duplo"/"Golpe Triplo"). Base = 1 golpe
## normal, sem penalidade — CombatManager.attack_monster() chama isso
## via has_method(), então uma classe sem esses métodos joga normal.

## Quantos golpes o ataque desse personagem dispara (cada um com sua
## própria rolagem e seu próprio projétil, um de cada vez).
func get_attack_roll_count() -> int:
	return 1


## Penalidade de chance de acerto (pontos percentuais) pro golpe extra
## de índice 'extra_index' (0 = segundo golpe do ataque, 1 = terceiro).
## Só é consultado se get_attack_roll_count() > 1.
func get_extra_hit_penalty(_extra_index: int) -> int:
	return 0


## Dano base do golpe, ANTES do bônus da arma (ver
## CombatManager.attack_monster) — todo mundo usa o padrão do jogo
## (CombatManager.PLAYER_ATTACK_DAMAGE = 1) por enquanto; uma classe
## específica pode sobrescrever isso depois se precisar bater diferente
## dos outros (ex: um combo com vários golpes fracos).
func get_base_attack_damage() -> int:
	return CombatManager.PLAYER_ATTACK_DAMAGE


## --- Ganchos de ferimento (ver WoundManager.gd) — base = ninguém tem
## nada especial: precisa de LEVE_PIPS_PER_TIER golpes por degrau, sangra
## e cura normal. Sobrescrito pelo Esqueleto (ver Chars/Esqueleto/
## esqueleto.gd — "Ossos Resistentes"/não sangra/não cura).

func get_leve_pips_per_tier() -> int:
	return WoundManager.LEVE_PIPS_PER_TIER


func is_immune_to_bleeding() -> bool:
	return false


func is_immune_to_healing() -> bool:
	return false


## Sobrescrito pelo Orc (só equipa MELEE — ver Chars/Orc/orc.gd). Base
## aceita qualquer arma. Ver ItemsPanel._actions_for(): o botão
## "Equipar" some pra armas que isso recusa (ver ItemDatabase, campo
## "melee" de cada arma).
func can_equip_weapon(_item_id: String) -> bool:
	return true


## Motivo (texto pro jogador) de por que can_equip_weapon() acima recusou
## esta arma — Base nunca recusa, então nunca precisa de motivo. Orc
## sobrescreve pra explicar a restrição melee (ver Chars/Orc/orc.gd).
## Usado por BagModal pra mostrar um aviso em vez de só sumir o botão
## "Equipar" sem dizer por quê.
func equip_block_reason(_item_id: String) -> String:
	return ""


## Arma com que esta classe COMEÇA a partida, já na mão esquerda: arraste
## a cena da arma aqui no Inspector (ver Weapons/*.tscn, cada uma com
## WeaponAudioProfile.gd — o "item_id" exportado NAQUELA cena é a entrada
## do ItemDatabase que _ready() concede, ver _resolve_starting_weapon_id
## abaixo e InventoryManager.grant_starting_weapon). Respeite
## can_equip_weapon() da classe (o Orc só usa melee). Vazio = a classe
## começa de mão nua, e aí ela carrega a penalidade de
## CombatManager.BAREHANDED_HIT_PENALTY até achar uma arma no castelo.
@export var starting_weapon_scene: PackedScene = null


## Lê o "item_id" exportado na cena de starting_weapon_scene sem deixar
## nenhuma instância pendurada (instancia só pra ler o campo, libera na
## hora — nunca fica de fora da árvore). "" pra campo vazio ou pra uma
## cena que não tenha esse export (ver WeaponAudioProfile.gd).
func _resolve_starting_weapon_id() -> String:
	if starting_weapon_scene == null:
		return ""
	var profile: Node = starting_weapon_scene.instantiate()
	var item_id: String = String(profile.get("item_id"))
	profile.free()
	return item_id


## Sobrescrito pelo Vampiro (ver Chars/Vampire/vampire.gd — "Passos
## Silenciosos", Lvl1 sempre ativo). Base = false, ninguém silencia a
## sala que acabou de sair (ver BoardManager.try_move — só a saída, a
## entrada continua gerando ruído normal pra todo mundo).
func silences_room_exit() -> bool:
	return false


## Sobrescrito pelo Vampiro (ver Chars/Vampire/vampire.gd — "Sangue
## Frio", Lvl2). Base = false. Quando true, a checagem de Atenção do
## Castelo NA SALA ONDE ESSE PLAYER ESTÁ ignora a ameaça crescente do
## castelo (menace, ver TurnManager._start_world_turn) — só vale pro
## instante em que a checagem roda pra ESTE player especificamente, não
## pra sala em geral (ver comentário lá).
func calms_ambient_menace() -> bool:
	return false


## --- Habilidades ativas de classe (botão "HABILIDADE" no HudSidePanel) ---
## Cada entrada é {"label": String, "callback": Callable}, EXATAMENTE
## como as ações de item em ItemsPanel._actions_for() — reaproveita o
## mesmo ItemInfoCard flutuante. Base = lista vazia (sem botão pra
## classes sem habilidade ativa). Ver Chars/Orc/orc.gd (empurrão) e
## Chars/Beholder/beholder.gd (rituais) pros usos de verdade.
func get_skill_actions() -> Array:
	return []


func _ready() -> void:
	add_to_group("player")
	z_as_relative = false
	z_index = 50

	# Molde da skin — o SpriteFrames que veio da cena da classe, com as
	# texturas do nível 1. Nunca é modificado (ver _apply_level_skin).
	if _sprite != null:
		_base_skin_frames = _sprite.sprite_frames

	queue_redraw()

	# Ninguém entra no castelo de mão vazia (ver starting_weapon_scene).
	InventoryManager.grant_starting_weapon(self, _resolve_starting_weapon_id())

	InventoryManager.item_used.connect(_on_item_used)
	# número da ordem de prioridade muda a cada rodada (ver
	# TurnManager.get_turn_rank) — precisa redesenhar o badge junto dos
	# pips de ferimento.
	TurnManager.round_started.connect(func(_n): queue_redraw())
	# Ferimento mudou (golpe, cura, sangramento) — só redesenha se for
	# ESTE player (ver WoundManager.wound_changed, sinal global pra todos).
	WoundManager.wound_changed.connect(func(p, _tier, _pips): if p == self: queue_redraw())


## Anda por dentro do NavigationPolygon da sala atual (ver NavWalk) —
## sala sem região desenhada ainda cai pra reta direta [origem, alvo],
## igual ao comportamento antigo. Cada perna vira e toca "walk_<direção>"
## de novo, pra virar de verdade nas curvas da rota (não só no destino
## final).
func move_to(target_global_position: Vector2) -> void:
	is_moving = true

	var path: PackedVector2Array = NavWalk.find_path(get_world_2d(), global_position, target_global_position)
	var total_length: float = NavWalk.length(path)

	var tween := create_tween()
	for i in range(path.size() - 1):
		var leg_to: Vector2 = path[i + 1]
		var leg_length: float = path[i].distance_to(leg_to)
		if leg_length <= 0.0:
			continue
		var leg_duration: float = move_duration * (leg_length / total_length) if total_length > 0.0 else move_duration
		tween.tween_callback(func():
			_update_facing(leg_to - global_position)
			_play_animation("walk_%s" % _facing))
		tween.tween_property(self, "global_position", leg_to, leg_duration)
	await await_or_timeout(tween.finished, ANIMATION_SAFETY_TIMEOUT)

	is_moving = false
	return_to_idle()
	move_finished.emit()


## Anda de volta pro spot (Spots/P1..P4) deste personagem na sala atual —
## chamado depois de resolver uma interação que levou o player até um
## ponto fixo (ver Chest._resolve()). Sem esse marcador (sala ainda sem
## Spots), espalha em volta de onde já está em vez de ficar parado —
## vários personagens que abriram o MESMO baú juntos convergem pro mesmo
## pixel (Chest._on_intention_confirmed manda todo mundo pra cima do
## baú); sem separar depois, ficam empilhados um em cima do outro (ver
## BoardManager.spread_position).
func return_to_spot() -> void:
	var room_node: Node2D = BoardManager.room_nodes.get(current_room)
	if room_node == null:
		return
	var spot := room_node.get_node_or_null("Spots/P%d" % (spot_index + 1))
	if spot:
		await move_to(spot.global_position)
		return
	await move_to(BoardManager.spread_position(global_position, self))


## Decide "down"/"up"/"side" pelo eixo dominante do deslocamento (ex:
## andou mais na horizontal que na vertical -> "side") — evita ficar
## trocando de animação toda hora num movimento quase-diagonal.
func _update_facing(delta: Vector2) -> void:
	if delta.length() < 1.0:
		return
	if abs(delta.x) > abs(delta.y):
		_facing = "side"
		_facing_flipped = delta.x > 0.0
	elif delta.y > 0.0:
		_facing = "down"
	else:
		_facing = "up"


## Espera 'target_signal' disparar, mas NUNCA por mais que 'timeout'
## segundos — se o sinal nunca vier (nó liberado no meio do caminho,
## animação travada, qualquer imprevisto), destrava sozinho depois do
## tempo limite em vez de segurar o jogo pra sempre. Isso importa MUITO
## aqui: quem chama isso (attack_monster -> Interactable._resolve() ->
## TurnManager.execute_turn()) só volta a fase pra PLANNING depois que
## tudo isso retorna — travado aqui = jogo inteiro parece "morto" (nada
## responde, mas não é um crash).
## v2 — CORREÇÃO CRÍTICA: lambda em GDScript captura variável local do
## escopo de fora POR VALOR, não por referência — um "var done := false"
## + "func(): done = true" NUNCA fazia o "done" de fora virar true de
## verdade (a lambda só mudava a cópia DELA). Resultado: essa função
## sempre esperava o timeout INTEIRO (3s), mesmo quando o sinal disparava
## certinho em 0.5s — daí a corrida "lenta" e o resto travado. Um
## Dictionary é tipo referência: a lambda e o escopo de fora enxergam o
## mesmo objeto, então a mutação agora aparece dos dois lados.
func await_or_timeout(target_signal: Signal, timeout: float) -> void:
	var state := {"done": false}
	var on_fire := func(): state.done = true
	target_signal.connect(on_fire, CONNECT_ONE_SHOT)

	var elapsed := 0.0
	while not state.done and elapsed < timeout:
		await get_tree().process_frame
		elapsed += get_process_delta_time()

	# get_object() checa se o dono do sinal (ex: o projétil, que se
	# auto-libera logo depois de emitir "impact" — ver Projectile._on_arrived)
	# ainda existe. Sem essa checagem, is_connected()/disconnect() num
	# sinal cujo dono já foi de vez espirra "Parameter obj is null" no
	# console toda vez que um ataque à distância acerta — inofensivo (o
	# CONNECT_ONE_SHOT já cuida de desconectar sozinho), mas mancha o
	# log e mascara erros de verdade.
	if target_signal.get_object() and target_signal.is_connected(on_fire):
		target_signal.disconnect(on_fire)


## POSE DE DESCANSO ÚNICA: acabou QUALQUER gesto (andou, correu, atacou,
## apanhou, foi reanimado), o boneco volta pra "idle_down" — sempre a
## mesma, sempre virado pra câmera. Não é só cosmético: as animações de
## ação não repetem (loop = 0 nas cenas de classe), então quem não voltava
## pro idle ficava CONGELADO no último frame do golpe — foi o que
## aconteceu com o Beholder depois de atacar, e valia pra qualquer classe
## à distância (ver play_attack_animation).
##
## Volta virado pra baixo, e não pro último rumo em que ele estava, de
## propósito: parado é parado, o tabuleiro fica mais legível quando todo
## mundo em repouso encara o jogador.
##
## Tenta as três em ordem e para na primeira que a classe tiver
## desenhada: "idle_down" (o normal), "idle", e por último "default" —
## a única que existe em quem ainda está com a arte de rascunho (ver
## Scenes/Player.tscn e Chars/Archer). Sem nenhuma das três não faz nada,
## mesma tolerância de _play_animation: falta de arte nunca quebra o jogo.
func return_to_idle() -> void:
	_facing = "down"
	_facing_flipped = false
	for anim_name in ["idle_down", "idle", "default"]:
		if _play_animation(anim_name):
			return


## Toca 'anim_name' se ela existir no SpriteFrames desse personagem —
## silenciosamente ignora se não existir (ver comentário de _sprite lá
## em cima). Cuida do flip_h sozinho pras animações "_side".
func _play_animation(anim_name: String) -> bool:
	if _sprite == null or _sprite.sprite_frames == null:
		return false
	if not _sprite.sprite_frames.has_animation(anim_name):
		return false
	_sprite.flip_h = _facing_flipped if anim_name.ends_with("_side") else false
	_sprite.play(anim_name)
	return true


## Toca 'anim_name' e chama 'on_impact' assim que a animação passar do
## frame 'impact_frame' (índice 0-based — "frame 4" pedido = índice 3)
## em diante — é o que faz a "pancada" do ataque (ou o efeito da
## reação de "hurt") acontecer NUM PONTO ESPECÍFICO do gesto, não no
## instante em que a animação começa a tocar. Só retorna quando a
## animação (não-repetida) termina de verdade. Se a animação não
## existir ainda (arte não chegou), chama on_impact() na hora, sem
## travar nada — nunca fica esperando um sinal que não vai vir.
## v2 — mesma correção do await_or_timeout: "fired" precisa ser um
## Dictionary (tipo referência), senão a checagem "if not fired" lá
## embaixo NUNCA via a mutação feita dentro da lambda — on_impact()
## disparava DUAS vezes (uma no frame certo, outra de novo no final "de
## segurança"), contando o mesmo golpe duas vezes (dano em dobro).
func _play_animation_with_impact(anim_name: String, impact_frame: int, on_impact: Callable) -> void:
	if not _play_animation(anim_name):
		on_impact.call()
		return

	var state := {"fired": false}
	var on_frame_changed: Callable
	on_frame_changed = func():
		if not state.fired and _sprite.frame >= impact_frame:
			state.fired = true
			on_impact.call()
	_sprite.frame_changed.connect(on_frame_changed)

	await await_or_timeout(_sprite.animation_finished, ANIMATION_SAFETY_TIMEOUT)

	if _sprite.frame_changed.is_connected(on_frame_changed):
		_sprite.frame_changed.disconnect(on_frame_changed)
	if not state.fired:
		on_impact.call()   # segurança: garante que o efeito sempre dispara

	# Volta sozinho pro idle depois de um golpe/hurt — menos na morte,
	# que fica congelada no último frame de propósito.
	if not anim_name.begins_with("death"):
		return_to_idle()


## Chamado por CombatManager pro ataque À DISTÂNCIA padrão (ver
## CombatManager._fire_player_hit) — toca "attack_<direção>" sem ligar
## pra frame específico (o dano aplica quando o projétil chega). Classes
## melee (ver Orc) não usam isso — elas sobrescrevem is_melee_rusher()
## e perform_melee_hit(), que sincroniza a "pancada" com o frame certo.
##
## Espera a animação acabar e SÓ ENTÃO volta pro idle (ver
## return_to_idle). Sem isso o boneco ficava parado no último frame do
## golpe pro resto da partida — o "Beholder travado depois de atacar".
## Quem chama não precisa esperar nada: o CombatManager dispara isto e
## segue pro projétil no mesmo instante, como sempre.
func play_attack_animation() -> void:
	if not _play_animation("attack_%s" % _facing):
		return
	await await_or_timeout(_sprite.animation_finished, ANIMATION_SAFETY_TIMEOUT)
	return_to_idle()


## --- Ganchos de combate corpo a corpo (ver Chars/Orc/orc.gd) ---
## Base = ninguém é melee-rusher, então CombatManager.attack_monster()
## usa o fluxo padrão (projétil) pra qualquer classe que não sobrescreva
## isso — Beholder e Esqueleto continuam à distância por enquanto.

func is_melee_rusher() -> bool:
	return false


## Meia-largura VISUAL deste personagem (ver Enemy.get_melee_gap, mesmo
## espírito do outro lado do combate corpo a corpo) — 0 aqui porque só
## quem sobrescreve is_melee_rusher() chega perto o bastante pra isso
## importar (ver Orc.get_melee_gap).
func get_melee_gap() -> float:
	return 0.0


## Corre (RUN, 2x velocidade) até perto do alvo, ANTES do primeiro
## golpe de uma sequência de ataque. 'target_gap' é a meia-largura
## visual do alvo (ver Enemy.get_melee_gap) — combinada com
## get_melee_gap() deste personagem pra decidir onde parar sem
## encavalar os sprites (ver Orc.rush_to).
func rush_to(_target_global_position: Vector2, _target_gap: float = 0.0) -> void:
	pass


## Resolve UM golpe corpo a corpo — toca a animação de ataque e chama
## 'on_impact' exatamente no frame de impacto (ver ATTACK_IMPACT_FRAME
## no Orc). CombatManager passa o callback que aplica o dano de verdade
## (ou o "errou", se a rolagem falhou) — este método só cuida de QUANDO
## isso acontece na animação, não do resultado do combate em si.
func perform_melee_hit(on_impact: Callable) -> void:
	on_impact.call()


## Corre de volta pra onde estava, depois do último golpe da sequência.
func rush_back_to(_origin_global_position: Vector2) -> void:
	pass


## Frame (0-based) da animação "hurt_<direção>" onde o efeito da reação
## fica marcado — mesmo princípio do golpe do Orc, reservado pra um
## efeito visual futuro (flash, número de dano flutuante) se quiser
## sincronizar com esse instante depois.
const HURT_IMPACT_FRAME := 3   # "frame 4", 1-indexado


## 'amount' não é mais "quantos pontos de dano" — qualquer golpe que
## chegue aqui com amount > 0 conta como UM golpe pro sistema de
## ferimentos (ver WoundManager.register_hit), não importa a magnitude.
## Quem chama (CombatManager, RoomTraitManager — Marca de Sangue,
## EventDeckManager — Ferida do Castelo) continua passando um int só
## pra manter "sem dano nenhum" (amount <= 0, ex: item de mão bloqueou
## o golpe inteiro) funcionando sem gerar ferimento.
func take_damage(amount: int) -> void:
	if amount <= 0:
		return
	if WoundManager.is_dead(self):
		return

	var died: bool = WoundManager.register_hit(self)
	if died:
		_play_death_effects()
		incapacitated.emit()
	else:
		_play_hurt_effects()


## Quebrado em dois (ver take_damage acima) pra quem sobrescreve
## take_damage() poder tocar o efeito certo sem duplicar áudio/animação
## nem chamar WoundManager.register_hit() duas vezes (ver
## Chars/Esqueleto/esqueleto.gd — "Não Morre de Verdade", que intercepta
## a morte DEPOIS de registrar o golpe, não antes).
func _play_death_effects() -> void:
	AudioManager.play_death(self)
	if not _play_animation("death_%s" % _facing):
		_play_animation("death")


func _play_hurt_effects() -> void:
	AudioManager.play_hurt(self)
	_play_animation_with_impact("hurt_%s" % _facing, HURT_IMPACT_FRAME, func(): pass)


func _on_item_used(user: Node, item_id: String) -> void:
	if user != self:
		return
	var scene_root := get_tree().current_scene
	if scene_root == null:
		return

	var data: Dictionary = ItemDatabase.get_item(item_id)
	var color: Color = GameStyle.SAFE_GREEN
	if data.get("type", -1) == ItemDatabase.ItemType.UTILITY:
		color = GameStyle.WARNING_AMBER

	var effect := ItemUseEffect.new()
	effect.setup(color)
	scene_root.add_child(effect)
	effect.global_position = global_position


func _draw() -> void:
	_draw_wound_pips()
	_draw_turn_rank_badge()


## Pips de ferimento LEVE rumo ao PRÓXIMO degrau (ver WoundManager) —
## cor muda com o tier ATUAL: verde em Saudável, âmbar em Ferido,
## vermelho em Grave — pra ficar óbvio de longe que esse personagem está
## a poucos golpes da morte. Nada desenhado em Morto (a animação de
## morte já conta a história). O painel esquerdo (ver conversa de UI)
## mostra o resto (tags, estado por nome) — isto aqui é só o resumo
## visual no tabuleiro.
func _draw_wound_pips() -> void:
	if WoundManager.is_dead(self):
		return

	var total: int = WoundManager.pips_per_tier(self)
	if total <= 0:
		return
	var filled_count: int = WoundManager.get_leve_pips(self)
	var tier: int = WoundManager.get_tier(self)
	var fill_color: Color = GameStyle.SAFE_GREEN
	if tier == WoundManager.Tier.GRAVE:
		fill_color = GameStyle.DANGER_RED
	elif tier == WoundManager.Tier.FERIDO:
		fill_color = GameStyle.WARNING_AMBER

	var gap := 2.0
	var pip_width: float = (WOUND_BAR_SIZE.x - gap * (total - 1)) / float(total)
	pip_width = max(pip_width, 3.0)

	var total_width: float = pip_width * total + gap * (total - 1)
	var start_x: float = -total_width / 2.0

	for i in range(total):
		var x: float = start_x + i * (pip_width + gap)
		var rect := Rect2(Vector2(x, WOUND_BAR_TOP), Vector2(pip_width, WOUND_BAR_SIZE.y))
		var filled: bool = i < filled_count
		draw_rect(rect, fill_color if filled else GameStyle.STONE_MID)
		draw_rect(rect, GameStyle.STONE_DARK, false, 1.0)


const TURN_BADGE_SIZE := 12.0
const TURN_BADGE_GAP := 4.0

## Badge coladinho na pontinha esquerda da barra de vida, no board (não
## só no HUD — assim TODO MUNDO vê a ordem de prioridade de TODO MUNDO
## essa rodada, não só quem está com o personagem selecionado). Número
## vem de TurnManager.get_turn_rank(), que já roda round 1: P1=1,P2=2...
## round 2: quem era P2 vira 1, etc (ver TurnManager._turn_order_for_round).
## Só desenha com 2+ personagens na party — sozinho não diz nada.
func _draw_turn_rank_badge() -> void:
	if PartyManager.members.size() <= 1:
		return
	var rank: int = TurnManager.get_turn_rank(self)
	if rank <= 0:
		return

	var total_width: float = max(WOUND_BAR_SIZE.x, TURN_BADGE_SIZE)   # segurança se WOUND_BAR_SIZE mudar
	var badge_start_x: float = -total_width / 2.0
	var badge_rect := Rect2(
		Vector2(badge_start_x - TURN_BADGE_GAP - TURN_BADGE_SIZE, WOUND_BAR_TOP + (WOUND_BAR_SIZE.y - TURN_BADGE_SIZE) / 2.0),
		Vector2(TURN_BADGE_SIZE, TURN_BADGE_SIZE)
	)

	draw_rect(badge_rect, GameStyle.STONE_DARK)
	draw_rect(badge_rect, GameStyle.WARNING_AMBER, false, 1.0)

	var font: Font = GameStyle.pixel_font
	var text := str(rank)
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, GameStyle.FONT_SIZE_SMALL)
	var text_pos := badge_rect.position + (badge_rect.size - text_size) / 2.0 + Vector2(0, text_size.y * 0.8)
	draw_string(font, text_pos, text, HORIZONTAL_ALIGNMENT_CENTER, -1, GameStyle.FONT_SIZE_SMALL, GameStyle.WARNING_AMBER)
