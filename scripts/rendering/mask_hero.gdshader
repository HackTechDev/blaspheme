shader_type spatial;
// Masque de contour (voir PixelRenderer), seconde passe : quadrilatère plein
// écran qui peint en blanc les seuls pixels où le héros est visible (pochoir
// écrit par ses matériaux, voir CaptiveModel.STENCIL_REF) ; ses parties
// cachées par le décor restent noires.
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
stencil_mode read, compare_equal, 1;

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

void fragment() {
	ALBEDO = vec3(1.0);
	ALPHA = 1.0;
}
