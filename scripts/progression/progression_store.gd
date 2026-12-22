extends RefCounted
class_name ProgressionStore
## progression_store.gd — o DISCO da metaprogressão, e só isso: contadores
## crus dentro de um ConfigFile próprio (`user://progression.cfg`). Nenhuma
## regra de desbloqueio mora aqui — quem decide o que está travado é o
## autoload Progression (progression_manager.gd), lendo estes números contra
## o ProgressionTuning.
## ver docs/notas/progression__progression_store.md#cabecalho
const DEFAULT_PATH := "user://progression.cfg"

## Gravou no disco — a nuvem (progression_cloud.gd) ouve isto pra subir.
signal saved

const SECTION_TOWERS := "torres"
const SECTION_HEROES := "herois"
const SECTION_ACCOUNT := "conta"
const SECTION_LOADOUT := "loadout"
const SECTION_ECONOMY := "economia"
const SECTION_SEEN := "vistos"

var path: String

## Construções+evoluções por arquétipo de torre ("melee_base" -> 17).
var tower_builds := {}
## Vitórias por herói ("orc" -> 3).
var hero_wins := {}
## XP acumulado da conta (nunca zera; o nível é derivado dele).
var xp := 0
var matches_played := 0
var matches_won := 0
## Emotes levados pra partida, na ordem do leque (ver EmoteCatalog).
var equipped_emotes := PackedStringArray()
## Ultimate escolhido por herói ("orc" -> "giro_de_guerra"). Vazio = o 1º.
var chosen_ultimates := {}
## Variante de HINO escolhida por herói ("orc" -> 0). Vazio = a padrão (ver
## HeroAnthems.LOADOUT, índice 0 é sempre o "hino" liberado de cara).
var chosen_anthems := {}
## Música que toca no ULTIMATE daquele herói ("orc" -> 2). -1 (ou ausente) = a
## faixa Ultimate do MusicManager, a de sempre; 0+ = o índice do HINO que o
## jogador tiquetou (ver HeroAnthems.LOADOUT e AnthemLoadoutRow).
var chosen_ultimate_music := {}
## Variante de torre escolhida POR HERÓI e por arquétipo: {"orc": {"melee_base"…
## ver docs/notas/progression__progression_store.md#chosen-variants
var chosen_variants := {}
## O formato ANTIGO de `chosen_variants`, de quando a build era uma só pra todos os…
## ver docs/notas/progression__progression_store.md#legacy-variants
var legacy_variants := {}
## Mira PADRÃO por arquétipo ("melee_base" -> "tank") — com que ordem (ver
## TowerAim) a torre daquele slot NASCE. De CONTA, não por herói: a build de…
## ver docs/notas/progression__progression_store.md#chosen-tower-aims
var chosen_tower_aims := {}
## Este jogador topa entrar em partida com quem ainda está aprendendo (a partida roda…
## ver docs/notas/progression__progression_store.md#accept-beginners
var accept_beginners := true
## Quantas partidas este jogador ENSINOU: quantas vezes ele entrou como
## veterano numa sala de PRIMEIRA VEZ e ficou até o fim (ver
## Progression.note_taught_match). É a moeda que abre a Lumali.
var taught_matches := 0
## Venceu o TUTORIAL (botão da seleção de herói). Abre a LUMALI.
var tutorial_won := false
## Ids que o jogador já VIU na janela de BUILDS — é o que apaga o selo "NOVO"
## do cartão. Set SEPARADO de seen_unlocks de propósito: aquele é o anúncio da
## tela de fim de partida ("DESBLOQUEADO"), este é o "eu abri a gaveta e olhei".
var seen_in_builds := PackedStringArray()
## Ids de tudo que já foi ANUNCIADO ao jogador (ver Progression.pending_
## unlocks) — sem isto a tela de fim de partida repetiria o mesmo
## "DESBLOQUEADO" pra sempre.
var seen_unlocks := PackedStringArray()
## Moeda cosmética local da primeira versão da loja. O backend de pagamentos
## pode substituir esta fonte depois sem mudar a UI ou o catálogo.
var tower_skin_shards := 1200
## Chaves no formato "melee_base:canhao_de_ossos".
var owned_tower_skins := {}
## Skin equipada por herói e arquétipo: {"orc:melee_base": "padrao"}.
var chosen_tower_skins := {}
## Os OUTROS cosméticos da janela SKINS (herói, núcleo, ultimate — ver
## ProgressionCosmetics): posse por chave "tipo:herói:id" e escolha por
## "tipo:herói". Torre continua nos dois dicionários acima (já estava em
## campo quando isto nasceu, 2026-09-19).
var owned_cosmetics := {}
var chosen_cosmetics := {}
## Cristais COMPRADOS na Play: token da compra -> cristais. Cada token entra uma
## vez só, e a nuvem junta por token (ver ProgressionCloudMerge).
var crystal_purchases := {}
## Hora (unix) do último save — decide qual escolha vale ao juntar com a nuvem.
var saved_at := 0
## De qual conta (public_uid) é este save. "" = convidado / aparelho limpo.
## ver docs/notas/progression__progression_cloud.md#dono-do-save
var owner_uid := ""

func _init(config_path: String = DEFAULT_PATH) -> void:
	path = config_path

func load_from_disk() -> void:
	var config := ConfigFile.new()
	if config.load(path) != OK:
		return
	tower_builds = _int_map(config, SECTION_TOWERS)
	hero_wins = _int_map(config, SECTION_HEROES)
	xp = int(config.get_value(SECTION_ACCOUNT, "xp", 0))
	matches_played = int(config.get_value(SECTION_ACCOUNT, "partidas", 0))
	matches_won = int(config.get_value(SECTION_ACCOUNT, "vitorias", 0))
	taught_matches = int(config.get_value(SECTION_ACCOUNT, "ensinou", 0))
	tutorial_won = bool(config.get_value(SECTION_ACCOUNT, "tutorial_vencido", false))
	saved_at = int(config.get_value(SECTION_ACCOUNT, "salvo_em", 0))
	owner_uid = str(config.get_value(SECTION_ACCOUNT, "dono", ""))
	accept_beginners = bool(config.get_value(SECTION_ACCOUNT, "aceita_novatos", true))
	equipped_emotes = PackedStringArray(config.get_value(SECTION_LOADOUT, "emotes", PackedStringArray()))
	chosen_ultimates = config.get_value(SECTION_LOADOUT, "ultimates", {})
	chosen_anthems = config.get_value(SECTION_LOADOUT, "anthems", {})
	chosen_ultimate_music = config.get_value(SECTION_LOADOUT, "musica_ultimate", {})
	# "variantes" é a chave ANTIGA (build única, {arquétipo: variante}) e
	# "variantes_por_heroi" a nova. Chaves separadas de propósito: assim um save
	# velho continua legível e um save novo não confunde os dois formatos.
	legacy_variants = config.get_value(SECTION_LOADOUT, "variantes", {})
	chosen_variants = config.get_value(SECTION_LOADOUT, "variantes_por_heroi", {})
	chosen_tower_aims = config.get_value(SECTION_LOADOUT, "mira_torres", {})
	seen_unlocks = PackedStringArray(config.get_value(SECTION_SEEN, "ids", PackedStringArray()))
	seen_in_builds = PackedStringArray(config.get_value(SECTION_SEEN, "builds", PackedStringArray()))
	tower_skin_shards = int(config.get_value(SECTION_ECONOMY, "cristais_torre", 1200))
	owned_tower_skins = config.get_value(SECTION_ECONOMY, "skins_torre", {})
	chosen_tower_skins = config.get_value(SECTION_LOADOUT, "skins_torre_equipadas", {})
	owned_cosmetics = config.get_value(SECTION_ECONOMY, "cosmeticos", {})
	chosen_cosmetics = config.get_value(SECTION_LOADOUT, "cosmeticos_equipados", {})
	crystal_purchases = config.get_value(SECTION_ECONOMY, "compras_cristais", {})

## `touch_stamp` false = não carimba a hora (save do aparelho recém-limpo: a
## nuvem tem que vencer quando a conta entrar de novo).
func save_to_disk(touch_stamp: bool = true) -> void:
	var config := ConfigFile.new()
	# Carrega antes de gravar pra não apagar chave que uma versão futura do
	# jogo tenha escrito e esta ainda não conheça.
	config.load(path)
	for slot in tower_builds:
		config.set_value(SECTION_TOWERS, str(slot), int(tower_builds[slot]))
	for hero in hero_wins:
		config.set_value(SECTION_HEROES, str(hero), int(hero_wins[hero]))
	config.set_value(SECTION_ACCOUNT, "xp", xp)
	config.set_value(SECTION_ACCOUNT, "partidas", matches_played)
	config.set_value(SECTION_ACCOUNT, "vitorias", matches_won)
	config.set_value(SECTION_ACCOUNT, "ensinou", taught_matches)
	config.set_value(SECTION_ACCOUNT, "tutorial_vencido", tutorial_won)
	if touch_stamp:
		saved_at = int(Time.get_unix_time_from_system())
	config.set_value(SECTION_ACCOUNT, "salvo_em", saved_at)
	config.set_value(SECTION_ACCOUNT, "dono", owner_uid)
	config.set_value(SECTION_ACCOUNT, "aceita_novatos", accept_beginners)
	config.set_value(SECTION_LOADOUT, "emotes", equipped_emotes)
	config.set_value(SECTION_LOADOUT, "ultimates", chosen_ultimates)
	config.set_value(SECTION_LOADOUT, "anthems", chosen_anthems)
	config.set_value(SECTION_LOADOUT, "musica_ultimate", chosen_ultimate_music)
	config.set_value(SECTION_LOADOUT, "variantes_por_heroi", chosen_variants)
	config.set_value(SECTION_LOADOUT, "mira_torres", chosen_tower_aims)
	config.set_value(SECTION_LOADOUT, "skins_torre_equipadas", chosen_tower_skins)
	config.set_value(SECTION_ECONOMY, "cristais_torre", tower_skin_shards)
	config.set_value(SECTION_ECONOMY, "skins_torre", owned_tower_skins)
	config.set_value(SECTION_ECONOMY, "cosmeticos", owned_cosmetics)
	config.set_value(SECTION_LOADOUT, "cosmeticos_equipados", chosen_cosmetics)
	config.set_value(SECTION_ECONOMY, "compras_cristais", crystal_purchases)
	config.set_value(SECTION_SEEN, "ids", seen_unlocks)
	config.set_value(SECTION_SEEN, "builds", seen_in_builds)
	config.save(path)
	saved.emit()

func builds_of(slot: String) -> int:
	return int(tower_builds.get(slot, 0))

func add_build(slot: String, amount: int = 1) -> void:
	tower_builds[slot] = builds_of(slot) + amount

func wins_of(hero_id: String) -> int:
	return int(hero_wins.get(hero_id, 0))

func add_win(hero_id: String) -> void:
	hero_wins[hero_id] = wins_of(hero_id) + 1

func add_taught_match(amount: int = 1) -> void:
	taught_matches += amount

func has_seen(unlock_id: String) -> bool:
	return seen_unlocks.has(unlock_id)

func mark_seen(unlock_id: String) -> void:
	if not has_seen(unlock_id):
		seen_unlocks.append(unlock_id)

func has_seen_in_builds(unlock_id: String) -> bool:
	return seen_in_builds.has(unlock_id)

func mark_seen_in_builds(unlock_id: String) -> void:
	if not has_seen_in_builds(unlock_id):
		seen_in_builds.append(unlock_id)

## Zera tudo (botão de apagar progresso nas opções, se um dia entrar; e é o
## que os testes usam pra começar de um estado limpo).
func reset() -> void:
	tower_builds = {}
	hero_wins = {}
	xp = 0
	matches_played = 0
	matches_won = 0
	taught_matches = 0
	tutorial_won = false
	saved_at = 0
	owner_uid = ""
	accept_beginners = true
	equipped_emotes = PackedStringArray()
	chosen_ultimates = {}
	chosen_anthems = {}
	chosen_ultimate_music = {}
	chosen_variants = {}
	legacy_variants = {}
	chosen_tower_aims = {}
	tower_skin_shards = 1200
	owned_tower_skins = {}
	chosen_tower_skins = {}
	owned_cosmetics = {}
	chosen_cosmetics = {}
	crystal_purchases = {}
	seen_unlocks = PackedStringArray()
	seen_in_builds = PackedStringArray()

## ConfigFile devolve Variant; tudo daqui é contador inteiro, então converte
## uma vez na leitura em vez de espalhar int() por todo lado.
func _int_map(config: ConfigFile, section: String) -> Dictionary:
	var out := {}
	if not config.has_section(section):
		return out
	for key in config.get_section_keys(section):
		out[str(key)] = int(config.get_value(section, key, 0))
	return out
