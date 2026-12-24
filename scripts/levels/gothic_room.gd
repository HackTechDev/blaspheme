class_name GothicRoom
extends Room
## Salle au décor gothique : mur du fond à fenêtres en arc brisé, colonnes,
## cierges, braseros, chaînes pendues et lumière de lune. Chaque salle appelle
## les fonctions voulues avec ses propres positions.

const BACK_WALL_Z := -4.5
const COLUMN_Z := -3.5

const CANDLE_LIGHT := Color(1.0, 0.55, 0.22)
const MOON_LIGHT := Color(0.55, 0.65, 0.95)
const ENVERS_LIGHT := Color(0.45, 0.75, 1.0)

const PENITENT := preload("res://scenes/enemies/penitent.tscn")
const DESSERVANT := preload("res://scenes/enemies/desservant.tscn")
const HIEROPHANT := preload("res://scenes/enemies/hierophant.tscn")


# --- Ambiance --------------------------------------------------------------

## Nuit bleutée : brume, lune derrière le mur du fond, ciel centré sur
## `sky_x`. À appeler en premier.
func build_environment(sky_x: float) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.01, 0.012, 0.02)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.32, 0.36, 0.5)
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.1
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 1.1
	env.ssao_enabled = true
	env.ssao_radius = 1.2
	env.ssao_intensity = 2.5
	# Brouillard volumétrique : rais de lune à travers les fenêtres.
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.018
	env.volumetric_fog_albedo = Color(0.6, 0.65, 0.8)
	env.volumetric_fog_emission = Color(0.01, 0.012, 0.02)
	env.volumetric_fog_length = 40.0
	# Brume de profondeur (perspective atmosphérique) : le plan de jeu (à
	# 13 m de la caméra) reste net, le mur du fond et les colonnes
	# s'estompent dans la nuit bleutée.
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color(0.13, 0.15, 0.24)
	env.fog_density = 0.7
	env.fog_depth_begin = 13.5
	env.fog_depth_end = 24.0
	env.fog_depth_curve = 1.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.85
	env.adjustment_contrast = 1.08
	var world := WorldEnvironment.new()
	world.name = "WorldEnvironment"
	world.environment = env
	add_child(world)

	# Lune derrière le mur du fond : n'entre que par les fenêtres, et
	# découpe le héros d'un liseré froid.
	var moon := DirectionalLight3D.new()
	moon.name = "Moon"
	moon.light_color = MOON_LIGHT
	moon.light_energy = 1.6
	moon.light_volumetric_fog_energy = 2.5
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 60.0
	add_child(moon)
	moon.look_at_from_position(Vector3.ZERO, Vector3(0.3, -0.55, 1.0), Vector3.UP)
	# Faible lumière de face, sans ombre, pour lire le héros.
	var fill := DirectionalLight3D.new()
	fill.name = "Fill"
	fill.light_color = Color(0.6, 0.62, 0.75)
	fill.light_energy = 0.4
	fill.light_volumetric_fog_energy = 0.0
	add_child(fill)
	fill.look_at_from_position(Vector3.ZERO, Vector3(-0.2, -0.4, -1.0), Vector3.UP)

	# Ciel nocturne derrière les fenêtres.
	var sky := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(120.0, 50.0)
	sky.mesh = quad
	var sky_mat := StandardMaterial3D.new()
	sky_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sky_mat.albedo_color = Color(0.06, 0.08, 0.16)
	sky.material_override = sky_mat
	sky.position = Vector3(sky_x, 4.0, -14.0)
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sky)


# --- Architecture ----------------------------------------------------------

## Mur du fond couvrant `rect` (plan XY), percé d'une fenêtre en arc brisé par
## point de `windows` (milieu de l'appui). Renvoie le mur, à percer encore
## (`add_rose_window`).
func build_back_wall(rect: Rect2, windows: Array[Vector2]) -> CSGBox3D:
	var wall := CSGBox3D.new()
	wall.name = "BackWall"
	wall.size = Vector3(rect.size.x, rect.size.y, 1.0)
	wall.position = Vector3(rect.get_center().x, rect.get_center().y, BACK_WALL_Z)
	wall.material = stone_material()
	add_child(wall)
	for at in windows:
		_cut_lancet(wall, Vector3(at.x, at.y, BACK_WALL_Z), 1.8, 4.2)
	return wall


## Rosace percée dans `wall` : disque évidé, remplage en losanges (motif du
## Reliquaire) et vitrail rouge sang.
func add_rose_window(wall: CSGBox3D, at: Vector2) -> void:
	var rose_at := Vector3(at.x, at.y, BACK_WALL_Z)
	var hole := CSGCylinder3D.new()
	hole.operation = CSGShape3D.OPERATION_SUBTRACTION
	hole.radius = 2.2
	hole.height = 2.0
	hole.sides = 32
	hole.rotation.x = PI / 2.0
	hole.position = wall.to_local(to_global(rose_at))
	wall.add_child(hole)
	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.5, 0.02, 0.03)
	glass_mat.emission_enabled = true
	glass_mat.emission = Color(0.9, 0.08, 0.06)
	glass_mat.emission_energy_multiplier = 1.6
	var glass := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 2.25
	disc.bottom_radius = 2.25
	disc.height = 0.05
	glass.mesh = disc
	glass.material_override = glass_mat
	glass.rotation.x = PI / 2.0
	glass.position = rose_at + Vector3(0.0, 0.0, -0.45)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glass)
	for i in 8:
		var bar := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.12, 4.4, 0.15)
		bar.mesh = box
		bar.material_override = iron_material()
		bar.position = rose_at + Vector3(0.0, 0.0, 0.1)
		bar.rotation.z = PI * float(i) / 8.0
		add_child(bar)
	for r: float in [0.8, 1.6]:
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = r - 0.06
		torus.outer_radius = r + 0.06
		torus.rings = 32
		ring.mesh = torus
		ring.material_override = iron_material()
		ring.rotation.x = PI / 2.0
		ring.position = rose_at + Vector3(0.0, 0.0, 0.1)
		add_child(ring)
	add_flame_light(rose_at + Vector3(0.0, 0.0, 1.5), Color(1.0, 0.15, 0.1), 2.0, 9.0)


## Fenêtre en arc brisé (lancette) : rectangle surmonté de l'intersection de
## deux cercles de rayon égal à la largeur (arc équilatéral).
func _cut_lancet(wall: CSGBox3D, at: Vector3, width: float, height: float) -> void:
	var window := CSGCombiner3D.new()
	window.operation = CSGShape3D.OPERATION_SUBTRACTION
	window.position = wall.to_local(to_global(at))
	wall.add_child(window)
	var rect := CSGBox3D.new()
	rect.size = Vector3(width, height, 2.0)
	rect.position = Vector3(0.0, height * 0.5, 0.0)
	window.add_child(rect)
	var arch := CSGCombiner3D.new()
	arch.position = Vector3(0.0, height, 0.0)
	window.add_child(arch)
	for side: float in [-1.0, 1.0]:
		var circle := CSGCylinder3D.new()
		circle.radius = width
		circle.height = 2.0
		circle.sides = 32
		circle.rotation.x = PI / 2.0
		circle.position = Vector3(-side * width * 0.5, 0.0, 0.0)
		if side > 0.0:
			circle.operation = CSGShape3D.OPERATION_INTERSECTION
		arch.add_child(circle)
	# Meneau central et barlotières.
	var mullion := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.1, height + width * 0.8, 0.12)
	mullion.mesh = box
	mullion.material_override = iron_material()
	mullion.position = at + Vector3(0.0, (height + width * 0.8) * 0.5, 0.0)
	add_child(mullion)
	for i in 3:
		var bar := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(width, 0.06, 0.1)
		bar.mesh = b
		bar.material_override = iron_material()
		bar.position = at + Vector3(0.0, 1.2 + 1.3 * i, 0.0)
		add_child(bar)


## Colonnes engagées aux abscisses `xs`, de `bottom` à `top`, avec un anneau
## (base, chapiteau) à chaque hauteur de `rings`.
func add_columns(xs: Array[float], bottom: float, top: float, rings: Array[float]) -> void:
	for x in xs:
		var shaft := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.42
		cyl.bottom_radius = 0.42
		cyl.height = top - bottom
		cyl.radial_segments = 12
		shaft.mesh = cyl
		shaft.material_override = stone_material()
		shaft.position = Vector3(x, (bottom + top) * 0.5, COLUMN_Z)
		add_child(shaft)
		for y in rings:
			var ring := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(1.1, 0.4, 1.1)
			ring.mesh = box
			ring.material_override = stone_material()
			ring.position = Vector3(x, y, COLUMN_Z)
			add_child(ring)


# --- Mobilier --------------------------------------------------------------

## Groupes de cierges posés aux points `groups` (x, hauteur du sol), au pied du
## mur.
func add_candles(groups: Array[Vector2]) -> void:
	var wax := StandardMaterial3D.new()
	wax.albedo_color = Color(0.8, 0.75, 0.62)
	wax.roughness = 0.6
	wax.subsurf_scatter_enabled = true
	wax.subsurf_scatter_strength = 0.5
	var flame := StandardMaterial3D.new()
	flame.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flame.albedo_color = Color(1.0, 0.7, 0.3)
	flame.emission_enabled = true
	flame.emission = Color(1.0, 0.55, 0.2)
	flame.emission_energy_multiplier = 4.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for g in groups:
		# Au fond, hors de la profondeur où l'on marche.
		var z := -2.82
		for i in 5:
			var h := rng.randf_range(0.15, 0.7)
			var at := Vector3(g.x + rng.randf_range(-0.6, 0.6), g.y, z + rng.randf_range(-0.12, 0.12))
			var candle := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.045
			cyl.bottom_radius = 0.055
			cyl.height = h
			cyl.radial_segments = 8
			candle.mesh = cyl
			candle.material_override = wax
			candle.position = at + Vector3(0.0, h * 0.5, 0.0)
			add_child(candle)
			var fire := MeshInstance3D.new()
			var drop := SphereMesh.new()
			drop.radius = 0.025
			drop.height = 0.09
			fire.mesh = drop
			fire.material_override = flame
			fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			fire.position = at + Vector3(0.0, h + 0.05, 0.0)
			add_child(fire)
		add_flame_light(Vector3(g.x, g.y + 0.8, z + 0.6), CANDLE_LIGHT, 2.2, 5.5, true)


## Braseros de fer aux points `spots` (x, hauteur du sol) : grande lumière
## chaude.
func add_braziers(spots: Array[Vector2]) -> void:
	var ember := StandardMaterial3D.new()
	ember.albedo_color = Color(1.0, 0.4, 0.1)
	ember.emission_enabled = true
	ember.emission = Color(1.0, 0.35, 0.08)
	ember.emission_energy_multiplier = 5.0
	for spot in spots:
		var at := Vector3(spot.x, spot.y, -2.95)
		var stand := MeshInstance3D.new()
		var leg := CylinderMesh.new()
		leg.top_radius = 0.06
		leg.bottom_radius = 0.18
		leg.height = 1.1
		stand.mesh = leg
		stand.material_override = iron_material()
		stand.position = at + Vector3(0.0, 0.55, 0.0)
		add_child(stand)
		var bowl := MeshInstance3D.new()
		var cup := CylinderMesh.new()
		cup.top_radius = 0.45
		cup.bottom_radius = 0.2
		cup.height = 0.3
		bowl.mesh = cup
		bowl.material_override = iron_material()
		bowl.position = at + Vector3(0.0, 1.2, 0.0)
		add_child(bowl)
		var coals := MeshInstance3D.new()
		var heap := SphereMesh.new()
		heap.radius = 0.38
		heap.height = 0.3
		coals.mesh = heap
		coals.material_override = ember
		coals.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		coals.position = at + Vector3(0.0, 1.38, 0.0)
		add_child(coals)
		add_flame_light(at + Vector3(0.0, 2.0, 0.8), CANDLE_LIGHT, 4.0, 10.0, true)


## Chaînes pendues à la voûte, certaines terminées par un crochet ; quelques
## unes au premier plan, en silhouette. `count` chaînes, une tous les 4,2 m à
## partir de `from_x`, tombant de `top` jusqu'entre `low` et `high`. Appeler
## `finish_chains` ensuite.
func add_hanging_chains(count: int, from_x: float, top: float, low: float, high: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var hook_mesh := TorusMesh.new()
	hook_mesh.inner_radius = 0.12
	hook_mesh.outer_radius = 0.16
	hook_mesh.rings = 16
	for i in count:
		var x := from_x + 4.2 * i + rng.randf_range(-1.0, 1.0)
		var z := rng.randf_range(-2.8, -1.4) if i % 4 != 2 else rng.randf_range(2.2, 3.5)
		var bottom := rng.randf_range(low, high)
		add_chain(Vector3(x, top, z), Vector3(x, bottom, z))
		if rng.randf() < 0.6:
			var hook := MeshInstance3D.new()
			hook.mesh = hook_mesh
			hook.material_override = iron_material()
			hook.position = Vector3(x + 0.1, bottom - 0.12, z)
			hook.rotation = Vector3(PI / 2.0, 0.0, 0.0)
			add_child(hook)
			# Pointe du crochet.
			var tip := MeshInstance3D.new()
			var cone := CylinderMesh.new()
			cone.top_radius = 0.0
			cone.bottom_radius = 0.03
			cone.height = 0.15
			tip.mesh = cone
			tip.material_override = iron_material()
			tip.position = Vector3(x + 0.24, bottom - 0.05, z)
			add_child(tip)
