extends RefCounted
class_name RankedSeason
## season.gd — o CALENDÁRIO da ranqueada: 14 dias fechando no domingo, reset
## mole na virada e prêmio pelo PICO. Aqui só moram datas e contas; quem
## guarda os pontos e paga o prêmio é o autoload Ranking.
## ver docs/notas/ranking__season.md#cabecalho

const TUNING: SeasonTuning = preload("res://tuning/season_tuning.tres")

## Valor de "esta conta ainda não entrou em temporada nenhuma" no save.
const NONE := -1

static func enabled() -> bool:
	return TUNING.enabled

## A hora do SERVIDOR no fuso do aparelho, lida como se fosse UTC: fecha no
## domingo à meia-noite DELE, mas mexer no relógio não adianta nada.
## ver docs/notas/ranking__season.md#relogio-do-servidor
static func now_unix() -> int:
	return ServerClock.utc_now() + int(Time.get_time_zone_from_system().get("bias", 0)) * 60

static func epoch_unix() -> int:
	var texto := TUNING.epoch_date.strip_edges()
	if texto.is_empty():
		return 0
	return int(Time.get_unix_time_from_datetime_string(texto))

static func length_seconds() -> int:
	return maxi(1, TUNING.days) * 86400

## Índice da temporada de agora. 0 = a primeira, a que começa no epoch.
static func index_now() -> int:
	if not TUNING.enabled:
		return 0
	var passou := now_unix() - epoch_unix()
	if passou < 0:
		return 0
	return passou / length_seconds()

static func start_unix(index: int) -> int:
	return epoch_unix() + index * length_seconds()

static func end_unix(index: int) -> int:
	return start_unix(index + 1)

## Segundos até a virada.
static func seconds_left() -> int:
	if not TUNING.enabled:
		return 0
	return maxi(0, end_unix(index_now()) - now_unix())

## Dias INTEIROS que ainda faltam; 0 = acaba hoje.
static func days_left() -> int:
	return seconds_left() / 86400

## O nome que aparece na tela. A contagem é de 1, não de 0.
static func label(index: int = -1) -> String:
	var i := index_now() if index < 0 else index
	return "TEMPORADA %d" % (i + 1)

## A LINHA DA TEMPORADA, sempre visível: qual é e quanto falta. Nos últimos
## dias ela troca de texto e fica urgente (ver `urgent`).
## ver docs/notas/ranking__season.md#contagem
static func banner_text() -> String:
	if not TUNING.enabled:
		return ""
	if urgent():
		return countdown_text()
	return "%s   %d DIAS" % [label(), days_left()]

## Só o "quanto falta", pra tela que já mostra o nome da temporada em cima.
static func days_text() -> String:
	if not TUNING.enabled:
		return ""
	return countdown_text() if urgent() else "%d DIAS" % days_left()

## Está na reta final? A tela usa isto pra trocar a cor.
static func urgent() -> bool:
	return TUNING.enabled and TUNING.countdown_days > 0 and days_left() <= TUNING.countdown_days

## O aviso da reta final. Fora dela devolve vazio — quem quer a linha cheia
## usa `banner_text`. ver docs/notas/ranking__season.md#contagem
static func countdown_text() -> String:
	if not urgent():
		return ""
	var dias := days_left()
	if dias <= 0:
		return "ACABA HOJE"
	if dias == 1:
		return "ACABA AMANHA"
	return "ACABA EM %d DIAS" % dias

## Pontos com que a conta COMEÇA a temporada nova: o reset mole.
## ver docs/notas/ranking__season.md#reset-mole
static func points_after_reset(points: int, piso: int) -> int:
	return maxi(piso, points - TUNING.reset_drop)

## Cristais do prêmio pelo índice da faixa de PICO.
static func prize_for_tier(tier: int) -> int:
	var premios := TUNING.peak_prizes
	if premios.is_empty():
		return 0
	return int(premios[clampi(tier, 0, premios.size() - 1)])
