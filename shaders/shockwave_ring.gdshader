shader_type canvas_item;
// Anel de onda de choque (ref: explosão da Estrela da Morte) — desenha um
// anel puro a partir da distância ao centro do UV, ignorando o desenho da
// textura (só usamos a textura pra manter o Sprite2D com bounds/import
// prontos). "progress" controla o raio externo (0 no centro -> 1 na borda
// do sprite); "ring_width" encolhe conforme a onda se expande, criando o
// clássico flash grosso -> linha fina.

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float ring_width : hint_range(0.0, 1.0) = 0.35;
uniform float softness : hint_range(0.001, 0.3) = 0.04;
uniform vec4 ring_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float glow : hint_range(1.0, 6.0) = 2.0;

void fragment() {
	vec2 centered = UV - vec2(0.5);
	float dist = length(centered) * 2.0; // 0 no centro, 1 na borda do quad

	float outer = progress;
	float inner = max(outer - ring_width, 0.0);

	float a_out = 1.0 - smoothstep(outer, outer + softness, dist);
	float a_in = smoothstep(inner - softness, inner, dist);
	float ring_mask = a_out * a_in;

	// núcleo mais brilhante bem na crista do anel (borda externa)
	float crest = 1.0 - smoothstep(0.0, ring_width * 0.6, abs(dist - outer));

	vec4 col = ring_color;
	col.rgb *= glow * (0.6 + 0.4 * crest);
	col.a *= ring_mask;

	COLOR = col;
}
