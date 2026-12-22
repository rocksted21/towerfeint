extends Node2D

## Efeito de "carga de energia" (estilo Hadouken do Ryu), em CPUParticles2D
## (compatível com renderer mobile/celular).
## As partículas NASCEM num círculo ao redor do centro e são puxadas PARA
## DENTRO (radial_accel negativo — nunca de dentro para fora). Conforme o
## tempo de carga passa, esse círculo de nascimento fica mais LARGO (o raio
## ver docs/notas/HadoukenCharge.md#cabecalho

@export var charge_duration: float = 1.5       ## tempo total de carga, em segundos
@export var start_radius: float = 18.0         ## raio do círculo no início da carga
@export var end_radius: float = 120.0          ## raio do círculo no fim da carga
@export var auto_start: bool = true

@onready var layers: Array[CPUParticles2D] = [$Particulas1, $Particulas2, $Particulas3]

var _charge_t: float = 0.0
var _charging: bool = false
var _layers_active: int = 0

func _ready() -> void:
	if auto_start:
		start_charge()

## Começa (ou reinicia) a carga do zero.
func start_charge() -> void:
	_charge_t = 0.0
	_charging = true
	_layers_active = 0
	for layer in layers:
		layer.emitting = false
	_apply_progress(0.0)

## Para a emissão (ex: quando o golpe é solto/cancelado).
func stop_charge() -> void:
	_charging = false
	for layer in layers:
		layer.emitting = false

func _process(delta: float) -> void:
	if not _charging:
		return
	_charge_t = min(_charge_t + delta, charge_duration)
	_apply_progress(_charge_t / charge_duration)

## Pra tocar sincronizado com um progresso externo (ex.: a barra do ritual de upgrade…
## ver docs/notas/HadoukenCharge.md#set-progress
func set_progress(p: float) -> void:
	_apply_progress(clampf(p, 0.0, 1.0))

func _apply_progress(p: float) -> void:
	var radius: float = lerp(start_radius, end_radius, p)
	for layer in layers:
		layer.emission_sphere_radius = radius

	# vai ligando mais camadas de partícula conforme a carga avança
	var target_layers: int = 1 + floori(p * (layers.size() - 1))
	while _layers_active < target_layers:
		layers[_layers_active].emitting = true
		_layers_active += 1
