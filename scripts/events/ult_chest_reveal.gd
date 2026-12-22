extends Node2D
class_name UltChestReveal
## ult_chest_reveal.gd — a REVELAÇÃO do baú surpresa (2026-09-23), em TELA (vive
## na CanvasLayer da HUD pra poder voar até o botão do ULTIMATE). Roda durante o
## time stop "chest" (ver UltChest._start_reveal) em relógio de parede:
##   1) caça-níquel acima do baú (mesmo gesto do Turno Zero: o baú é a máquina);
##   2) o prêmio crava, cresce e mostra a palavra;
##   3) voa em arco até ONDE O PRÊMIO MORA e estoura lá.
## Só desenha — quem entrega o prêmio é o host no fim do congelamento.
## ver docs/notas/events__ult_chest.md#revelacao

const GameLogo := preload("res://scripts/ui/kit/game_logo.gd")
const UIKit := preload("res://scripts/ui/kit/ui_kit.gd")
const ICON_PATHS := {
	"gold": "res://ui/icones/moeda.png",
	"wave": "res://ui/icones/tropas.png",
	"forca": "res://ui/icones/buff_dano.png",
	"velocidade": "res://ui/icones/buff_velocidade.png",
}
const ORDER := ["ult", "gold", "wave", "forca", "velocidade"]

var game: Node2D
var tuning: UltChestTuning
var team := ""
var prize := ""
var chest_cell := Vector2i(-1, -1)
var _icons := {}
var _started_ms := 0
var _die_at_ms := 0
## O "tlim" do prêmio cravando toca uma vez só, em cada aparelho (som local).
var _landed_sound := false


func setup(match_node: Node2D, chest_tuning: UltChestTuning, winner: String, prize_key: String, cell: Vector2i, ult_icon_path: String) -> void:
	game = match_node
	tuning = chest_tuning
	team = winner
	prize = prize_key
	chest_cell = cell
	for key in ICON_PATHS:
		_icons[key] = load(str(ICON_PATHS[key])) as Texture2D
	_icons["ult"] = load(ult_icon_path) as Texture2D if ResourceLoader.exists(ult_icon_path) else null
	_started_ms = Time.get_ticks_msec()
	_die_at_ms = _started_ms + int((tuning.reveal_seconds + tuning.burst_seconds + 0.5) * 1000.0)
	z_index = 40


func _process(_delta: float) -> void:
	if Time.get_ticks_msec() >= _die_at_ms:
		queue_free()
		return
	if not _landed_sound and float(Time.get_ticks_msec() - _started_ms) / 1000.0 >= tuning.reel_seconds:
		_landed_sound = true
		AudioManager.play_ui_local("Moeda")
	queue_redraw()


func _draw() -> void:
	if game == null or tuning == null:
		return
	var t := float(Time.get_ticks_msec() - _started_ms) / 1000.0
	var reel_end: float = tuning.reel_seconds
	var land_end: float = reel_end + tuning.land_seconds
	var fly_end: float = maxf(tuning.reveal_seconds, land_end + 0.1)
	var anchor: Vector2 = _chest_screen() - Vector2(0.0, tuning.reel_lift_px)
	if t < reel_end:
		_draw_reel(anchor, t / reel_end)
	elif t < land_end:
		_draw_landed(anchor, (t - reel_end) / tuning.land_seconds)
	elif t < fly_end:
		var fly_k: float = (t - land_end) / (fly_end - land_end)
		# O TEXTO FICA enquanto o ícone voa (sumindo): mais tempo de leitura.
		_draw_caption(anchor, 1.0 - fly_k)
		_draw_flight(anchor, fly_k)
	else:
		_draw_burst(_destination(), (t - fly_end) / tuning.burst_seconds)


# ─────────────────────────── as três fases ───────────────────────────

## O rolo: ícones descendo por uma janela, desacelerando até cravar no prêmio.
func _draw_reel(center: Vector2, k: float) -> void:
	var s: float = tuning.reel_icon_px
	var box := Rect2(center - Vector2(s * 0.75, s * 0.75), Vector2(s * 1.5, s * 1.5))
	draw_rect(box.grow(4.0), Color(0.04, 0.03, 0.08, 0.92))
	draw_rect(box.grow(4.0), game.GOLD, false, 3.0)
	# Distância percorrida (em ícones) com freio no fim: termina num inteiro que
	# aponta pro prêmio.
	var target_index: int = ORDER.find(prize)
	var spins := 3 * ORDER.size() + target_index
	var travel: float = float(spins) * (1.0 - pow(1.0 - k, 3.0))
	var base := int(floor(travel))
	var frac: float = travel - float(base)
	for offset in [-1, 0, 1]:
		var key: String = ORDER[posmod(base + offset, ORDER.size())]
		var y: float = (float(offset) - frac) * s * 1.05
		if absf(y) > s * 1.1:
			continue
		var alpha: float = clampf(1.0 - absf(y) / (s * 1.1), 0.0, 1.0)
		_draw_icon(key, center + Vector2(0.0, y), s, alpha)


## Cravou: cresce com um quique e a palavra aparece embaixo.
func _draw_landed(center: Vector2, k: float) -> void:
	var pop: float = 1.0 + (tuning.land_scale - 1.0) * (1.0 - pow(1.0 - clampf(k * 3.0, 0.0, 1.0), 2.0))
	var s: float = tuning.reel_icon_px * pop
	var glow := Color(game.GOLD.r, game.GOLD.g, game.GOLD.b, 0.35 + 0.25 * sin(k * TAU * 2.0))
	draw_circle(center, s * 0.75, glow)
	_draw_icon(prize, center, s, 1.0)
	_draw_caption(center, clampf(k * 4.0, 0.0, 1.0))


## Voo em arco até o destino, encolhendo.
func _draw_flight(from: Vector2, k: float) -> void:
	var to := _destination()
	var e: float = k * k * (3.0 - 2.0 * k)
	var p: Vector2 = from.lerp(to, e) + Vector2(0.0, -tuning.flight_arc_px * sin(e * PI))
	var s: float = tuning.reel_icon_px * lerpf(tuning.land_scale, 0.6, e)
	_draw_icon(prize, p, s, 1.0)


## Chegou: anel dourado abrindo no destino.
func _draw_burst(at: Vector2, k: float) -> void:
	if k >= 1.0:
		return
	var r: float = lerpf(10.0, 70.0, k)
	draw_arc(at, r, 0.0, TAU, 40, Color(game.GOLD.r, game.GOLD.g, game.GOLD.b, 1.0 - k), 5.0, true)


# ─────────────────────────── peças ───────────────────────────

func _draw_icon(key: String, center: Vector2, size_px: float, alpha: float) -> void:
	var tex: Texture2D = _icons.get(key)
	if tex == null:
		draw_circle(center, size_px * 0.4, Color(game.GOLD.r, game.GOLD.g, game.GOLD.b, alpha))
		return
	var rect := Rect2(center - Vector2(size_px, size_px) * 0.5, Vector2(size_px, size_px))
	draw_texture_rect(tex, rect, false, Color(1, 1, 1, alpha))


## O ANÚNCIO em texto, embaixo do ícone parado: quem ganhou + o quê, numa
## placa escura (o véu P&B está por trás). `alpha` entra e sai com as fases.
func _draw_caption(icon_center: Vector2, alpha: float) -> void:
	if alpha <= 0.0:
		return
	var font: Font = GameLogo.pixel_font()
	var local: bool = team == game._local_build_team()
	var who := UIKit.fold_accents(tuning.reveal_you_text if local else tuning.reveal_rival_text)
	var what := UIKit.fold_accents(word_for(tuning, prize))
	var team_color: Color = (game.BLUE if team == "blue" else game.RED).lerp(Color.WHITE, 0.3)
	var width := 620.0
	# ACIMA do ícone: embaixo ficam o baú e o herói dançando.
	var box_h: float = float(tuning.reveal_who_size + tuning.word_size) + 34.0
	var top: float = maxf(8.0, icon_center.y - tuning.reel_icon_px * tuning.land_scale * 0.5 - 12.0 - box_h)
	var box := Rect2(Vector2(icon_center.x - width * 0.5, top), Vector2(width, box_h))
	draw_rect(box, Color(0.04, 0.03, 0.08, 0.9 * alpha))
	draw_rect(box, Color(game.GOLD.r, game.GOLD.g, game.GOLD.b, alpha), false, 3.0)
	var y1: float = top + 10.0 + float(tuning.reveal_who_size)
	var y2: float = y1 + 10.0 + float(tuning.word_size)
	_line(font, who, Vector2(box.position.x, y1), width, tuning.reveal_who_size, team_color, alpha)
	_line(font, what, Vector2(box.position.x, y2), width, tuning.word_size, game.GOLD, alpha)


func _line(font: Font, text: String, pos: Vector2, width: float, size_px: int, color: Color, alpha: float) -> void:
	text = Lang.t(text)
	draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_CENTER, width, size_px, 8, Color(0, 0, 0, 0.95 * alpha))
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_CENTER, width, size_px, Color(color.r, color.g, color.b, alpha))


static func word_for(chest_tuning: UltChestTuning, key: String) -> String:
	match key:
		"ult": return chest_tuning.word_ult
		"gold": return chest_tuning.word_gold % chest_tuning.gold_amount if chest_tuning.word_gold.contains("%d") else chest_tuning.word_gold
		"wave": return chest_tuning.word_wave
		"forca": return chest_tuning.word_forca
		"velocidade": return chest_tuning.word_velocidade
	return key.to_upper()


func _chest_screen() -> Vector2:
	return _world_to_screen(game._cell_to_pos(chest_cell))


func _world_to_screen(world: Vector2) -> Vector2:
	return game.get_global_transform_with_canvas() * world


## ONDE O PRÊMIO MORA, em pixel de tela, lido a cada quadro (a câmera pode estar
## no zoom do véu): ULT no botão (meu) ou no herói (rival), OURO na placa, WAVE
## no núcleo, FORÇA/VELOCIDADE na fileira de buffs da dock daquele time.
func _destination() -> Vector2:
	var local: bool = team == game._local_build_team()
	match prize:
		"ult":
			# Sem dock (anel no tabuleiro) o botão está escondido: voa pro herói.
			if local and game.hero_skill_button != null and game.hero_skill_button.is_visible_in_tree():
				return game.hero_skill_button.get_global_rect().get_center()
			return _world_to_screen(HeroMotion.draw_pos(game, team))
		"gold":
			var anchor = game.hero_gold_anchor.get(team)
			if anchor is Vector2:
				return _world_to_screen(anchor)
			return _world_to_screen(HeroMotion.draw_pos(game, team))
		"wave":
			return _world_to_screen(load("res://scripts/rendering/core_dock_anchor.gd").core_world(game, team))
		"forca", "velocidade":
			var row := game.hud.get_node_or_null("%s/HeroBuffRow" % ("LeftDock" if local else "RightDock")) as Control
			if row != null:
				return row.get_global_rect().get_center()
	return _chest_screen()
