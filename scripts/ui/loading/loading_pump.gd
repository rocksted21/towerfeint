extends RefCounted
class_name LoadingPump
## loading_pump.gd — o PULSO das telas de loading: espera um quadro, mede o
## tempo no RELÓGIO DE PAREDE e adianta as barras do painel. As duas telas de
## load (boot e partida) usam o mesmo, pra nenhuma delas reescrever a conta.
##
## Parede e não delta de _process: a tela de loading da PARTIDA pode nascer com
## Engine.time_scale em 0, herdado de um congelamento dramático da partida que
## acabou de morrer — aí o delta seria zero e a barra nunca sairia do lugar.
## ver docs/notas/ui__loading__loading_pump.md#cabecalho

## Teto de segurança de QUALQUER espera. Cada tela tem os próprios timeouts;
## isto aqui só garante que nenhum caminho prende o jogador pra sempre.
const HARD_CAP_SECONDS := 90.0

var _tree: SceneTree
var _panel: LoadingPanel
var _last_ms := 0

func _init(tree: SceneTree, panel: LoadingPanel) -> void:
	_tree = tree
	_panel = panel
	_last_ms = Time.get_ticks_msec()

func frame() -> void:
	await _tree.process_frame
	var now := Time.get_ticks_msec()
	_panel.tick((now - _last_ms) / 1000.0)
	_last_ms = now

func frames(count: int) -> void:
	for _i in maxi(count, 1):
		await frame()

func seconds(duration: float) -> void:
	var deadline := Time.get_ticks_msec() + int(duration * 1000.0)
	while Time.get_ticks_msec() < deadline:
		await frame()

func until(condition: Callable) -> void:
	var deadline := Time.get_ticks_msec() + int(HARD_CAP_SECONDS * 1000.0)
	while not bool(condition.call()):
		if Time.get_ticks_msec() >= deadline:
			push_warning("[loading] espera estourou o teto de segurança")
			return
		await frame()
