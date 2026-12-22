extends SceneTree
## Confere a cena da torre de ALCANCE do Slime (a catapulta): instancia, conta
## quadros, mede a caixa, acha os DOIS Area2D de disparo ("Tiro1" e "Tiro2" —
## a catapulta dispara duas bolas por ciclo, ver _slime_catapult_fire) e prova
## que depois de TowerOutline.apply só o corpo recebe material.

const CENAS := {
	1: "res://scenes/torres/Torre_Slime_Alcance.tscn",
	2: "res://scenes/torres/Torre_Slime_Alcance_Nivel2.tscn",
	3: "res://scenes/torres/Torre_Slime_Alcance_Nivel3.tscn",
}
const QUADROS_PARADO := 4
const QUADROS_ATAQUE := 10
const CAIXA := Vector2(64, 64)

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
		var tiro1 := pai.get_node_or_null("Tiro1") as Area2D
		var tiro2 := pai.get_node_or_null("Tiro2") as Area2D
		if corpo == null or tapete == null or tiro1 == null or tiro2 == null:
			print("FALHA n%d: falta corpo/tapete/Tiro1/Tiro2" % nivel); falhas += 1; continue
		var quadros := corpo.sprite_frames.get_frame_count("default")
		var quadros_atk := corpo.sprite_frames.get_frame_count("attack") if corpo.sprite_frames.has_animation("attack") else 0
		var tamanho := corpo.sprite_frames.get_frame_texture("default", 0).get_size()
		# o ataque NAO pode dar loop, senao a torre fica arremessando sozinha
		var atk_nao_repete := corpo.sprite_frames.has_animation("attack") and not corpo.sprite_frames.get_animation_loop("attack")
		var ordem_ok := pai.get_children().find(corpo) < pai.get_children().find(tapete)
		# so a cena base carrega tower.gd; as de nivel sao so arte
		var projetil_ok: bool = nivel != 1 or raiz.get("level_1_projectile_scene") != null
		var ok := quadros == QUADROS_PARADO and quadros_atk == QUADROS_ATAQUE \
			and atk_nao_repete and tamanho == CAIXA and ordem_ok and projetil_ok
		var outline := load("res://scripts/towers/tower_outline.gd")
		if outline != null and outline.has_method("apply"):
			outline.call("apply", raiz, Color(1, 0, 0))
			if corpo.material == null or tapete.material != null:
				ok = false
				print("  n%d: contorno errado (corpo=%s tapete=%s)" % [nivel, corpo.material, tapete.material])
		print("n%d: parado=%d ataque=%d (loop=%s) tamanho=%s Tiro1=%s Tiro2=%s ordem_ok=%s projetil=%s -> %s" % [
			nivel, quadros, quadros_atk, not atk_nao_repete, tamanho, tiro1.position, tiro2.position,
			ordem_ok, projetil_ok, "OK" if ok else "FALHA"])
		if not ok:
			falhas += 1
		raiz.free()
	print("falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)
