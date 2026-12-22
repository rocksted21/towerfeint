extends Control
class_name CrystalIcon
## crystal_icon.gd — o cristal da moeda. É o MESMO desenho do pack de sempre,
## só que maior, com um halo atrás e — onde a tela pedir — pulsando.
## ver docs/notas/ui__kit__crystal_icon.md#cabecalho

const ART := "res://ui/mobile-ui/Textures/Buttons/Icons/Medium/Crystal.png"
## O halo é uma cópia da própria arte, maior e apagada, atrás do cristal.
const HALO_SCALE := 1.45
const HALO_ALPHA := 0.20
## Quanto o cristal cresce no pico da pulsada. Discreto de propósito: ele fica
## ao lado de um número, e número que balança fica ilegível.
const PULSE_SCALE := 1.08
const PULSE_SECONDS := 1.6

var _pulse := false
var _box := 24.0
var _halo: TextureRect
var _core: TextureRect

## `box` é o lado da caixa, em pixels. `pulse` só onde o cristal é o assunto
## da tela (carteira, prêmio) — nunca em lista de preços, que viram dezenas de
## tweens ao mesmo tempo. ver docs/notas/ui__kit__crystal_icon.md#pulsar
static func build(box: float, pulse: bool = false) -> CrystalIcon:
	var node := CrystalIcon.new()
	node._pulse = pulse
	node._box = box
	node.custom_minimum_size = Vector2(box, box)
	return node

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_halo = _peca(HALO_ALPHA)
	_halo.scale = Vector2.ONE * HALO_SCALE
	_core = _peca(1.0)
	if _pulse:
		_pulsar()

## Cada camada é a arte inteira, do tamanho da caixa, com o pivô no centro —
## sem o pivô, `scale` cresce pro canto e o cristal sai de dentro da linha.
func _peca(alpha: float) -> TextureRect:
	var tr := UIKit.pixel_icon(ART, _box)
	tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tr.pivot_offset = Vector2(_box, _box) * 0.5
	tr.modulate.a = alpha
	add_child(tr)
	return tr

## Uma respiração só: o halo acende e o cristal incha junto. Um tween, em
## laço, e só nesta instância. ver REGRA DE OURO do CLAUDE.md
func _pulsar() -> void:
	var meio := PULSE_SECONDS * 0.5
	var tw := create_tween().set_loops()
	tw.set_parallel(true)
	tw.tween_property(_halo, "modulate:a", HALO_ALPHA * 2.4, meio).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_core, "scale", Vector2.ONE * PULSE_SCALE, meio).set_trans(Tween.TRANS_SINE)
	tw.chain().set_parallel(true)
	tw.tween_property(_halo, "modulate:a", HALO_ALPHA, meio).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_core, "scale", Vector2.ONE, meio).set_trans(Tween.TRANS_SINE)
