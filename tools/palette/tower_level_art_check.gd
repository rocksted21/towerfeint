extends Node
## tower_level_art_check.gd — teste isolado e determinístico do
## TowerLevelArt.ensure_level (2026-09-11), sem depender de uma partida
## inteira progredir até upar torre. Instancia uma cena de torre "split",
## chama ensure_level(1->2->3) direto, e confere: nó certo aparece em
## torre1/NivelN, o nó do nível anterior é liberado (queue_free), e chamar de
## novo com o MESMO nível não recria nada (idempotência pro cliente online).
## Ferramenta de uso único — apagar depois de validar.
## Uso: "$GODOT" --headless --path . res://tools/palette/tower_level_art_check.tscn -- <cena_torre.tscn>

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var scene_path: String = args[0]
	var ok := true

	var packed: PackedScene = load(scene_path)
	var node: Node2D = packed.instantiate()
	add_child(node)

	var split := TowerLevelArt.is_split(str(node.scene_file_path))
	print("is_split=%s scene_file_path=%s" % [split, node.scene_file_path])
	if not split:
		printerr("FALHA: esperava torre split, is_split()==false")
		get_tree().quit(1)
		return

	var torre1 := node.get_node("torre1") as Node2D
	var n1 := torre1.get_node_or_null("Nivel1")
	if n1 == null:
		printerr("FALHA: Nivel1 não existe na cena base")
		ok = false
	print("nivel1 presente=%s filhos=%d" % [n1 != null, n1.get_child_count() if n1 else -1])

	var n2 := TowerLevelArt.ensure_level(node, 2, Color.WHITE)
	await get_tree().process_frame
	print("apos ensure_level(2): nivel2=%s filhos=%d | nivel1_ainda_existe=%s" % [
		n2 != null and is_instance_valid(n2),
		n2.get_child_count() if n2 else -1,
		is_instance_valid(n1) and n1.get_parent() != null,
	])
	if n2 == null or n2.name != "Nivel2":
		printerr("FALHA: ensure_level(2) não devolveu Nivel2 válido")
		ok = false
	if is_instance_valid(n1) and n1.get_parent() != null:
		printerr("FALHA: Nivel1 não foi removido da árvore depois do upgrade pra 2")
		ok = false

	# idempotencia: repetir o mesmo nivel não deve trocar o nó
	var n2_again := TowerLevelArt.ensure_level(node, 2, Color.WHITE)
	if n2_again != n2:
		printerr("FALHA: ensure_level(2) repetido recriou o nó (deveria ser idempotente)")
		ok = false
	else:
		print("idempotencia nivel 2 OK (mesmo nó devolvido)")

	var n3 := TowerLevelArt.ensure_level(node, 3, Color.WHITE)
	await get_tree().process_frame
	print("apos ensure_level(3): nivel3=%s filhos=%d | nivel2_ainda_existe=%s" % [
		n3 != null and is_instance_valid(n3),
		n3.get_child_count() if n3 else -1,
		is_instance_valid(n2) and n2.get_parent() != null,
	])
	if n3 == null or n3.name != "Nivel3":
		printerr("FALHA: ensure_level(3) não devolveu Nivel3 válido")
		ok = false
	if is_instance_valid(n2) and n2.get_parent() != null:
		printerr("FALHA: Nivel2 não foi removido da árvore depois do upgrade pra 3")
		ok = false

	print("RESULTADO: %s" % ("OK" if ok else "FALHOU"))
	get_tree().quit(0 if ok else 1)
