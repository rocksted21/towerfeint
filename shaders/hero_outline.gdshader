shader_type canvas_item;
// Contorno colorido em volta do sprite do herói (ver scripts/
// hero_outline_layer.gd) — pedido do usuário 2026-08-28: com a tela cheia de
// tropas o herói se perde visualmente. Tentamos aura de partícula antes e
// ficou "nada a ver"/poluído; isso aqui é glow sólido no PRÓPRIO sprite,
// sem somar elemento novo na cena. Cor por time (azul/vermelho) vem de
// outline_color, setada uma vez por ShaderMaterial em hero_layer.gd.

uniform vec4 outline_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
// Em pixels de textura — 1.0 já dá um contorno de 1px nítido em pixel art.
uniform float outline_width : hint_range(0.0, 4.0) = 1.0;

// ATENÇÃO (2026-08-29): esta função NÃO pode ter `return`. Godot 4 recusa
// `return` dentro das funções de processador (fragment/vertex/light) e o
// shader INTEIRO deixa de compilar — e quando isso acontece o motor não
// quebra nada, ele só desenha o nó sem material nenhum. Ou seja: o contorno
// simplesmente não existia, sem nenhum sinal na tela. Era esse o caso aqui
// desde 2026-08-28. Toda saída antecipada tem que virar if/else.
void fragment() {
	vec4 tex_color = texture(TEXTURE, UV);
	if (tex_color.a > 0.5) {
		COLOR = tex_color;
	} else {
		vec2 px = TEXTURE_PIXEL_SIZE * outline_width;
		float neighbor_alpha = 0.0;
		neighbor_alpha = max(neighbor_alpha, texture(TEXTURE, UV + vec2(px.x, 0.0)).a);
		neighbor_alpha = max(neighbor_alpha, texture(TEXTURE, UV - vec2(px.x, 0.0)).a);
		neighbor_alpha = max(neighbor_alpha, texture(TEXTURE, UV + vec2(0.0, px.y)).a);
		neighbor_alpha = max(neighbor_alpha, texture(TEXTURE, UV - vec2(0.0, px.y)).a);
		neighbor_alpha = max(neighbor_alpha, texture(TEXTURE, UV + vec2(px.x, px.y)).a);
		neighbor_alpha = max(neighbor_alpha, texture(TEXTURE, UV - vec2(px.x, px.y)).a);
		neighbor_alpha = max(neighbor_alpha, texture(TEXTURE, UV + vec2(px.x, -px.y)).a);
		neighbor_alpha = max(neighbor_alpha, texture(TEXTURE, UV + vec2(-px.x, px.y)).a);
		if (neighbor_alpha > 0.0) {
			COLOR = vec4(outline_color.rgb, outline_color.a);
		} else {
			COLOR = tex_color;
		}
	}
}
