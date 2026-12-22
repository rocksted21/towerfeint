extends RefCounted
class_name HeroSwingClock
## hero_swing_clock.gd — O RELÓGIO DE UM GOLPE: quantos quadros tem a folha de
## ataque do herói, QUAL deles é o do contato, e que quadro desenhar num dado
## instante do golpe. Só conta — não desenha, não causa dano, não sabe o que é
## ultimate.
## ver docs/notas/heroes__hero_swing_clock.md#cabecalho

const ImpactFrames := preload("res://scripts/data/impact_frames.gd")


## Quantos quadros tem a folha de ataque deste personagem.
static func frame_count(game: Node2D, character_type: String) -> int:
	return maxi(int(game.troop_system._animation_frame_count(character_type, "attack")), 1)


## Índice (base 0) do quadro em que a arma encosta — a MESMA conta que o renderer…
## ver docs/notas/heroes__hero_swing_clock.md#impact-index
static func impact_index(game: Node2D, character_type: String) -> int:
	var frames := frame_count(game, character_type)
	var alias: String = game.troop_system._troop_render_alias(character_type)
	var default_number: int = maxi(int(round(float(frames) * ImpactFrames.HERO_ATTACK_IMPACT_RATIO)), 1)
	var number := int(ImpactFrames.HERO_ATTACK_IMPACT_FRAMES.get(alias, default_number))
	return clampi(number - 1, 0, frames - 1)


## Segundos entre o COMEÇO do golpe e o contato. É o quanto o golpe precisa
## sair adiantado pra encostar na hora certa — no Gorlas, 6 quadros a 12 fps =
## meio segundo antes da batida da música.
static func impact_delay(game: Node2D, character_type: String, fps: float) -> float:
	return float(impact_index(game, character_type)) / maxf(fps, 0.1)


## Segundos do golpe INTEIRO (contato + recuperação), pro motor saber até
## quando segurar a pose de ataque.
static func swing_seconds(game: Node2D, character_type: String, fps: float) -> float:
	return float(frame_count(game, character_type)) / maxf(fps, 0.1)


## Que quadro desenhar `age` segundos depois do começo do golpe. Trava no
## último quadro em vez de voltar pro primeiro: o golpe é um gesto só, não um
## laço — quem repete é o motor, começando outro golpe.
static func pose_frame(game: Node2D, character_type: String, age: float, fps: float) -> int:
	if age < 0.0:
		return 0
	return clampi(int(age * maxf(fps, 0.1)), 0, frame_count(game, character_type) - 1)
