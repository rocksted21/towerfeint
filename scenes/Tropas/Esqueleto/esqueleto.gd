# esqueleto.gd
extends "res://scripts/player.gd"
class_name EsqueletoHeroi
## esqueleto.gd — classe Esqueleto (jogável).
##
## class_name é "EsqueletoHeroi", não "Esqueleto" — esse nome já é usado
## pelo MONSTRO esqueleto (ver Enemys/Esqueleto/esqueleto.gd), e
## class_name precisa ser único no projeto inteiro. O rótulo mostrado
## pro jogador continua "Esqueleto" (class_name_label abaixo); só o
## identificador interno do script é diferente.
##
## CENA: Esqueleto.tscn instancia Scenes/Player.tscn e troca o script e
## o AnimatedSprite2D — mesmo esquema do Orc (ver Chars/Orc/Orc.tscn):
## idle/walk/run/attack/hurt/death x down/up/side, recortado do sprite
## sheet "Skeleton1" (ver Tilesets/enemys/skeletons-character-sprite-pack/
## PNG/Skeleton1/<Categoria>/Skeleton1_<Categoria>_full.png). Cada sheet
## tem 4 linhas de 64x64 — só as 3 primeiras são usadas (down/up/side,
## nessa ordem); a 4ª linha é uma pose extra sem uso (igual no Orc).
##
## --- TRAÇOS RACIAIS (sempre ativos, não dependem de nível — ver
## WoundManager.gd) --- Osso não sangra e osso não regenera sozinho:
## ## is_immune_to_bleeding()/is_immune_to_healing() abaixo. Isso é o
## preço de "Ossos Resistentes" (Lvl2, ver get_leve_pips_per_tier): ele
## aguenta mais golpe por degrau, mas nenhum remédio nem Restos de
## Fartura/Fonte da Despensa vai tirar o ferimento dele — só resolve com
## MUITO cuidado (ou não resolve, e ele carrega a marca até o fim da run).

@export var class_name_label: String = "Esqueleto"

## --- Lvl 1 (sempre ativo) — "Não Morre de Verdade": a PRIMEIRA vez no
## jogo todo que um golpe levaria este personagem a Tier.MORTO, ele não
## é eliminado — cai (fica "downed", sem emitir "incapacitated") e ganha
## um botão "Reanimar (1 PA)" — QUALQUER player no mesmo local pode
## gastar 1 PA pra levantar ele de volta em Tier.GRAVE, 0 leves (ainda
## mal, mas de pé — ver conversa de design, "balanceado deixar sequela").
## Da SEGUNDA vez em diante, é definitivo que nem todo mundo.
var _revive_used: bool = false
var _is_downed: bool = false
var _revive_prompt: AttackPrompt = null
const REVIVE_PROMPT_Y := 34.0

## --- Lvl 2 — "Ossos Resistentes": precisa de 4 leves (não 3) pra piorar
## de degrau (ver get_leve_pips_per_tier abaixo, consultado por
## WoundManager.pips_per_tier). Só vale a partir do nível 2 — antes
## disso ele usa o padrão de todo mundo.
const RESISTANT_PIPS_PER_TIER := 4

## --- Lvl 3 — em aberto (a pedido do usuário, decide depois). Sem
## regeneração automática nesta versão: ver traço racial "não cura"
## acima — regenerar sozinho contradiria isso, então o Lvl3 dele precisa
## ser outra coisa, ainda não definida.


func _ready() -> void:
	super._ready()
	level_room_type = MapManager.RoomType.CRYPT   # sobe na Cripta


func get_leve_pips_per_tier() -> int:
	return RESISTANT_PIPS_PER_TIER if level >= 2 else WoundManager.LEVE_PIPS_PER_TIER


func is_immune_to_bleeding() -> bool:
	return true


func is_immune_to_healing() -> bool:
	return true


## Texto curto pros cards de "Nível" do HudSidePanel (ver player.gd).
func get_level_perk_text(target_level: int) -> String:
	if target_level == 2:
		return "Ossos Resistentes — precisa de %d ferimentos leves (em vez de %d) pra piorar de estado." % [
			RESISTANT_PIPS_PER_TIER, WoundManager.LEVE_PIPS_PER_TIER
		]
	if target_level == 3:
		return ""   # em aberto — ver comentário do Lvl3 acima
	return ""


## Sobrescreve player.take_damage() só pra interceptar o golpe que
## mataria de vez — o resto (dano normal, já caído) usa a implementação
## de sempre (ver player.gd). Deixa WoundManager.register_hit() aplicar
## o golpe normalmente e só DEPOIS decide se deixa a morte valer ou
## devolve o personagem pra Grave (ver WoundManager.set_state).
func take_damage(amount: int) -> void:
	if amount <= 0 or _is_downed:
		return
	if WoundManager.is_dead(self):
		return

	var died: bool = WoundManager.register_hit(self)
	if not died:
		_play_hurt_effects()
		return

	if not _revive_used:
		WoundManager.set_state(self, WoundManager.Tier.GRAVE, 0)
		_go_down()
		return

	_play_death_effects()
	incapacitated.emit()


func _go_down() -> void:
	_is_downed = true
	if not _play_animation("death_%s" % _facing):
		_play_animation("death")
	_revive_prompt = AttackPrompt.new()
	_revive_prompt.position.y = REVIVE_PROMPT_Y
	# Único AttackPrompt do jogo que continua sendo BOTÃO de verdade (ver
	# Attackprompt.gd, v3): os outros viraram só rótulo porque o clique
	# passou pro objeto embaixo do mouse — aqui não tem objeto nenhum, o
	# alvo do clique é o próprio personagem caído.
	_revive_prompt.clickable = true
	add_child(_revive_prompt)
	_revive_prompt.set_label("Reanimar (1 PA)")
	_revive_prompt.pressed.connect(_on_revive_pressed)


func _on_revive_pressed() -> void:
	if TurnManager.phase != TurnManager.Phase.PLANNING:
		return
	var reviver := PartyManager.selected
	if reviver == null or reviver.current_room != current_room:
		return
	if not TurnManager.spend_ap_for_item_action(reviver):
		return

	_revive_used = true
	_is_downed = false
	if _revive_prompt:
		_revive_prompt.queue_free()
		_revive_prompt = null
	return_to_idle()
