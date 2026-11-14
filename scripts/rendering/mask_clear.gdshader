shader_type spatial;
// Masque de contour (voir PixelRenderer), première passe : quadrilatère plein
// écran qui peint tout en noir, après le rendu opaque de la scène.
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

void fragment() {
	ALBEDO = vec3(0.0);
	ALPHA = 1.0;
}
