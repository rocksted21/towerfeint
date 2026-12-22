extends RefCounted
class_name HeroGunner
## hero_gunner.gd — O ATIRADOR (2026-09-21), o segundo ultimate de LOJA. Ideia
## do usuário: *"fazer uma versão de alcance suporte em vez de melee"*.
##
## O ultimate normal põe o herói em campo como uma PORRADA nível 4: ele encara
## um inimigo por vez e vai cobrar no núcleo. O ATIRADOR troca o verbo: ele
## entra como o **ALCANCE** do próprio exército (o Caçador do Orc, o Diabrete
## do Infernal, a Catapulta do Slime…), no mesmo nível 4, e por isso herda
## TUDO que o jogo já sabe sobre atirador — mira, distância de parada, ficar
## atrás da linha (TroopEscort), o tiro e o projétil. Nenhuma regra nova de
## combate foi escrita aqui: só a troca do tipo.
##
## O QUE ELE PAGA: **não pontua no núcleo**. O ganho normal do ultimate é a
## chegada; este abre mão dela e vira suporte da virada inteira. E é de vidro
## (`hp_mult` < 1): quem alcançar ele leva a melhor, porque atirador não
## segura briga.
##
## Números em res://tuning/hero_gunner_tuning.tres.
## ver docs/notas/heroes__hero_gunner.md#cabecalho

## Carregado na primeira leitura, e não por `preload` — mesmo motivo do
## MAESTRO (ver hero_maestro.gd#tuning): .tres escrito à mão devolve um
## recurso sem propriedades enquanto o editor não registra a classe.
const TUNING_PATH := "res://tuning/hero_gunner_tuning.tres"
static var _tuning: HeroGunnerTuning = null

static func tuning() -> HeroGunnerTuning:
	if _tuning == null:
		_tuning = ResourceLoader.load(TUNING_PATH) as HeroGunnerTuning
		if _tuning == null:
			_tuning = HeroGunnerTuning.new()
	return _tuning

## Carimbo na tropa: "este herói entrou como atirador". Viaja no retrato.
const KEY := "hero_gunner"
## O id da skin de ultimate que liga isto (ver UltimateSkinCatalog).
const SKIN_ID := "atirador"


## Esta tropa é o herói atirador?
static func is_gunner(troop: Dictionary) -> bool:
	return bool(troop.get(KEY, false))


## O jogador deste time comprou e equipou o ATIRADOR?
## Mesmas ressalvas de online/IA do MAESTRO (ver heroes__hero_maestro.md#escolha).
static func selected(team: String) -> bool:
	if not tuning().enabled:
		return false
	if MatchDebug.gunner_always:
		return true
	if team != "blue":
		return false
	var hero := str(MatchConfig.player_hero)
	var index: int = int(MatchConfig.player_ultimate_index)
	return Progression.selected_cosmetic(UltimateSkinCatalog.kind(index), hero) == SKIN_ID


## O TIPO DE TROPA que ele veste: o ALCANCE do exército dele, em vez da
## PORRADA. É esta linha que faz o item inteiro existir — todo o resto do
## comportamento de atirador já estava escrito.
## ver docs/notas/heroes__hero_gunner.md#tipo
static func troop_type(game: Node2D, team: String) -> String:
	var roster: Dictionary = game.HERO_TROOP_ROSTER.get(team, {})
	return str(roster.get("alcance", roster.get("melee_base", "skeleton")))


## O POUSO: carimba, afina a vida, o passo e o projétil. Chamado por
## HeroLaneUnit.deploy com a tropa já montada.
## ver docs/notas/heroes__hero_gunner.md#apply
static func apply(troop: Dictionary) -> void:
	if not tuning().enabled:
		return
	troop[KEY] = true
	if not is_equal_approx(tuning().hp_mult, 1.0):
		troop["hp"] = maxi(roundi(float(troop.get("hp", 1)) * tuning().hp_mult), 1)
		troop["variant_hp_scale"] = float(troop.get("variant_hp_scale", 1.0)) * tuning().hp_mult
	troop["move_speed_scale"] = tuning().speed_mult
	var path := str(tuning().projectile_path)
	if path != "" and ResourceLoader.exists(path):
		# O mesmo canal que o Diabrete e o Slime já usam pra trocar de munição
		# (ver TroopRangedFire._resolve_pending_ranged_fires).
		troop["ranged_projectile_override"] = load(path) as PackedScene


## Ele anda atrás da linha como um atirador comum? Não, por padrão: ver
## HeroGunnerTuning.uses_escort. Lido por TroopEscort.active.
static func uses_escort() -> bool:
	return tuning().uses_escort


## Ele cobra no núcleo? Não: é o preço do item.
static func scores_on_core() -> bool:
	return tuning().scores_on_core
