extends RefCounted
## PAINEL FIXO ligado = nada de plaquinha na cabeça (ver side_resources_hud.gd).
const SIDE_HUD_TUNING = preload("res://tuning/side_resources_hud_tuning.tres")
## hero_plate_metrics.gd — QUANTO ESPAÇO A PLACA DO HERÓI OCUPA (2026-09-07).
## ver docs/notas/heroes__hero_plate_metrics.md#cabecalho

const TUNING: HeroNameplateTuning = preload("res://tuning/hero_nameplate_tuning.tres")
const StatusPip = preload("res://scripts/heroes/hero_status_pip.gd")
const GoldLedger = preload("res://scripts/match/gold_ledger.gd")

## Recuo vertical do herói estacionado na fileira 7 (ver
## MatchRenderer._draw_hero): ele desce um pouco pra não encostar na arte da
## torre da zona sul. A placa segue a CABEÇA, então paga o mesmo recuo.
const HOME_DROP := 20.0
## _draw_hero desenha o herói centrado em pos + (0, -12).
const HERO_CENTER_Y := -12.0


## Centro do DESENHO do herói (não o centro da célula) parado em `cell`.
## ver docs/notas/heroes__hero_plate_metrics.md#hero-center-y
static func hero_center_y(game: Node2D, cell: Vector2i) -> float:
	var drop: float = HOME_DROP if cell.y >= game.HERO_HOME_BLUE.y else 0.0
	return game._cell_to_pos(cell).y + HERO_CENTER_Y + drop + HeroMotion.lift(game).y


## Altura que a linha de ouro/cargas ocupa embaixo do floreio, 0 quando ela não
## vai ser desenhada nesta placa.
static func reserved_pip_height(game: Node2D, team: String) -> float:
	if not shows_status_pip(game, team):
		return 0.0
	# A plaquinha (ver hero_status_pip._draw_plaque) cresce pros dois lados a
	# partir da caixa dos números — a folga de baixo separa ela da cabeça do
	# herói, então entra na conta.
	var plaque: float = TUNING.status_pip_plaque_pad_y * 2.0 if TUNING.status_pip_plaque_enabled else 0.0
	# A CAIXA não é a altura dos dígitos: o selo de carga é mais alto que eles e
	# o medidor de recarga desce mais um pouco. Pergunta pra MESMA função que o
	# desenho usa.
	var box: float = StatusPip.content_height(TUNING, shows_charges(game))
	return TUNING.status_pip_gap + box + plaque + TUNING.status_pip_lift


## Do TOPO da placa (a linha da palavra) até o topo da PLAQUINHA de ouro/cargas.
## É a fatia de cima que é só decoração — palavra, floreio e respiro — e a
## única que pode ser cortada pela borda da tela sem custo de informação.
static func plaque_top_offset() -> float:
	var off: float = float(maxi(1, roundi(TUNING.glyph_height))) + TUNING.flourish_gap + TUNING.status_pip_gap
	if TUNING.flourish_enabled:
		off += TUNING.flourish_thickness
	if TUNING.status_pip_plaque_enabled:
		off -= TUNING.status_pip_plaque_pad_y
	return off


## Linha do topo da PLAQUINHA a partir da linha da palavra (o `_head_top` da
## camada de placa). Sem plaquinha desenhada não há o que proteger: devolve a
## própria linha da palavra.
static func plaque_top(game: Node2D, team: String, head_top: float) -> float:
	if not shows_status_pip(game, team):
		return head_top - float(maxi(1, roundi(TUNING.glyph_height)))
	return head_top - float(maxi(1, roundi(TUNING.glyph_height))) + plaque_top_offset()


## Do CENTRO do sprite até o topo da PLAQUINHA — a altura que precisa MESMO caber na…
## ver docs/notas/heroes__hero_plate_metrics.md#info-reach
static func info_reach(game: Node2D, team: String, draw_height: float) -> float:
	return plate_reach(game, team, draw_height) - plaque_top_offset()


## Do CENTRO do sprite até o TOPO da placa (o alto da palavra), em pixels de
## mundo. É a altura que um herói reivindica acima de si mesmo.
static func plate_reach(game: Node2D, team: String, draw_height: float) -> float:
	# Não é "metade da altura do sprite": é metade MENOS a folga vazia que a
	# arte deixa acima da cabeça (ver TUNING.head_inset_ratio).
	var head: float = draw_height * (0.5 - TUNING.head_inset_ratio)
	var word: float = float(maxi(1, roundi(TUNING.glyph_height)))
	return head + TUNING.gap_above_head + reserved_pip_height(game, team) + word


## O AR que a placa carrega de enfeite e pode devolver quando o quadro aperta
## (ver RitualColumn.plate_pull): a subida de repouso mais o respiro acima da
## cabeça. Devolvido tudo, a placa fica COLADA no herói — nunca por cima dele.
static func plate_air() -> float:
	return maxf(TUNING.status_pip_lift + TUNING.gap_above_head, 0.0)


## Meia-largura da PLAQUINHA daquele herói, em pixels de mundo — o que ela ocupa de…
## ver docs/notas/heroes__hero_plate_metrics.md#plate-half-width
static func plate_half_width(game: Node2D, team: String) -> float:
	if not shows_status_pip(game, team):
		return 0.0
	var gold: int = game.blue_gold if team == "blue" else game.red_gold
	var core_hp: int = game.blue_core if team == "blue" else game.red_core
	var charge_max := 0
	if shows_charges(game):
		charge_max = game.interrupt_charges.tuning.max_charges
	var content: float = StatusPip.content_width(TUNING, "%d" % gold, "%d" % maxi(core_hp, 0), charge_max)
	var pad: float = TUNING.status_pip_plaque_pad_x if TUNING.status_pip_plaque_enabled else 0.0
	return content * 0.5 + pad


static func shows_charges(game: Node2D) -> bool:
	# HERÓI EM CAMPO: sem INTERROMPER, a plaquinha só mostra o ouro (ver hero_field.gd).
	if not TUNING.status_pip_charges_enabled or game.hero_field_on():
		return false
	var ammo: InterruptCharges = game.interrupt_charges
	return ammo != null and ammo.tuning.enabled and ammo.tuning.max_charges > 0


static func shows_status_pip(game: Node2D, team: String) -> bool:
	if not TUNING.status_pip_enabled or bool(SIDE_HUD_TUNING.enabled):
		return false
	# MUDOU DE ENDEREÇO (2026-09-08).
	# ver docs/notas/heroes__hero_plate_metrics.md#bloco-5
	if TUNING.strip_enabled or TUNING.status_pip_at_core:
		return false
	return not (TUNING.status_pip_enemy_only and team == game._local_build_team())


## ─────────── O QUE A PLAQUINHA MOSTRA (leitura, não desenho) ─────────── Três…
## ver docs/notas/heroes__hero_plate_metrics.md#bloco-6

## O OURO que o dono da placa pode GASTAR agora: o cofre menos o que a ordem selada…
## ver docs/notas/heroes__hero_plate_metrics.md#spendable-gold
static func spendable_gold(game: Node2D, team: String) -> int:
	var gold: int = game.blue_gold if team == "blue" else game.red_gold
	var reserved: int = GoldLedger.reserved_display(game, team)
	if reserved > 0 and gold >= reserved:
		gold -= reserved
	return gold


## As CARGAS DE INTERROMPER e o andamento da recarga, em viradas INTEIRAS: {charges…
## ver docs/notas/heroes__hero_plate_metrics.md#charge-state
static func charge_state(game: Node2D, team: String) -> Dictionary:
	var out := {"charges": 0, "max": 0, "beats_done": 0, "beats_total": 0}
	var ammo: InterruptCharges = game.interrupt_charges
	if not TUNING.status_pip_charges_enabled or ammo == null or not ammo.tuning.enabled:
		return out
	out.max = ammo.tuning.max_charges
	out.charges = ammo.charges(team)
	var left: int = ammo.cooldown_left(team)
	out.beats_total = maxi(1, ammo.tuning.recharge_beats)
	out.beats_done = out.beats_total if left <= 0 else clampi(out.beats_total - left, 0, out.beats_total)
	# TEATRO DA AULA (cartão SUA CARGA): a régua enche sozinha em laço.
	if game.first_match_coach != null:
		out = game.first_match_coach.CoreLesson.charge_demo(game.first_match_coach, team, out)
	return out
