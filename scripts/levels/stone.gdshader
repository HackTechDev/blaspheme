shader_type spatial;
// Pierre de taille du décor : image dessinée en pixels (voir
// `Room.masonry_images`) plaquée dans les coordonnées du monde (blocs
// alignés sur les axes : on prend l'axe dominant de la normale).
//
// Lecture « éclairée par le haut », comme un décor de pixel-art : le dessus
// praticable d'un bloc garde sa pleine valeur ; ses faces verticales gardent
// une lèvre claire sous l'arête puis s'assombrissent en descendant
// (`top_y` : hauteur du dessus, passée par bloc ; sans elle, pas d'effet).

uniform sampler2D albedo_tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(0.62, 0.6, 0.66, 1.0);
// Côté couvert par l'image (m).
uniform float span = 3.2;
uniform float roughness_value = 0.92;
// Faces verticales : hauteur de la lèvre claire sous l'arête (m), valeur
// juste en dessous, valeur à `fade_depth` m sous le dessus et au-delà.
uniform float lip = 0.1;
uniform float face_light = 0.78;
uniform float face_dark = 0.22;
uniform float fade_depth = 4.0;
// Dessus praticables : un peu plus clairs que les faces (on y marche).
uniform float top_boost = 1.3;

instance uniform float top_y = -10000.0;

varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = abs(world_normal);
	vec2 uv;
	if (n.y > n.x && n.y > n.z) {
		uv = world_pos.xz;
	} else if (n.z >= n.x) {
		uv = vec2(world_pos.x, -world_pos.y);
	} else {
		uv = vec2(world_pos.z, -world_pos.y);
	}
	vec3 c = texture(albedo_tex, uv / span).rgb * tint.rgb;
	if (top_y > -9999.0 && world_normal.y > 0.5) {
		c *= top_boost;
	} else if (top_y > -9999.0 && n.y < 0.5) {
		float below = top_y - world_pos.y;
		if (below > lip) {
			float t = clamp((below - lip) / fade_depth, 0.0, 1.0);
			c *= mix(face_light, face_dark, t);
		}
	}
	ALBEDO = c;
	ROUGHNESS = roughness_value;
}
