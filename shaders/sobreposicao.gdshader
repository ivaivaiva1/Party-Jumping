shader_type canvas_item;
// Deixa 50% transparentes só os pixels de um player que estão em cima (ou
// embaixo) de um pixel desenhado de outro. O jogador.gd passa o desenho dos
// outros três: a imagem do quadro atual e a conta do mundo para o UV dela.

uniform int quantos = 0;
uniform vec4 eixos_0;
uniform vec2 origem_0;
uniform vec4 eixos_1;
uniform vec2 origem_1;
uniform vec4 eixos_2;
uniform vec2 origem_2;
uniform sampler2D desenho_0 : filter_nearest;
uniform sampler2D desenho_1 : filter_nearest;
uniform sampler2D desenho_2 : filter_nearest;

varying vec2 mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

bool coberto(sampler2D desenho, vec4 eixos, vec2 origem) {
	vec2 uv = mat2(eixos.xy, eixos.zw) * mundo + origem;
	if (any(lessThan(uv, vec2(0.0))) || any(greaterThanEqual(uv, vec2(1.0)))) {
		return false;
	}
	return textureLod(desenho, uv, 0.0).a > 0.1;
}

void fragment() {
	if ((quantos > 0 && coberto(desenho_0, eixos_0, origem_0))
			|| (quantos > 1 && coberto(desenho_1, eixos_1, origem_1))
			|| (quantos > 2 && coberto(desenho_2, eixos_2, origem_2))) {
		COLOR.a *= 0.5;
	}
}
