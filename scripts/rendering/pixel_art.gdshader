shader_type canvas_item;
// Rendu pixel-art de l'image réduite (voir PixelRenderer) : couleurs
// ramenées à une palette gothique (avec un léger tramage ordonné) et contour
// sombre d'un pixel autour du héros (masque rendu à part : blanc là où le
// héros est visible).

uniform sampler2D outline_mask : filter_nearest;
uniform bool use_palette = true;
uniform bool use_outline = true;
// Amplitude du tramage (0 = aucun : aplats nets, comme un pixel-art dessiné).
uniform float dither = 0.0;
uniform vec3 outline_color : source_color = vec3(0.027, 0.024, 0.04);

// Palette (sRGB), riche en tons sombres (la chapelle est très sombre) :
// noirs, nuit bleue, ombres violettes, pierre chaude, pierre grise, os et
// bandes, flammes, sang (rampe complète, des ombres cramoisies aux bandages
// imbibés : couleurs du héros), lumière de l'Envers.
const int PALETTE_SIZE = 45;
const vec3 PALETTE[PALETTE_SIZE] = vec3[](
	vec3(0.016, 0.012, 0.031), vec3(0.043, 0.039, 0.063), vec3(0.075, 0.067, 0.102), vec3(0.110, 0.102, 0.141),
	vec3(0.024, 0.039, 0.133), vec3(0.051, 0.082, 0.235), vec3(0.110, 0.145, 0.314), vec3(0.165, 0.227, 0.431), vec3(0.275, 0.337, 0.561), vec3(0.435, 0.510, 0.749), vec3(0.659, 0.722, 0.925),
	vec3(0.078, 0.051, 0.137), vec3(0.137, 0.082, 0.165), vec3(0.200, 0.129, 0.227), vec3(0.290, 0.208, 0.314),
	vec3(0.090, 0.039, 0.031), vec3(0.165, 0.090, 0.071), vec3(0.239, 0.149, 0.125), vec3(0.341, 0.227, 0.180), vec3(0.478, 0.337, 0.251), vec3(0.627, 0.478, 0.345),
	vec3(0.165, 0.157, 0.188), vec3(0.243, 0.235, 0.282), vec3(0.353, 0.345, 0.400), vec3(0.494, 0.478, 0.525),
	vec3(0.761, 0.706, 0.604), vec3(0.910, 0.863, 0.753),
	vec3(0.169, 0.071, 0.031), vec3(0.290, 0.118, 0.047), vec3(0.416, 0.180, 0.063), vec3(0.635, 0.306, 0.094), vec3(0.847, 0.471, 0.165), vec3(0.957, 0.659, 0.282), vec3(1.000, 0.878, 0.627),
	vec3(0.098, 0.016, 0.031), vec3(0.149, 0.024, 0.043), vec3(0.227, 0.047, 0.063), vec3(0.310, 0.055, 0.075), vec3(0.416, 0.071, 0.094), vec3(0.522, 0.086, 0.110), vec3(0.627, 0.110, 0.133), vec3(0.816, 0.208, 0.180),
	vec3(0.361, 0.133, 0.122), vec3(0.494, 0.204, 0.180),
	vec3(0.435, 0.765, 0.910)
);

// Matrice de Bayer 4×4, valeurs de 0 à 15.
const float BAYER[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);

// Distance de couleur pondérée (« redmean »), proche de la perception.
float color_distance(vec3 a, vec3 b) {
	vec3 d = a - b;
	float r = 0.5 * (a.r + b.r);
	return (2.0 + r) * d.r * d.r + 4.0 * d.g * d.g + (3.0 - r) * d.b * d.b;
}

vec3 nearest(vec3 c) {
	vec3 best = PALETTE[0];
	float best_d = 1e9;
	for (int i = 0; i < PALETTE_SIZE; i++) {
		float d = color_distance(c, PALETTE[i]);
		if (d < best_d) {
			best_d = d;
			best = PALETTE[i];
		}
	}
	return best;
}

void fragment() {
	vec3 c = texture(TEXTURE, UV).rgb;
	ivec2 px = ivec2(floor(UV / TEXTURE_PIXEL_SIZE));
	if (use_palette) {
		float b = BAYER[(px.y % 4) * 4 + (px.x % 4)] / 16.0 - 0.47;
		c = nearest(clamp(c + vec3(b * dither), 0.0, 1.0));
	}
	if (use_outline && texture(outline_mask, UV).r < 0.5) {
		vec2 s = TEXTURE_PIXEL_SIZE;
		float n = texture(outline_mask, UV + vec2(s.x, 0.0)).r + texture(outline_mask, UV - vec2(s.x, 0.0)).r
			+ texture(outline_mask, UV + vec2(0.0, s.y)).r + texture(outline_mask, UV - vec2(0.0, s.y)).r;
		if (n > 0.5) {
			c = outline_color;
		}
	}
	COLOR = vec4(c, 1.0);
}
