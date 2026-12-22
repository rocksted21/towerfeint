shader_type canvas_item;

// Tira COR do cenário pra sobrar cor pra torre.
//
// As camadas de adorno (tumbas, ossos, rachaduras, esqueletos) vêm do pack
// com a mesma saturação da arte de jogo — e como elas cobrem metade da zona
// de construção, competem de igual pra igual com a peça que o jogador acabou
// de colocar. Aqui elas viram um degrau abaixo: mesma silhueta, menos cor,
// um pouco mais escuras. A torre não muda de cor nenhuma e mesmo assim
// "acende" no campo.
//
// Usuários: scripts/rendering/adorno_tint.gd e, desde 2026-10-01, a opção
// TRANCADA do anel (scripts/ui/board_ring/board_ring_option.gd: cinza opaca).
// ATENÇÃO: sem `return` nas funções de processador (ver
// shaders/event_spotlight.gdshader) — Godot 4 recusa e o shader para de
// compilar em silêncio.

// 1 = cor original do pack, 0 = cinza puro.
uniform float saturacao : hint_range(0.0, 1.0) = 1.0;
// Multiplica o brilho DEPOIS de dessaturar. <1 afunda o adorno no chão.
uniform float brilho : hint_range(0.0, 2.0) = 1.0;

void fragment() {
	// COLOR já chega como textura * modulate — reamostrar TEXTURE aqui e
	// multiplicar de novo elevaria o pixel ao quadrado.
	// E CUIDADO com o nome da variável: `flat` é palavra reservada de shader e
	// derruba a compilação INTEIRA em silêncio (o Godot cai no material
	// padrão e a tela fica igualzinha — foi o que aconteceu em 2026-09-09).
	// Luminância perceptual (Rec. 709): a média simples deixaria o vermelho
	// das velas/sangue cinza-claro demais.
	float luma = dot(COLOR.rgb, vec3(0.2126, 0.7152, 0.0722));
	COLOR.rgb = mix(vec3(luma), COLOR.rgb, saturacao) * brilho;
}
