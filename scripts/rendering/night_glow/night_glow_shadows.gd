extends RefCounted
## night_glow_shadows.gd — a SOMBRA pintada do núcleo some na Noite: quem emite luz
## não faz sombra. Mexe só no `self_modulate.a` do filho "Sombra" das cenas de núcleo.
## ver docs/notas/rendering__night_glow__night_glow_shadows.md#cabecalho

## Sombra (Sprite2D) -> alpha de fábrica, pra devolver no Dia.
var _orig: Dictionary = {}


## Acha as sombras dos dois núcleos (CoreArt_<time>/<cena>/Sombra). Só na varredura, nunca por quadro.
func rescan(game: Node2D) -> void:
	var layer := game.get("troop_body_layer") as Node
	if layer == null:
		return
	for team in ["blue", "red"]:
		var wrap := layer.get_node_or_null("CoreArt_%s" % team)
		if wrap == null:
			continue
		for child in wrap.get_children():
			var shadow := child.get_node_or_null("Sombra") as Sprite2D
			if shadow != null and not _orig.has(shadow):
				_orig[shadow] = shadow.self_modulate.a


## 0 = sombra de fábrica, 1 = sumida.
func apply(hide: float) -> void:
	for shadow in _orig.keys():
		if not is_instance_valid(shadow):
			_orig.erase(shadow)
			continue
		shadow.self_modulate.a = float(_orig[shadow]) * (1.0 - hide)


## Dia: devolve o alpha de fábrica e esquece as referências.
func release() -> void:
	apply(0.0)
	_orig.clear()
