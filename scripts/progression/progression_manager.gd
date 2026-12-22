extends Node
## progression_manager.gd — autoload `Progression` (ver project.godot
## [autoload] e scenes/progression/ProgressionManager.tscn).
## ver docs/notas/progression__progression_manager.md#cabecalho

## Sem `class_name` no arquivo de dados (ver o cabeçalho de
## progression_catalog.gd) — preload é o jeito de alcançar TOWER_VARIANTS.
const TowerStats := preload("res://scripts/data/tower_stats.gd")
const TowerSkinCatalog := preload("res://scripts/data/tower_skin_catalog.gd")
const CrystalShopScript := preload("res://scripts/shop/crystal_shop.gd")
const OffersScript := preload("res://scripts/progression/offers.gd")

## Disparado quando algo destrava. Ninguém é obrigado a ouvir — a tela de fim
## de partida prefere perguntar `pending_unlocks()` (que também pega o que
## destravou no meio da partida, antes dela nascer).
signal unlocked(unlock_id: String)
## Disparado quando o nível de conta sobe.
signal level_up(new_level: int)
signal tower_skin_changed(slot: String, skin_id: String)
## Cosmético de herói/núcleo/ultimate comprado ou equipado (ver cosmetics).
signal cosmetic_changed(kind: String, hero_id: String, id: String)

@export var tuning: ProgressionTuning

var store: ProgressionStore
## Herói / núcleo / ultimate da janela SKINS — ver scripts/progression/cosmetics.gd.
var cosmetics: ProgressionCosmetics
var cloud: ProgressionCloud
## Compra de cristais por dinheiro de verdade (Play) — ver scripts/shop/crystal_shop.gd.
var shop = null
## Pacote de herói e oferta do dia da LOJA — ver scripts/progression/offers.gd.
var offers = null

func _ready() -> void:
	if tuning == null:
		# Cena montada errada / .tres apagado: cai num tuning padrão em vez de
		# quebrar toda tela que pergunta se algo está travado.
		push_warning("Progression: sem ProgressionTuning atribuído — usando os padrões do script.")
		tuning = ProgressionTuning.new()
	store = ProgressionStore.new()
	store.load_from_disk()
	cosmetics = ProgressionCosmetics.new(store)
	offers = OffersScript.new(store, cosmetics)
	# O progresso segue a conta (e-mail/Google) — ver progression_cloud.gd.
	cloud = ProgressionCloud.new(store)
	add_child(cloud)
	shop = CrystalShopScript.new()
	shop.name = "CrystalShop"
	add_child(shop)
	# Os DOIS jeitos de a flag de teste chegar: depois do `--` na linha de
	# comando (get_cmdline_user_args) e como argumento solto, que é como o
	# editor passa o que se digita em Depurar → Personalizar Instâncias.
	if OS.is_debug_build() and (OS.get_cmdline_user_args().has("--novato")
			or OS.get_cmdline_args().has("--novato")):
		force_new_player = true
		print("[progressao] --novato: esta instância joga como conta nova.")

## ═══════════════════════════ NÍVEL DE CONTA ═══════════════════════════ O XP é…
## ver docs/notas/progression__progression_manager.md#account-level
func account_level() -> int:
	var level := 1
	var left := store.xp
	# Teto de segurança: curva mal configurada (custo 0) não pode virar loop
	# infinito na primeira tela que perguntar o nível.
	while level < 999:
		var cost := tuning.xp_cost_of_level(level)
		if left < cost:
			break
		left -= cost
		level += 1
	return level

## XP já feito DENTRO do nível atual e o quanto ele custa — a barra do codex e
## a do fim de partida leem estes dois.
func level_progress() -> Dictionary:
	var level := 1
	var left := store.xp
	while level < 999:
		var cost := tuning.xp_cost_of_level(level)
		if left < cost:
			return {"level": level, "have": left, "need": cost}
		left -= cost
		level += 1
	return {"level": level, "have": 0, "need": tuning.xp_cost_of_level(level)}

func total_xp() -> int:
	return store.xp

func matches_played() -> int:
	return store.matches_played


## NUNCA TERMINOU UMA PARTIDA — o novato de verdade (2026-09-12). É esta a
## pergunta que liga a guia da primeira partida, no lugar do atalho de Opções →
## DEBUG: quem baixa o jogo e abre pela primeira vez não tem botão nenhum pra
## apertar, nem sabe que existe (ver hero_select._start_selected_match e
## scripts/ui/lobby/teaching_room.gd).
##
## O contador sobe no fim de TODA partida, online inclusive
## (record_match_end / _counts_this_match) — se algum dia
## `count_online_matches` for desligado, quem só joga online ficaria "novato"
## pra sempre e a guia voltaria toda partida.
func first_timer() -> bool:
	# A pílula TESTE: JOGAR COMO CONTA NOVA (tela de herói, só em build de
	# depuração — ver scripts/ui/dev/new_player_switch.gd) vale aqui também: é
	# assim que se testa a primeira vez sem apagar o save. Mesmo tratamento que
	# matches_won() já dava.
	return _forced_new_player() or store.matches_played <= 0

func matches_won() -> int:
	# Zerado também no modo de teste (ver _forced_new_player): senão o codex
	# daquela janela mostraria "5 vitórias" ao lado de um cartão travado
	# pedindo 1, e a meta sairia como "5 / 1".
	return 0 if _forced_new_player() else store.matches_won

## ═════════════════════════ VARIANTES DE TORRE ═════════════════════════
## Posição da variante na fila do arquétipo. -1 = ela nasce liberada.
func _locked_index(slot: String, key: String) -> int:
	var keys := ProgressionCatalog.variant_keys(slot)
	var i := Array(keys).find(key)
	if i < 0:
		return -1
	var free_count := tuning.free_variants_per_archetype
	return -1 if i < free_count else i - free_count

func variant_unlocked(slot: String, key: String) -> bool:
	var locked_i := _locked_index(slot, key)
	if locked_i < 0:
		return true
	return store.builds_of(slot) >= tuning.builds_for_locked_variant(locked_i)

## {have, need, text} da meta desta variante. `need` 0 = já liberada.
func variant_goal(slot: String, key: String) -> Dictionary:
	var locked_i := _locked_index(slot, key)
	if locked_i < 0:
		return {"have": 0, "need": 0, "text": ""}
	var need := tuning.builds_for_locked_variant(locked_i)
	return {
		"have": mini(store.builds_of(slot), need),
		"need": need,
		"text": tuning.variant_goal_text(ProgressionCatalog.archetype_label(slot), need),
	}

## As variantes que a seção TORRES do loadout deve LISTAR: todas as liberadas, mais…
## ver docs/notas/progression__progression_manager.md#variant-loadout-entries
func variant_loadout_entries(slot: String) -> Array:
	var out: Array = []
	for key in ProgressionCatalog.variant_keys(slot):
		if variant_unlocked(slot, str(key)):
			out.append({"key": str(key), "unlocked": true})
		else:
			# A primeira travada entra como teaser e a varredura para: as
			# depois dela nem aparecem.
			out.append({"key": str(key), "unlocked": false})
			break
	return out

func builds_of(slot: String) -> int:
	return store.builds_of(slot)

## A variante que o jogador equipou naquele arquétipo PARA AQUELE HERÓI — a build dele.
## ver docs/notas/progression__progression_manager.md#selected-variant
func selected_variant(hero_id: String, slot: String) -> String:
	var keys := ProgressionCatalog.variant_keys(slot)
	if keys.is_empty():
		return ""
	var per_hero: Dictionary = store.chosen_variants.get(hero_id, {})
	var chosen := str(per_hero.get(slot, store.legacy_variants.get(slot, "")))
	if chosen != "" and Array(keys).has(chosen) and variant_unlocked(slot, chosen):
		return chosen
	return str(keys[0])

func set_selected_variant(hero_id: String, slot: String, key: String) -> void:
	if not variant_unlocked(slot, key):
		return
	# `get` devolveria uma CÓPIA se a entrada não existisse, e escrever nela não
	# chegaria no save. Cria a do herói explicitamente na primeira vez.
	if not store.chosen_variants.has(hero_id):
		store.chosen_variants[hero_id] = {}
	store.chosen_variants[hero_id][slot] = key
	store.save_to_disk()

## O loadout inteiro de torres daquele herói, {arquétipo: variante}, pronto pra ir pra…
## ver docs/notas/progression__progression_manager.md#selected-variants
func selected_variants(hero_id: String) -> Dictionary:
	var out := {}
	for slot in ProgressionCatalog.archetype_slots():
		out[str(slot)] = selected_variant(hero_id, str(slot))
	return out

## ═════════════════════════════ SKINS DE TORRE ═════════════════════════════
## Cosméticos não passam por TowerStats: são uma escolha visual separada da
## variante de gameplay. A moeda e a posse ficam prontas para serem trocadas
## por uma economia remota quando o jogo ganhar backend.
func tower_skin_shards() -> int:
	return store.tower_skin_shards

## A MESMA moeda pra toda a janela SKINS (torre, herói, núcleo, ultimate).
func crystals() -> int:
	return store.tower_skin_shards

## Cristais que vieram de FORA de uma partida — hoje só o prêmio de temporada
## da ranqueada (ver scripts/ranking/season.gd).
func grant_crystals(amount: int) -> void:
	if amount <= 0:
		return
	store.tower_skin_shards += amount
	store.save_to_disk()

## Cristais COMPRADOS na Play: entram UMA vez por token (a loja repete a chamada
## até o Google confirmar o consumo). true = entrou agora.
## ver docs/notas/shop__crystal_shop.md#credito
func credit_purchase(token: String, crystals: int) -> bool:
	if token.is_empty() or crystals <= 0 or store.crystal_purchases.has(token):
		return false
	store.crystal_purchases[token] = crystals
	store.tower_skin_shards += crystals
	store.save_to_disk()
	return true

## LOJA: posse e compra de pacote/oferta (ver scripts/progression/offers.gd).
## Compra = cobra, entrega e EQUIPA num toque, igual à janela SKINS.
func offer_owned(item: Dictionary) -> bool:
	return offers.owned(item)

func offer_marked(marker: String) -> bool:
	return offers.marked(marker)

func buy_offer(items: Array, price: int, marker: String = "") -> bool:
	if not offers.buy(items, price, marker):
		return false
	for item in items:
		var kind := str(item.get("kind", ""))
		if kind == "torre":
			set_selected_tower_skin(str(item.get("hero", "")), str(item.get("slot", "")), str(item.get("id", "")))
		elif kind == "heroi" or kind == "nucleo":
			set_selected_cosmetic(kind, str(item.get("hero", "")), str(item.get("id", "")))
	return true

## Repasses dos cosméticos genéricos (ver ProgressionCosmetics). `kind` é
## "heroi", "nucleo" ou "ultimate"; a torre continua nos métodos acima.
func cosmetic_owned(kind: String, hero_id: String, id: String) -> bool:
	return cosmetics.owned(kind, hero_id, id)

func selected_cosmetic(kind: String, hero_id: String) -> String:
	return cosmetics.selected(kind, hero_id)

func set_selected_cosmetic(kind: String, hero_id: String, id: String) -> bool:
	if not cosmetics.set_selected(kind, hero_id, id):
		return false
	cosmetic_changed.emit(kind, hero_id, id)
	return true

func buy_cosmetic(kind: String, hero_id: String, id: String, price: int) -> bool:
	if not cosmetics.buy(kind, hero_id, id, price):
		return false
	cosmetic_changed.emit(kind, hero_id, id)
	return true

func tower_skin_owned(hero_id: String, slot: String, skin_id: String) -> bool:
	if skin_id == "padrao":
		return true
	return bool(store.owned_tower_skins.get(TowerSkinCatalog.skin_key(hero_id, slot, skin_id), false))

func selected_tower_skin(hero_id: String, slot: String) -> String:
	var chosen := str(store.chosen_tower_skins.get("%s:%s" % [hero_id, slot], "padrao"))
	return chosen if tower_skin_owned(hero_id, slot, chosen) else "padrao"

func set_selected_tower_skin(hero_id: String, slot: String, skin_id: String) -> bool:
	if not tower_skin_owned(hero_id, slot, skin_id):
		return false
	store.chosen_tower_skins["%s:%s" % [hero_id, slot]] = skin_id
	store.save_to_disk()
	tower_skin_changed.emit(slot, skin_id)
	return true

func selected_tower_skins(hero_id: String) -> Dictionary:
	var out := {}
	for slot in TowerSkinCatalog.slots():
		out[str(slot)] = selected_tower_skin(hero_id, str(slot))
	return out

func buy_tower_skin(hero_id: String, slot: String, skin_id: String) -> bool:
	if tower_skin_owned(hero_id, slot, skin_id):
		return true
	var price := TowerSkinCatalog.price(hero_id, slot, skin_id)
	if price <= 0 or store.tower_skin_shards < price:
		return false
	store.tower_skin_shards -= price
	store.owned_tower_skins[TowerSkinCatalog.skin_key(hero_id, slot, skin_id)] = true
	store.save_to_disk()
	tower_skin_changed.emit(slot, skin_id)
	return true

## ═══════════════════════════ MIRA PADRÃO DAS TORRES ═══════════════════════════
## A ordem de mira (ver TowerAim) que uma torre deste arquétipo NASCE com,
## escolhida na aba TORRES do loadout. De CONTA, não por herói — a build de…
## ver docs/notas/progression__progression_manager.md#tower-aim-default
func tower_aim_default(slot: String) -> String:
	return TowerAim._key(str(store.chosen_tower_aims.get(slot, TowerAim.NEAR)))

func set_tower_aim_default(slot: String, key: String) -> void:
	var norm := TowerAim._key(key)
	if norm == TowerAim.NEAR:
		store.chosen_tower_aims.erase(slot)  # PERTO é ausência, igual ao resto do save
	else:
		store.chosen_tower_aims[slot] = norm
	store.save_to_disk()

## ═══════════════════════════════ ULTIMATES ═══════════════════════════════
## Índice 0 é sempre livre; 1 em diante custa vitórias com aquele herói.
func ultimate_unlocked(hero_id: String, index: int) -> bool:
	if index <= 0:
		return true
	return store.wins_of(hero_id) >= tuning.wins_for_extra_ultimate(index - 1)

func ultimate_goal(hero_id: String, index: int) -> Dictionary:
	if index <= 0:
		return {"have": 0, "need": 0, "text": ""}
	var need := tuning.wins_for_extra_ultimate(index - 1)
	return {
		"have": mini(store.wins_of(hero_id), need),
		"need": need,
		"text": tuning.ultimate_goal_text(ProgressionCatalog.hero_label(hero_id), need),
	}

func wins_of(hero_id: String) -> int:
	return store.wins_of(hero_id)

## Qual ultimate daquele herói vai pra partida.
## ver docs/notas/progression__progression_manager.md#selected-ultimate-index
func selected_ultimate_index(hero_id: String) -> int:
	var index := int(store.chosen_ultimates.get(hero_id, 0))
	var total: int = ProgressionCatalog.ultimate_entries(hero_id).size()
	if index < 0 or index >= total or not ultimate_unlocked(hero_id, index):
		return 0
	return index

func set_selected_ultimate_index(hero_id: String, index: int) -> void:
	if not ultimate_unlocked(hero_id, index):
		return
	store.chosen_ultimates[hero_id] = index
	store.save_to_disk()

## ═══════════════════════════════ HINOS ═══════════════════════════════
## Mesma moeda do ultimate (vitórias com aquele herói) — ver cabeçalho de
## HeroAnthems.LOADOUT. Índice 0 (o hino padrão) é sempre livre.
func anthem_unlocked(hero_id: String, index: int) -> bool:
	if index <= 0:
		return true
	return store.wins_of(hero_id) >= tuning.wins_for_extra_anthem(index - 1)

func anthem_goal(hero_id: String, index: int) -> Dictionary:
	if index <= 0:
		return {"have": 0, "need": 0, "text": ""}
	var need := tuning.wins_for_extra_anthem(index - 1)
	return {
		"have": mini(store.wins_of(hero_id), need),
		"need": need,
		"text": tuning.anthem_goal_text(ProgressionCatalog.hero_label(hero_id), need),
	}

## Qual variante de hino daquele herói vai pra partida. Mesma regra de
## segurança do ultimate: índice inválido ou ainda travado cai no 0.
func selected_anthem_index(hero_id: String) -> int:
	var index := int(store.chosen_anthems.get(hero_id, 0))
	var total: int = HeroAnthems.entries(hero_id).size()
	# NAVEGADOR: só o hino 1 vai no pacote web (ver web_podar.py). A escolha
	# salva continua guardada — volta a valer no app.
	if OS.has_feature("web"):
		return 0
	if index < 0 or index >= total or not anthem_unlocked(hero_id, index):
		return 0
	return index

func set_selected_anthem_index(hero_id: String, index: int) -> void:
	if not anthem_unlocked(hero_id, index):
		return
	store.chosen_anthems[hero_id] = index
	store.save_to_disk()

## ═══════════════════ MÚSICA DO ULTIMATE ═══════════════════
## O jogador grava os hinos com a MESMA intro da faixa do ultimate (o downbeat
## cai no mesmo segundo — ver HeroUltimateSystem._entry_seconds), então trocar
## uma pela outra não desalinha a encenação. -1 = a faixa Ultimate de sempre.
## ver docs/notas/progression__progression_manager.md#ultimate-music-index
func ultimate_music_index(hero_id: String) -> int:
	var index := int(store.chosen_ultimate_music.get(hero_id, -1))
	if OS.has_feature("web") and index > 0:
		return -1  # hino 2+ não existe no pacote web
	if index < 0 or index >= HeroAnthems.entries(hero_id).size():
		return -1
	# Hino que destravou e voltou a travar não existe, mas um save mexido à mão
	# (ou uma curva reajustada) pode deixar um índice órfão aqui.
	return index if anthem_unlocked(hero_id, index) else -1

func set_ultimate_music_index(hero_id: String, index: int) -> void:
	if index >= 0 and not anthem_unlocked(hero_id, index):
		return
	store.chosen_ultimate_music[hero_id] = index
	store.save_to_disk()

## ═══════════════════════════════ EMOTES ═══════════════════════════════
func emote_unlock_level(emote_id: String) -> int:
	return int(tuning.emote_unlock_levels.get(emote_id, 1))

func emote_unlocked(emote_id: String) -> bool:
	return account_level() >= emote_unlock_level(emote_id)

func emote_goal(emote_id: String) -> Dictionary:
	var need := emote_unlock_level(emote_id)
	return {
		"have": mini(account_level(), need),
		"need": need,
		"text": tuning.emote_goal_text(need),
	}

## Os emotes que vão pro leque da partida.
## ver docs/notas/progression__progression_manager.md#equipped-emotes
func equipped_emotes() -> PackedStringArray:
	var slots := tuning.emote_slots
	var out := PackedStringArray()
	var source := store.equipped_emotes
	var never_chose := source.is_empty()
	if never_chose:
		source = EmoteCatalog.default_equipped()
	for id in source:
		if out.size() >= slots:
			break
		if not out.has(id) and emote_unlocked(str(id)) and not EmoteCatalog.by_id(str(id)).is_empty():
			out.append(str(id))
	if never_chose and out.size() < slots:
		for id in EmoteCatalog.ids():
			if out.size() >= slots:
				break
			if not out.has(id) and emote_unlocked(str(id)):
				out.append(str(id))
	return out

func set_equipped_emotes(ids: PackedStringArray) -> void:
	var clean := PackedStringArray()
	for id in ids:
		if clean.size() >= tuning.emote_slots:
			break
		if not clean.has(id) and emote_unlocked(str(id)):
			clean.append(str(id))
	store.equipped_emotes = clean
	store.save_to_disk()

func emote_slots() -> int:
	return tuning.emote_slots

## ═══════════════════════ EVENTO DA RUN (TURNO ZERO) ═══════════════════════ O…
## ver docs/notas/progression__progression_manager.md#force-new-player
var force_new_player := false

func _forced_new_player() -> bool:
	return force_new_player

func events_unlocked() -> bool:
	if _forced_new_player():
		return false
	var by_wins := tuning.event_unlock_wins > 0 and store.matches_won >= tuning.event_unlock_wins
	var by_level := tuning.event_unlock_level > 1 and account_level() >= tuning.event_unlock_level
	# As duas portas desligadas = evento liberado desde sempre (o jogo de antes
	# desta feature).
	var no_gate := tuning.event_unlock_wins <= 0 and tuning.event_unlock_level <= 1
	return no_gate or by_wins or by_level

## {have, need, text} da meta do evento — mesmo contrato de variant_goal e
## companhia, pro cartão do codex não precisar de caso especial. O progresso
## mostrado é o de VITÓRIAS (a porta principal); a de nível vive no texto.
func event_goal() -> Dictionary:
	if events_unlocked():
		return {"have": 0, "need": 0, "text": ""}
	var need: int = maxi(tuning.event_unlock_wins, 1)
	return {
		"have": mini(store.matches_won, need),
		"need": need,
		"text": tuning.event_goal_text(),
	}

## ═══════════════════════ HERÓI TRANCADO NA SELEÇÃO ═══════════════════════
## A regra (quem está trancado e por quanto) mora em
## scripts/progression/hero_unlocks.gd — aqui só o repasse com o número do save.
## Hoje: a LUMALI abre pra quem ENSINOU alguém no PRIMEIRA VEZ.
func hero_unlocked(hero_id: String) -> bool:
	return HeroUnlocks.unlocked(hero_id, store.taught_matches, tutorial_won())

func hero_goal(hero_id: String) -> Dictionary:
	return HeroUnlocks.goal(hero_id, store.taught_matches, tutorial_won())

## TUTORIAL VENCIDO (2026-09-23) — abre a LUMALI (HeroUnlocks.TUTORIAL_GATE).
## A pílula de CONTA NOVA finge que ainda não venceu.
func tutorial_won() -> bool:
	return store.tutorial_won and not _forced_new_player()

## Chamada no fim de partida do tutorial, só na VITÓRIA (match_ui_game_over).
func note_tutorial_won() -> void:
	if store.tutorial_won:
		return
	store.tutorial_won = true
	store.save_to_disk()
	_announce_new_unlocks()

func taught_matches() -> int:
	return store.taught_matches

## Fim de uma partida em que ESTE aparelho era o veterano da aula (ver
## match_ui game over / TeachingRoom). Vale mesmo perdendo: o que se está
## pagando é o tempo de quem ensinou, não a vitória.
func note_taught_match() -> void:
	store.add_taught_match(1)
	store.save_to_disk()
	_announce_new_unlocks()

## ═══════════════════ ACEITAR NOVATO (preferência de conta) ═══════════════════ A…
## ver docs/notas/progression__progression_manager.md#accepts-beginners
func accepts_beginners() -> bool:
	return store.accept_beginners

func set_accepts_beginners(value: bool) -> void:
	store.accept_beginners = value
	store.save_to_disk()

## ═══════════════════════════════ REGISTRO ═══════════════════════════════ Chamado…
## ver docs/notas/progression__progression_manager.md#record-tower-built
func record_tower_built(team: String, slot: String, is_upgrade: bool) -> void:
	if not _counts_this_match() or team != "blue":
		return
	if is_upgrade and not tuning.count_upgrades_as_builds:
		return
	if not TowerStats.TOWER_VARIANTS.has(slot):
		return
	store.add_build(slot, 1)
	store.save_to_disk()
	_announce_new_unlocks()

## Chamado uma vez por partida, na tela de fim (ver MatchUI
## ._show_game_over_screen) — é o único funil por onde toda partida passa,
## seja fim por núcleo zerado ou por tempo esgotado.
func record_match_end(blue_won: bool, is_draw: bool) -> void:
	if not _counts_this_match():
		return
	var before := account_level()
	store.matches_played += 1
	store.tower_skin_shards += crystals_for_result(blue_won, is_draw)
	store.xp += tuning.xp_per_match
	if is_draw:
		store.xp += tuning.xp_draw_bonus
	elif blue_won:
		store.xp += tuning.xp_win_bonus
		store.matches_won += 1
		store.add_win(MatchConfig.player_hero)
	store.save_to_disk()
	_announce_new_unlocks()
	var after := account_level()
	if after > before:
		level_up.emit(after)

## XP que ESTA partida rendeu, pra tela de fim mostrar "+100 XP" sem
## recalcular a regra do lado dela.
func xp_for_result(blue_won: bool, is_draw: bool) -> int:
	if is_draw:
		return tuning.xp_per_match + tuning.xp_draw_bonus
	return tuning.xp_per_match + (tuning.xp_win_bonus if blue_won else 0)

## Cristais que ESTA partida rendeu (empate paga como derrota) — a tela de
## fim mostra "+N" com a mesma conta.
func crystals_for_result(blue_won: bool, is_draw: bool) -> int:
	return tuning.crystals_per_win if (blue_won and not is_draw) else tuning.crystals_per_loss

func counts_this_match() -> bool:
	return _counts_this_match()

func _counts_this_match() -> bool:
	match MatchConfig.mode:
		MatchConfig.Mode.ONLINE:
			return tuning.count_online_matches
		_:
			return true

## ═════════════════════════ AVISO DE DESBLOQUEIO ═════════════════════════ Tudo que…
## ver docs/notas/progression__progression_manager.md#all-unlocked-ids
func _all_unlocked_ids() -> PackedStringArray:
	var out := PackedStringArray()
	for slot in ProgressionCatalog.archetype_slots():
		for key in ProgressionCatalog.variant_keys(str(slot)):
			if _locked_index(str(slot), str(key)) >= 0 and variant_unlocked(str(slot), str(key)):
				out.append(ProgressionCatalog.variant_unlock_id(str(slot), str(key)))
	for hero_id in MatchConfig.HERO_IDS:
		var entries: Array = ProgressionCatalog.ultimate_entries(str(hero_id))
		for i in range(1, entries.size()):
			if ultimate_unlocked(str(hero_id), i):
				out.append(ProgressionCatalog.ultimate_unlock_id(str(hero_id), i))
	for emote_id in EmoteCatalog.ids():
		if emote_unlock_level(str(emote_id)) > 1 and emote_unlocked(str(emote_id)):
			out.append(ProgressionCatalog.emote_unlock_id(str(emote_id)))
	if events_unlocked() and not (tuning.event_unlock_wins <= 0 and tuning.event_unlock_level <= 1):
		out.append(ProgressionCatalog.event_unlock_id())
	for hero_id in MatchConfig.HERO_IDS:
		if HeroUnlocks.is_gated(str(hero_id)) and hero_unlocked(str(hero_id)):
			out.append(HeroUnlocks.unlock_id(str(hero_id)))
	for hero_id in MatchConfig.HERO_IDS:
		var anthem_total: int = HeroAnthems.entries(str(hero_id)).size()
		for i in range(1, anthem_total):
			if anthem_unlocked(str(hero_id), i):
				out.append(ProgressionCatalog.anthem_unlock_id(str(hero_id), i))
	return out

## Tudo que JÁ ESTÁ LIBERADO e um dia esteve travado — a lista que o selo
## "NOVO" da janela de BUILDS peneira (ver LoadoutNews). Público porque a
## regra de quem destrava mora aqui e não deve ser reescrita lá.
func unlocked_ids() -> PackedStringArray:
	return _all_unlocked_ids()

## ─── O SELO "NOVO" DA JANELA DE BUILDS (2026-09-10) ───
## Contador SEPARADO do "DESBLOQUEADO" da tela de fim de partida (ver
## mark_unlocks_seen): lá o jogador é avisado, aqui ele foi conferir. Quem
## peneira por categoria é LoadoutNews.
func is_new_in_builds(unlock_id: String) -> bool:
	return not store.has_seen_in_builds(unlock_id)

func mark_builds_seen(ids: PackedStringArray) -> void:
	if ids.is_empty():
		return
	for id in ids:
		store.mark_seen_in_builds(str(id))
	store.save_to_disk()

## O que destravou e o jogador ainda não viu. NÃO marca como visto — quem
## mostra chama `mark_unlocks_seen` depois de desenhar.
func pending_unlocks() -> PackedStringArray:
	var out := PackedStringArray()
	for id in _all_unlocked_ids():
		if not store.has_seen(str(id)):
			out.append(str(id))
	return out

func mark_unlocks_seen(ids: PackedStringArray) -> void:
	for id in ids:
		store.mark_seen(str(id))
	store.save_to_disk()

## Emite o sinal pro que acabou de destravar sem marcar como visto — o aviso
## de fim de partida continua sendo a fonte oficial. Serve pra quem quiser
## reagir na hora (um som, um brilho no botão do codex).
func _announce_new_unlocks() -> void:
	for id in pending_unlocks():
		unlocked.emit(str(id))

## Apaga o progresso inteiro. Não tem botão no jogo hoje — existe pra quando
## o usuário quiser conferir a curva do zero sem caçar o arquivo no
## user://.
## DESLOGAR: garante tudo na nuvem, sai da conta e limpa o aparelho (ver
## ProgressionCloud.logout_and_forget). false = sem internet, nada mudou.
func logout_and_forget() -> bool:
	return await cloud.logout_and_forget()

func reset_progress() -> void:
	store.reset()
	store.save_to_disk()
