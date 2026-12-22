shader_type canvas_item;

// Recolore as molduras de neon do pack ui/mobile-ui/Textures/ pra paleta do
// PRÓPRIO jogo (ver scripts/ui/kit/ui_kit.gd, único usuário deste shader).
//
// O pack inteiro é neon LARANJA. O jogo é roxo/ciano/dourado (VisualTheme),
// então usar as peças cruas jogaria uma identidade de terceiro por cima da
// que já existe. `modulate` sozinho não resolve: multiplicar laranja
// (255,100,40) por ciano (84,209,255) dá um marrom morto.
//
// A saída aqui não multiplica, SUBSTITUI: o brilho de cada pixel (o canal
// mais forte dele) vira a intensidade, e a cor vem toda do uniform. Assim o
// miolo escuro da moldura continua escuro (brilho ~0) e só a borda acesa
// pega a cor pedida — que é exatamente a leitura de "neon" que a peça tem.
//
// ATENÇÃO: sem `return` nas funções de processador (ver
// shaders/event_spotlight.gdshader) — Godot 4 recusa e o shader para de
// compilar em silêncio.

uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
// 0 = textura original (laranja do pack), 1 = totalmente recolorida.
uniform float strength : hint_range(0.0, 1.0) = 1.0;
// Empurra o brilho pra cima antes de pintar. Peça muito escura (o miolo de
// algumas molduras) fica quase invisível quando recolorida em cor fria;
// subir um pouco devolve corpo sem estourar a borda.
uniform float lift : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 src = texture(TEXTURE, UV);
	float glow = max(max(src.r, src.g), src.b);
	glow = clamp(glow + lift * (1.0 - glow), 0.0, 1.0);
	vec3 recolored = tint.rgb * glow;
	COLOR = vec4(mix(src.rgb, recolored, strength), src.a * tint.a) * COLOR;
}
