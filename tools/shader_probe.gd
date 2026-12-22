extends SceneTree
## shader_probe.gd — BANCADA: o shader COMPILA?
##
## Shader quebrado no Godot 4 não some da tela: o material cai no padrão e o
## jogo fica IGUALZINHO ao de antes. Foi assim que um `flat` (palavra
## reservada) passou batido em 2026-09-09 — o parser de GDScript não vê, o
## --headless usa o renderizador dummy e nunca compila, e o teste "olhar a
## tela" dá falso-negativo.
##
## Uso (precisa de janela, então NÃO passe --headless):
##   "$G" --path . --script tools/shader_probe.gd --quit-after 30 -- res://shaders/x.gdshader
## Sem argumento, varre res://shaders/.
func _init() -> void:
	var alvos: Array = Array(OS.get_cmdline_user_args())
	if alvos.is_empty():
		for f in DirAccess.get_files_at("res://shaders"):
			if f.ends_with(".gdshader"):
				alvos.append("res://shaders/" + f)
	for caminho in alvos:
		var mat := ShaderMaterial.new()
		mat.shader = load(caminho)
		var alvo := ColorRect.new()
		alvo.size = Vector2(8, 8)
		alvo.material = mat
		root.add_child(alvo)
		# Um SHADER ERROR sai no stderr AQUI, no quadro em que o material entra
		# na árvore. O print só serve pra saber qual arquivo o causou.
		print("PROBE ", caminho)
