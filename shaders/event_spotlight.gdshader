shader_type canvas_item;

// RELÍQUIA: preto-e-branco em tudo, MENOS um círculo em volta da célula
// acesa (2026-08-26, pedido do usuário). spotlight_center_px/radius_px vêm
// da câmera (pixel de tela, resolução base do viewport) — ver
// arcane_feint_match._update_event_dim_and_zoom, que recalcula todo frame
// porque a câmera está se movendo (zoom) durante o próprio efeito.
// mix_amount é a intensidade geral (0 = normal, 1 = P&B fora do círculo) —
// quem anima essa curva é o script, o shader só mistura.

// 2026-09-05 — QUEM NÃO DESSATURA NÃO É DECIDIDO AQUI. Houve uma tentativa (no
// mesmo dia, revertida) de alargar este holofote pra uma CÁPSULA cobrindo a
// linha herói→barra, atrás da queixa "o P&B está pegando nos heróis, no
// projétil, na barra, no texto — era pro resto do mundo ficar em P&B, não
// eles". Não era problema de geometria: era ORDEM DE DESENHO. O véu estava numa
// CanvasLayer, que desenha depois do mundo inteiro e portanto por cima de tudo.
// A correção foi descer o véu pra dentro do mundo, num z_index abaixo dos
// atores — ver MatchUI.VEIL_Z, onde o mapa das camadas está escrito. Este
// shader voltou a ser o círculo simples que a relíquia sempre pediu.
uniform sampler2D screen_texture : hint_screen_texture, filter_linear;
uniform vec2 spotlight_center_px = vec2(480.0, 270.0);
uniform float spotlight_radius_px = 40.0;
uniform float edge_softness_px = 30.0;
uniform float mix_amount : hint_range(0.0, 1.0) = 0.0;

// ATENÇÃO (2026-08-29): sem `return` aqui dentro — Godot 4 recusa `return`
// nas funções de processador e o shader inteiro para de compilar em silêncio
// (o motor só desenha sem material, sem erro visível). Era o caso desde
// 2026-08-26: o P&B da relíquia nunca chegou a aparecer.
void fragment() {
	vec4 col = texture(screen_texture, SCREEN_UV);
	if (mix_amount <= 0.001) {
		COLOR = col;
	} else {
		float gray = dot(col.rgb, vec3(0.299, 0.587, 0.114));
		vec3 gray_col = vec3(gray);
		float dist = distance(FRAGCOORD.xy, spotlight_center_px);
		float t = smoothstep(spotlight_radius_px, spotlight_radius_px + edge_softness_px, dist);
		vec3 final_rgb = mix(col.rgb, gray_col, t * mix_amount);
		COLOR = vec4(final_rgb, col.a);
	}
}
