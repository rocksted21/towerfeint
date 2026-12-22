extends SceneTree
## Confere as 3 cenas da torre ELITE do Slime (melee_especial):
## instancia, conta quadros, mede a caixa, acha o Area2D "Tiro1" e prova que
## depois de TowerOutline.apply só o corpo recebe material.

const CENAS := {
	1: "res://scenes/torres/Torre_Slime_MeleeEspecial.tscn",
	2: "res://scenes/torres/Torre_Slime_MeleeEspecial_Nivel2.tscn",
	3: "res://scenes/torres/Torre_Slime_MeleeEspecial_Nivel3.tscn",
}

func _init() -> void:
	var falhas := 0
	for nivel in CENAS:
		var caminho: String = CENAS[nivel]
		var cena := load(caminho) as PackedScene
		if cena == null:
			print("FALHA n%d: nao carregou %s" % [nivel, caminho]); falhas += 1; continue
		var raiz := cena.instantiate() as Node2D
		var pai := raiz.get_node_or_null("torre1/Nivel%d" % nivel) as Node2D
		if pai == null and raiz.name == "Nivel%d" % nivel:
			pai = raiz
		if pai == null:
			print("FALHA n%d: sem torre1/Nivel%d" % [nivel, nivel]); falhas += 1; continue
		var corpo := pai.get_node_or_null("tile_001") as AnimatedSprite2D
		var tapete := pai.get_node_or_null("tapete") as Sprite2D
		var tiro := pai.get_node_or_null("Tiro1") as Area2D
		if corpo == null or tapete == null or tiro == null:
			print("FALHA n%d: falta corpo/tapete/Tiro1" % nivel); falhas += 1; continue
		var quadros := corpo.sprite_frames.get_frame_count("default")
		var tamanho := corpo.sprite_frames.get_frame_texture("default", 0).get_size()
		var ordem_ok := pai.get_children().find(corpo) < pai.get_children().find(tapete)
		var ok := quadros == 14 and tamanho == Vector2(32, 64) and ordem_ok
		# contorno de time: so o AnimatedSprite2D pode receber material
		var outline := load("res://scripts/towers/tower_outline.gd")
		if outline != null and outline.has_method("apply"):
			outline.call("apply", raiz, Color(1, 0, 0))
			if corpo.material == null or tapete.material != null:
				ok = false
				print("  n%d: contorno errado (corpo=%s tapete=%s)" % [nivel, corpo.material, tapete.material])
		print("n%d: quadros=%d tamanho=%s Tiro1=%s ordem_ok=%s -> %s" % [
			nivel, quadros, tamanho, tiro.position, ordem_ok, "OK" if ok else "FALHA"])
		if not ok:
			falhas += 1
		raiz.free()
	print("falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)
