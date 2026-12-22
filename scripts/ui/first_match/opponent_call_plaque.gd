extends CombatCallPlaque
class_name OpponentCallPlaque
## opponent_call_plaque.gd — a PLACA DO LADO DO VETERANO na partida de ensino
## (2026-09-09). Herda a placa do novato inteira (moldura, respiração, desvio do
## menu, contorno do texto, clamp de borda) e troca SÓ o texto e a cor — o
## pedido do usuário era "placas no MESMO estilo das do novato".
##
## Por que herdar e não copiar: o `const TUNING` do BuildCallPlaque (o LAYOUT:
## tamanhos, folgas, cronômetro) não pode ser redefinido numa subclasse em
## GDScript, e é bom que não possa — é ele que garante que as duas telas leiam
## igual. Os TEXTOS ficam num Resource à parte (FOE), editável no Inspector.
## ver docs/notas/ui__first_match__opponent_coach.md#placa

const FOE: OpponentCoachTuning = preload("res://tuning/opponent_coach_tuning.tres")
const VisualThemeFoe = preload("res://scripts/data/visual_theme.gd")


func _stage_headline(stage: String) -> String:
	match stage:
		"learning":
			return FOE.learning_headline
		"build":
			return FOE.build_headline
		"watch":
			return FOE.watch_headline
		"gold":
			return FOE.gold_headline
		"evolve":
			return FOE.evolve_headline
		"interrupt":
			return FOE.interrupt_headline
		"feint":
			return FOE.feint_headline
		"bite":
			return FOE.bite_headline
		"bitten":
			return FOE.bitten_headline
		"finale":
			return FOE.finale_headline
		"over":
			return FOE.over_headline
	return ""


func _stage_lines(stage: String) -> PackedStringArray:
	var raw: PackedStringArray
	match stage:
		"learning":
			raw = _foe_lines(FOE.learning_lines)
		"build":
			raw = _foe_lines(FOE.build_lines)
		"watch":
			raw = _foe_lines(FOE.watch_lines)
		"gold":
			raw = _foe_lines(FOE.gold_lines)
		"evolve":
			raw = _foe_lines(FOE.evolve_lines)
		"interrupt":
			raw = _foe_lines(FOE.interrupt_lines)
		"feint":
			raw = _foe_lines(FOE.feint_lines)
		"bite":
			raw = _foe_lines(FOE.bite_lines)
		"bitten":
			raw = _foe_lines(FOE.bitten_lines)
		"finale":
			raw = _foe_lines(FOE.finale_lines)
		"over":
			raw = _foe_lines(FOE.over_lines)
		_:
			return PackedStringArray()
	var kept := PackedStringArray()
	for entry in raw:
		if str(entry) != "":
			kept.append(str(entry))
	return kept


func _foe_lines(value: Variant) -> PackedStringArray:
	return value as PackedStringArray if value is PackedStringArray else PackedStringArray()


## A COR segue a MESMA regra do lado do novato: azul/vermelho de quem a placa
## está falando. Quase toda etapa aqui fala DO NOVATO (é ele que está
## aprendendo), então sai na cor dele; as duas que falam do próprio veterano
## (morder o blefe, e o sinal verde do fim) saem na cor dele.
func _stage_color(stage: String, game) -> Color:
	var mine: bool = stage in ["bite", "bitten", "over"]
	var team: String = game._local_build_team() if mine else _foe_of(game)
	return VisualThemeFoe.RED if team == "red" else VisualThemeFoe.BLUE


## Todas no meio da tela — o veterano não tem filminho nem dock aceso disputando
## espaço, então uma altura só resolve.
func _stage_y(_stage: String) -> float:
	return FOE.plaque_y


## O `{n}` do veterano é UM só: o turno em que a aula acaba, na primeira placa
## (os números da aula — renda, custo do upgrade — são do cofre DELE, não do
## meu, e não aparecem deste lado).
func _live_number(stage: String, _game) -> int:
	match stage:
		"learning":
			return FOE.solo_until_beat
		"over":
			return FOE.veteran_prize
	return 0
