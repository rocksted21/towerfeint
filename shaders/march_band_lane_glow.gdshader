shader_type canvas_item;

// march_band_lane_glow.gdshader — A LANE ACESA da dica de construção
// (2026-10-01). Vai em todo pedaço de CHÃO do terreno enquanto o anel de
// construção está aberto (ver scripts/rendering/march_band_lane_glow.gd) e
// recorta a lane pela POSIÇÃO: a metade que a torre vai alimentar (norte/sul)
// fica mais VIVA, a outra apaga e perde cor. Fora da lane, nada muda.
// Números no Inspector: tuning/march_band_tuning.tres (grupo "Lane acesa").
// ATENÇÃO: sem `return` nas funções de processador (ver
// shaders/event_spotlight.gdshader) — Godot 4 recusa e o shader para de
// compilar em silêncio.

// 0 = chão normal (o shader não muda nada), 1 = efeito cheio. Quem anima é o script.
uniform float amount : hint_range(0.0, 1.0) = 0.0;
// 1 = a metade de BAIXO (sul) acende; 0 = a de cima (norte).
uniform float lit_south : hint_range(0.0, 1.0) = 1.0;
// A lane em coordenada de mundo: linha do meio (norte/sul) e as quatro bordas.
uniform float split_y = 96.0;
uniform float top_y = 32.0;
uniform float bottom_y = 160.0;
uniform float left_x = -32.0;
uniform float right_x = 384.0;
// Borda macia da lane (pixel de mundo) e meia largura da troca na linha do meio.
uniform float edge_soft = 6.0;
uniform float feather = 4.0;

uniform float lit_gain = 2.2;
uniform float lit_saturation = 1.35;
uniform float dim_gain = 0.6;
uniform float dim_saturation = 0.35;

// Brilho na cor do time colado na linha do meio, do lado aceso.
uniform vec4 rim_color : source_color = vec4(0.4, 0.7, 1.0, 1.0);
uniform float rim_width = 6.0;
uniform float rim_strength : hint_range(0.0, 2.0) = 0.0;

// SETINHAS ">" correndo pelo chão aceso, no rumo da marcha (1 = pra direita).
// Ele escolheu esta (2026-10-01: "a que aparece a setinha branca correndo na
// lane é a melhor"). A cor MISTURA (não soma) — soma de branco em terra só
// clareava a terra; misturar é o que deixa a seta branca.
uniform float flow_dir = 1.0;
uniform float flow_clock = 0.0;
uniform float flow_strength : hint_range(0.0, 1.0) = 0.0;
uniform float flow_period = 32.0;
uniform float flow_speed = 24.0;
uniform vec4 flow_color : source_color = vec4(1.0);

varying vec2 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

vec3 saturate_rgb(vec3 c, float saturation) {
	float luma = dot(c, vec3(0.299, 0.587, 0.114));
	return mix(vec3(luma), c, saturation);
}

// ACENDER = ganho reto (mantém a cor; curva tipo gamma lavava tudo pra
// cinza) com um OMBRO acima de 0.8: o que passaria de 1 dobra devagar em vez
// de estourar pra branco chapado nos mapas de chão claro.
vec3 brighten(vec3 c, float gain) {
	vec3 g = c * gain;
	vec3 over = max(g - vec3(0.8), vec3(0.0));
	return min(g, vec3(0.8)) + 0.2 * (vec3(1.0) - exp(-over / 0.2));
}

void fragment() {
	// COLOR já chega como textura * modulate. Desligado (amount 0) o ramo
	// inteiro é pulado — o uniforme é igual pra todos os pixels.
	if (amount > 0.001) {
		vec4 base = COLOR;
		float soft = max(edge_soft, 0.001);
		float inside = smoothstep(top_y - soft, top_y + soft, world_pos.y)
			* (1.0 - smoothstep(bottom_y - soft, bottom_y + soft, world_pos.y))
			* smoothstep(left_x - soft, left_x + soft, world_pos.x)
			* (1.0 - smoothstep(right_x - soft, right_x + soft, world_pos.x));
		float south = smoothstep(split_y - feather, split_y + feather, world_pos.y);
		float lit = mix(1.0 - south, south, lit_south);
		vec3 lit_rgb = saturate_rgb(brighten(base.rgb, lit_gain), lit_saturation);
		float from_split = abs(world_pos.y - split_y);
		float rim = (1.0 - smoothstep(0.0, max(rim_width, 0.001), from_split)) * rim_strength;
		lit_rgb += rim_color.rgb * rim * lit;
		// Setas: faixa diagonal em ">" com a ponta no meio da metade acesa.
		float center_y = mix(top_y + (split_y - top_y) * 0.5, split_y + (bottom_y - split_y) * 0.5, lit_south);
		float half_h = max((bottom_y - top_y) * 0.25, 1.0);
		float bend = abs(world_pos.y - center_y) / half_h;
		float phase = fract((world_pos.x * flow_dir + bend * flow_period * 0.35 - flow_clock * flow_speed) / max(flow_period, 1.0));
		float chevron = smoothstep(0.0, 0.08, phase) * (1.0 - smoothstep(0.22, 0.32, phase));
		chevron *= 1.0 - smoothstep(0.75, 1.0, bend);
		lit_rgb = mix(lit_rgb, flow_color.rgb, chevron * flow_strength * lit);
		vec3 dim_rgb = saturate_rgb(base.rgb * dim_gain, dim_saturation);
		vec3 graded = mix(dim_rgb, lit_rgb, lit);
		COLOR = vec4(mix(base.rgb, graded, amount * inside), base.a);
	}
}
