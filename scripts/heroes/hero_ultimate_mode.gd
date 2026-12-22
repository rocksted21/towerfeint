extends RefCounted
class_name HeroUltimateMode
## hero_ultimate_mode.gd — QUAL ENTRADA o herói faz quando o ultimate fecha a
## cena: a normal, ou uma das compradas em SKINS > ULTIMATE. Existe pra o
## HeroUltimateSystem fazer UMA pergunta em vez de conhecer cada item, e pra o
## próximo item de loja entrar aqui numa linha.
## ver docs/notas/heroes__hero_ultimate_mode.md#cabecalho

## A entrada de sempre: o herói vira uma PORRADA nível 4 e marcha.
const NORMAL := ""
## Ele atravessa sem brigar e toma a torre inimiga (hero_maestro.gd).
const MAESTRO := "maestro"
## Ele entra como ALCANCE do próprio exército (hero_gunner.gd).
const GUNNER := "atirador"
## Ele atravessa, rouba ouro no núcleo e volta com o baú (hero_looter.gd).
const LOOTER := "saque"


## O NOME QUE APARECE no card e no botão do dock. Vem do próprio catálogo da
## loja, pra a etiqueta ser a MESMA em todo lugar: o que o jogador comprou é o
## que ele lê na hora de usar, e é o que o adversário lê pra saber o que vem.
##
## O ultimate é público e vale 1 por partida — esconder qual deles é não cria
## blefe nenhum, só tira a chance do outro reagir (pedido do usuário
## 2026-09-21).
## ver docs/notas/heroes__hero_ultimate_mode.md#label
static func label(team: String, fallback: String) -> String:
	var mode := for_team(team)
	var hero := str(MatchConfig.player_hero if team == "blue" else MatchConfig.ai_hero)
	var index: int = int(MatchConfig.player_ultimate_index if team == "blue" else MatchConfig.ai_ultimate_index)
	# PADRÃO já é o modo GUERREIRO. Não usar o nome legado do golpe específico
	# do herói (GIRO DE GUERRA, CHUVA DE FOGO etc.) no botão nem no card.
	var label_id := UltimateSkinCatalog.DEFAULT_ID if mode == NORMAL else mode
	var data: Dictionary = UltimateSkinCatalog.data(hero, index, label_id)
	var name := str(data.get("label", ""))
	return name if name != "" else fallback


## O modo deste time. Um item por vez: o slot de ultimate é um só, então a
## variante explicitamente equipada em BUILDS manda. As chaves de obra ficam
## como fallback para testar um modo quando o jogador está em PADRÃO — elas não
## podem mascarar uma escolha feita na própria tela de loadout.
static func for_team(team: String) -> String:
	if team == "blue":
		var hero := str(MatchConfig.player_hero)
		var index: int = int(MatchConfig.player_ultimate_index)
		var equipped: String = Progression.selected_cosmetic(UltimateSkinCatalog.kind(index), hero)
		if equipped in [MAESTRO, GUNNER, LOOTER]:
			return equipped
	if HeroMaestro.selected(team):
		return MAESTRO
	if HeroGunner.selected(team):
		return GUNNER
	if HeroLooter.selected(team):
		return LOOTER
	return NORMAL
