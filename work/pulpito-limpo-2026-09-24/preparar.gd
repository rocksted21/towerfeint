extends SceneTree
## Prepara mecanicamente a folha gerada: chroma key, corte e nearest neighbor.
## A arte e as poses foram desenhadas pela ferramenta image_gen.

func _init() -> void:
	var here: String = ProjectSettings.globalize_path(get_script().resource_path).get_base_dir()
	var root_dir := here.get_base_dir().get_base_dir()
	var out := root_dir.path_join("tilesets/torres_recorte/Torre_Religiosos_Alcance_Nivel1/limpo_v1")
	var source := Image.load_from_file(here.path_join("geracao-3-poses.png"))
	source.convert(Image.FORMAT_RGBA8)
	for y in source.get_height():
		for x in source.get_width():
			var c := source.get_pixel(x, y)
			if c.r - c.g > 0.28 and c.b - c.g > 0.28:
				source.set_pixel(x, y, Color.TRANSPARENT)
	var cell := source.get_width() / 3
	var poses: Array[Image] = []
	var preview := Image.create(600, 200, false, Image.FORMAT_RGBA8)
	preview.fill(Color("7faa50"))
	var common_rect := Rect2i()
	for i in 3:
		var region := source.get_region(Rect2i(i * cell, 0, cell, source.get_height()))
		common_rect = region.get_used_rect() if i == 0 else common_rect.merge(region.get_used_rect())
	for i in 3:
		var content := source.get_region(Rect2i(common_rect.position + Vector2i(i * cell, 0), common_rect.size))
		content.resize(46, 48, Image.INTERPOLATE_NEAREST)
		var pose := Image.create(50, 50, false, Image.FORMAT_RGBA8)
		pose.blit_rect(content, Rect2i(0, 0, 46, 48), Vector2i(2, 2))
		poses.append(pose)
	# Paleta compartilhada, sem dithering, para a redução não introduzir ruído.
	reduce_palette(poses, 28)
	for i in 3:
		var pose := poses[i]
		# Mantém a construção imóvel; as poses geradas mudam só padre/livro.
		if i > 0:
			var fixed := poses[0].duplicate() as Image
			fixed.blit_rect(pose, Rect2i(10, 14, 23, 13), Vector2i(10, 14))
			pose = fixed
			poses[i] = pose
		pose.save_png(out.path_join("pose_%d.png" % i))
		var enlarged := pose.duplicate() as Image
		enlarged.resize(200, 200, Image.INTERPOLATE_NEAREST)
		preview.blend_rect(enlarged, Rect2i(0, 0, 200, 200), Vector2i(i * 200, 0))
		print("pose ", i, " bbox=", pose.get_used_rect())
	preview.save_png(here.path_join("poses-4x.png"))
	var comparison := Image.create(600, 300, false, Image.FORMAT_RGBA8)
	comparison.fill(Color("7faa50"))
	var old := Image.load_from_file(root_dir.path_join("tilesets/torres_recorte/Torre_Religiosos_Alcance_Nivel1/v3_idle.png")).get_region(Rect2i(0, 0, 50, 50))
	old.resize(300, 300, Image.INTERPOLATE_NEAREST)
	comparison.blend_rect(old, Rect2i(0, 0, 300, 300), Vector2i.ZERO)
	var new_image := poses[0].duplicate() as Image
	new_image.resize(300, 300, Image.INTERPOLATE_NEAREST)
	comparison.blend_rect(new_image, Rect2i(0, 0, 300, 300), Vector2i(300, 0))
	comparison.save_png(here.path_join("antes-depois-6x.png"))
	var idle := Image.create(250, 50, false, Image.FORMAT_RGBA8)
	for i in 5:
		idle.blit_rect(poses[0], Rect2i(0, 0, 50, 50), Vector2i(i * 50, 0))
	idle.save_png(out.path_join("idle.png"))
	var attack := Image.create(450, 50, false, Image.FORMAT_RGBA8)
	# Mesmo contato no quadro 3, duração de 9 quadros e 12 fps da torre original.
	var timeline := [0, 1, 1, 2, 2, 2, 1, 1, 0]
	for i in 9:
		attack.blit_rect(poses[timeline[i]], Rect2i(0, 0, 50, 50), Vector2i(i * 50, 0))
	attack.save_png(out.path_join("attack.png"))
	quit()


func reduce_palette(poses: Array[Image], count: int) -> void:
	var samples: Array[Vector3] = []
	for pose in poses:
		for y in pose.get_height():
			for x in pose.get_width():
				var c := pose.get_pixel(x, y)
				if c.a > 0.5:
					samples.append(Vector3(c.r, c.g, c.b))
	var palette: Array[Vector3] = [samples[0]]
	while palette.size() < count:
		var farthest := samples[0]
		var largest := -1.0
		for sample in samples:
			var nearest := INF
			for candidate in palette:
				nearest = minf(nearest, sample.distance_squared_to(candidate))
			if nearest > largest:
				largest = nearest
				farthest = sample
		palette.append(farthest)
	for iteration in 10:
		var sums: Array[Vector3] = []
		var counts: Array[int] = []
		sums.resize(count)
		counts.resize(count)
		sums.fill(Vector3.ZERO)
		counts.fill(0)
		for sample in samples:
			var index := closest(sample, palette)
			sums[index] += sample
			counts[index] += 1
		for i in count:
			if counts[i] > 0:
				palette[i] = sums[i] / float(counts[i])
	for pose in poses:
		for y in pose.get_height():
			for x in pose.get_width():
				var c := pose.get_pixel(x, y)
				if c.a > 0.5:
					var p := palette[closest(Vector3(c.r, c.g, c.b), palette)]
					pose.set_pixel(x, y, Color(p.x, p.y, p.z, 1.0))


func closest(sample: Vector3, palette: Array[Vector3]) -> int:
	var best := 0
	var distance := INF
	for i in palette.size():
		var d := sample.distance_squared_to(palette[i])
		if d < distance:
			distance = d
			best = i
	return best
