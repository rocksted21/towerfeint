extends Node2D
## Foto das 3 torres ELITE do Slime lado a lado, com o contorno de time
## aplicado — pra conferir arte sem abrir a partida. Apagar quando não servir.

const CENAS := [
	"res://scenes/torres/Torre_Slime_MeleeEspecial.tscn",
	"res://scenes/torres/Torre_Slime_MeleeEspecial_Nivel2.tscn",
	"res://scenes/torres/Torre_Slime_MeleeEspecial_Nivel3.tscn",
]

func _ready() -> void:
	RenderingServer.set_default_clear_color(Color(0.12, 0.11, 0.13))
	var x := 120.0
	for caminho in CENAS:
		var packed := load(caminho) as PackedScene
		var node := packed.instantiate() as Node2D
		node.position = Vector2(x, 420)
		node.scale = Vector2(4, 4)
		add_child(node)
		TowerOutline.apply(node, Color(0.35, 0.7, 1.0))
		x += 190.0
	await get_tree().create_timer(1.0).timeout
	var img := get_viewport().get_texture().get_image()
	img.save_png("/tmp/elite_em_jogo.png")
	print("foto salva: ", img.get_size())
	get_tree().quit()
