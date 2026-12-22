extends RefCounted
class_name TowerAim
## tower_aim.gd — A ORDEM DE MIRA de cada torre (2026-09-18). Pedido do
## usuário: contra uma build tank o jogador precisa poder dizer em quem a
## torre atira, mas SEM o menu por torre no meio do combate (o combate trava o
## dock de propósito). Então a ordem se escolhe na fase de decisão, junto com
## plantar/evoluir, e a torre NASCE com ela.
##
## Três ordens, e só. PERTO é o que o jogo sempre fez.
##   near  PERTO    o alvo mais próximo (padrão, comportamento antigo)
##   tank  + VIDA   quem tem mais vida TOTAL (a barra cheia, não a atual) —
##                  fura a build tank, e a torre TRAVA nesse alvo
##   weak  - VIDA   quem tem menos vida — limpa a tropinha e deixa o tank sozinho
##
## Estado: game.tower_aims (célula-âncora -> chave). Espelha tower_variants —
## entra no keyframe online, some quando a torre é vendida/capturada/enviada.
## ver docs/notas/towers__tower_aim.md#cabecalho

## A régua das torres — daqui sai só `aim_recheck_seconds`.
const BASELINE := preload("res://tuning/tower_baseline_tuning.tres")

const NEAR := "near"
const TANK := "tank"
const WEAK := "weak"
const ORDER: Array[String] = [NEAR, TANK, WEAK]
## Título do cartão na aba TORRES do loadout: curto e GRANDE (o jogo é de
## celular). Diz em quem a torre atira, não o nome da regra. Sem acento de
## propósito: "PRÓXIMOS" em caixa alta na fonte pixel sai com o acento dobrado
## (ver [[feedback_no_unicode_symbols_in_pixel_font]]).
const LABELS := {NEAR: "MAIS PROXIMOS", TANK: "MAIS VIDA TOTAL", WEAK: "MENOS VIDA"}
## Ícone do cartão — o alvo do pack de botões e o coração pra cima/pra baixo dos
## packs de buff/debuff, a mesma família dos cartões do menu.
const ICONS := {
	NEAR: "res://ui/icones/botoes_ui/distancia.png",
	TANK: "res://ui/icones/diversos/buff-skill-pixel-art-icons/PNG/buff_vida.png",
	WEAK: "res://ui/icones/diversos/debuff-skill-pixel-art-icons/PNG/debuff_vida.png",
}
## Descrição curta pro cartão da aba TORRES do loadout (ver
## TowerAimLoadoutRow) — a mira PADRÃO com que o arquétipo nasce.
## ver docs/notas/towers__tower_aim.md#card-desc
const CARD_DESC := {
	NEAR: "Mira no mais próximo. Como sempre foi.",
	TANK: "Mira em quem tem MAIS vida. Fura build tank.",
	WEAK: "Mira em quem tem MENOS vida. Limpa a tropinha.",
}


static func _key(key: String) -> String:
	return key if key in ORDER else NEAR


static func label(key: String) -> String:
	return str(LABELS[_key(key)])


static func icon_path(key: String) -> String:
	return str(ICONS[_key(key)])


static func card_desc(key: String) -> String:
	return str(CARD_DESC[_key(key)])



## A ordem desta torre. Célula desconhecida = PERTO.
static func of(game: Node2D, cell: Vector2i) -> String:
	var key := str(game.tower_aims.get(cell, NEAR))
	return key if key in ORDER else NEAR


## Trocar de ordem sempre solta o alvo travado — senão a torre continuaria
## grudada no gordo depois de virar MENOS VIDA.
static func set_for(game: Node2D, cell: Vector2i, key: String) -> void:
	game.tower_aim_locks.erase(cell)
	if key == NEAR or not key in ORDER:
		game.tower_aims.erase(cell)  # PERTO é ausência: keyframe menor
		return
	game.tower_aims[cell] = key


static func clear(game: Node2D, cell: Vector2i) -> void:
	game.tower_aims.erase(cell)
	game.tower_aim_locks.erase(cell)


## REORDENA a lista de alvos da torre segundo a ordem dela. `found` são os
## dicionários {index, distance} que TowerDamage montou, já ordenados por
## distância — a distância continua sendo o desempate, então PERTO sai daqui
## intocado e o MENOS VIDA fica estável (sort_custom do Godot não é).
static func sort_found(game: Node2D, cell: Vector2i, found: Array[Dictionary]) -> void:
	var key := of(game, cell)
	if key == NEAR or found.is_empty():
		return
	if key == TANK:
		_pin_biggest(game, cell, found)
		return
	if found.size() < 2:
		return
	for entry in found:
		entry["hp"] = int(game.troops[int(entry.index)].get("hp", 0))
	found.sort_custom(func(a, b):
		if int(a.hp) != int(b.hp):
			return int(a.hp) < int(b.hp)
		return float(a.distance) < float(b.distance))


## MAIS VIDA TOTAL: a torre TRAVA no alvo e só larga quando aparece um com a
## barra cheia MAIOR — e ela só reconfere de `aim_recheck_seconds` em
## `aim_recheck_seconds` (0,6s), nunca a cada tiro e muito menos por quadro
## ([[feedback_checagem_a_cada_meio_segundo]]). Entre duas conferidas o alvo
## travado só vai pra frente da fila; ninguém é reordenado à toa.
static func _pin_biggest(game: Node2D, cell: Vector2i, found: Array[Dictionary]) -> void:
	var lock: Dictionary = game.tower_aim_locks.get(cell, {})
	var now: float = game.animation_clock
	# O alvo travado ainda está aqui? Identidade por REFERÊNCIA (is_same): sem
	# net_id fora do online, a própria Dictionary da tropa é a identidade.
	var pinned := -1
	var locked_ref: Variant = lock.get("ref")
	if locked_ref != null:
		for i in found.size():
			if is_same(game.troops[int(found[i].index)], locked_ref):
				pinned = i
				break
	var due: bool = pinned < 0 or now - float(lock.get("at", -999.0)) >= BASELINE.aim_recheck_seconds
	if due:
		var best := -1
		var best_total := -1
		for i in found.size():
			var total: int = game.troop_system._troop_max_hp(game.troops[int(found[i].index)])
			if total > best_total:
				best_total = total
				best = i
		# Perdeu o alvo (morreu/saiu do alcance) = pega o maior. Ainda com
		# alvo = só troca por alguém ESTRITAMENTE maior.
		if best >= 0 and (pinned < 0 or best_total > int(lock.get("total", -1))):
			pinned = best
			lock = {"ref": game.troops[int(found[best].index)], "total": best_total}
		lock["at"] = now
		game.tower_aim_locks[cell] = lock
	if pinned > 0:
		var head: Dictionary = found[pinned]
		found.remove_at(pinned)
		found.insert(0, head)


## Mesma ordem, para os caminhos que montam lista de TROPAS em vez de
## {index, distance} (o caixão do vampiro, a rajada de esqueletos). `origin` é
## de onde sai o tiro — é dele que vem o desempate por distância.
static func sort_troops(game: Node2D, cell: Vector2i, troops: Array[Dictionary], origin: Vector2) -> void:
	var key := of(game, cell)
	if troops.size() < 2:
		return
	var want_high := key == TANK
	if key == NEAR:
		troops.sort_custom(func(a, b):
			return origin.distance_to(game.troop_system._troop_world_position(a)) \
				< origin.distance_to(game.troop_system._troop_world_position(b)))
		return
	# MAIS VIDA TOTAL mede a barra CHEIA; MENOS VIDA mede a atual — é a que
	# diz quem morre com o próximo tiro.
	troops.sort_custom(func(a, b):
		# Tipo ESCRITO: `game` é Node2D solto, então a chamada volta Variant e o
		# `:=` não consegue inferir o ternário.
		var hp_a: int = game.troop_system._troop_max_hp(a) if want_high else int(a.get("hp", 0))
		var hp_b: int = game.troop_system._troop_max_hp(b) if want_high else int(b.get("hp", 0))
		if hp_a != hp_b:
			return hp_a > hp_b if want_high else hp_a < hp_b
		return origin.distance_to(game.troop_system._troop_world_position(a)) \
			< origin.distance_to(game.troop_system._troop_world_position(b)))
