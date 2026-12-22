extends RefCounted
class_name VersionMark
## version_mark.gd — o número da versão no canto de qualquer tela. Existe por
## um motivo prático: sem ele não dá pra saber, olhando o celular, se a build
## instalada é a que acabou de sair — e a gente já perdeu horas com isso.

const NOME := "VersionMark"

static func attach(root: Control, cor: Color = Color(0.58, 0.54, 0.7)) -> void:
	if root == null or root.get_node_or_null(NOME) != null:
		return
	var texto := str(ProjectSettings.get_setting("application/config/version", ""))
	if texto.is_empty():
		return
	var label := UIKit.pixel_label("v" + texto, 14, cor)
	label.name = NOME
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	# Fica por cima de tudo: a tela pode ser montada depois deste rótulo.
	label.z_index = 100
	root.add_child(label)
	label.set_anchors_preset(Control.PRESET_TOP_RIGHT, true)
	label.offset_left = -180.0
	label.offset_right = -14.0
	label.offset_top = 8.0
	label.offset_bottom = 32.0
