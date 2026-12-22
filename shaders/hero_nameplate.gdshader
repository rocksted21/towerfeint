shader_type canvas_item;
// unshaded (2026-09-09): a placa é LEITURA, não cenário — nenhuma Light2D
// entra nela. Sem isto a luz de ambiente, que é MIX, REPINTA o ouro e as
// cargas junto com o chão. Ver scripts/lighting/night_proof.gd.
render_mode unshaded;
// hero_nameplate.gdshader — material ÚNICO da placa de nome do herói (ver
// scripts/heroes/hero_nameplate_layer.gd).
//
// Os glifos do pack de fonte são PRETO PURO (silhueta) — modulate sozinho não
// tinge preto. O recolor já existia em PixelWordFont (RECOLOR_SHADER_CODE),
// mas lá a cor é uniform: uma cor por material, e a placa precisa desenhar
// SOMBRA, BRILHO e TEXTO com cores diferentes no MESMO canvas (um CanvasItem
// só carrega um material). A saída daqui é: forma vinda do ALFA da textura,
// cor vinda do MODULATE de cada draw_* (chega no fragment como cor de
// vértice, por isso o varying `tint` — no fragment o COLOR já veio
// multiplicado pela textura preta e seria sempre preto).
//
// Como TEXTURE é a textura branca padrão nos desenhos SEM textura
// (draw_line/draw_colored_polygon, usados no floreio embaixo do nome), o
// mesmo shader serve pra eles: alfa 1, cor do modulate.
//
// O BRILHO CORRIDO (o "efeitinho" quando o hino/ultimate toca) é uma faixa
// gaussiana que atravessa a palavra: `sweep_pos` anda em X local (o layer
// empurra ele a cada frame) e ACENDE por cima da cor, sem mexer no alfa —
// então a letra brilha, não incha.

uniform float sweep_pos = -9999.0;
uniform float sweep_width = 26.0;
uniform vec4 sweep_color : source_color = vec4(1.0, 0.92, 0.62, 1.0);
uniform float sweep_strength = 0.0;

varying vec4 tint;
varying float local_x;

void vertex() {
	tint = COLOR;
	local_x = VERTEX.x;
}

void fragment() {
	float a = texture(TEXTURE, UV).a;
	float d = (local_x - sweep_pos) / max(sweep_width, 0.001);
	float band = exp(-d * d);
	vec3 rgb = tint.rgb + sweep_color.rgb * band * sweep_strength;
	COLOR = vec4(rgb, a * tint.a);
}
