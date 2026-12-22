extends RefCounted
class_name HeroCardLock
## hero_card_lock.gd — O CARD TRANCADO da tela de heróis (2026-09-09). Hoje só a
## LUMALI cai aqui: ela abre pra quem VENCE o TUTORIAL (ver
## scripts/progression/hero_unlocks.gd).
##
## O padrão do jogo pra travado é o do codex: NÃO mostrar o nome, mostrar a
## META. Silhueta preta no lugar do retrato, "???" no lugar do nome, e o chip
## dizendo o que fazer pra abrir — o card vira um convite, não um aviso de erro.
## ver docs/notas/ui__hero_select__hero_card.md#trancado

## Nome escondido. Três interrogações e mais nada — REGRA DE OURO.
const HIDDEN_NAME := "???"
## A silhueta: o mesmo sprite, preto. Não é alpha — um herói meio transparente
## lê como "carregando", e preto chapado lê como "ainda não é seu".
const SILHOUETTE := Color(0.05, 0.05, 0.08, 1.0)
## Repouso do card inteiro (o não-escolhido normal é 0.72; o trancado é mais
## fundo ainda, mas continua legível no celular).
const REST := Color(0.6, 0.58, 0.66, 1.0)


static func is_locked(hero_id: String) -> bool:
	return not Progression.hero_unlocked(hero_id)


## Trancado SÓ-ADM (Vossan, 2026-09-26) mostra nome e cara, só apagado.
static func hides_face(hero_id: String) -> bool:
	return is_locked(hero_id) and not HeroUnlocks.admin_only(hero_id)


## O texto do chip: a meta que abre o herói ("Ensine alguém a jogar").
static func goal_text(hero_id: String) -> String:
	return str(Progression.hero_goal(hero_id).get("text", ""))


## Aplica a cara de trancado num card já montado por HeroSelectCard.build.
## Chamada de lá mesmo — quem monta a tela não precisa saber que isto existe.
static func apply(card: Button, preview: HeroSpritePreview, name_label: Label, show_face: bool = false) -> void:
	card.disabled = true
	card.modulate = REST
	# UIKit.wire_interaction guarda o modulate de repouso em meta pra saber pra
	# onde voltar depois do hover — sem isto o card trancado acenderia ao toque.
	card.set_meta("_kit_rest_modulate", REST)
	if show_face:
		return
	if preview != null:
		preview.modulate = SILHOUETTE
	if name_label != null:
		name_label.text = HIDDEN_NAME


## A META do card trancado pulsa de leve (2026-09-23) — convida sem gritar.
## Brilho, não alpha: alpha baixo lê como desligado.
const PULSE_BRIGHT := Color(1.35, 1.3, 1.15, 1.0)
const PULSE_SECONDS := 0.9

static func pulse(node: CanvasItem) -> void:
	node.ready.connect(_start_pulse.bind(node), CONNECT_ONE_SHOT)

static func _start_pulse(node: CanvasItem) -> void:
	if not is_instance_valid(node):
		return
	var tween := node.create_tween().set_loops()
	tween.tween_property(node, "modulate", PULSE_BRIGHT, PULSE_SECONDS).set_trans(Tween.TRANS_SINE)
	tween.tween_property(node, "modulate", Color.WHITE, PULSE_SECONDS).set_trans(Tween.TRANS_SINE)
