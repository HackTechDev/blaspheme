class_name TestChapel
extends Room
## Salle d'essai des déplacements et du combat (M0-M3) : une chapelle en
## ruine, gardée par un Pénitent enchaîné dans la nef, un Desservant et un
## second Pénitent dans la crypte, et un Hiérophante sur le chœur, qui fait
## jaillir ses chaînes dans la crypte.
##
## De gauche à droite : plateforme traversante au-dessus du départ (saut +
## accroche), marche et sarcophage à enjamber (haut), grand mur à escalader
## (haut, bas pour redescendre), passage bas (roulade), fosse (réception
## lourde, ou descente le long du bord), plateformes suspendues pour
## remonter, chœur (enjamber depuis la dernière plateforme), autel.

## Géométrie de jeu : Rect2(x, y du bas, largeur, hauteur).
const BLOCKS: Array[Rect2] = [
	Rect2(-8.0, -7.0, 3.0, 22.0),   # mur gauche
	Rect2(62.0, -7.0, 4.0, 22.0),   # mur droit
	Rect2(-8.0, 14.0, 74.0, 2.0),   # voûte
	Rect2(-5.0, -7.0, 35.0, 7.0),   # sol de la nef (dessus à 0)
	Rect2(7.0, 0.0, 4.0, 1.0),      # marche
	Rect2(12.0, 0.0, 1.4, 1.2),     # sarcophage (dessus à 1,2)
	Rect2(15.0, 0.0, 6.0, 4.5),     # grand mur (dessus à 4,5)
	Rect2(24.0, 1.1, 5.0, 12.9),    # passage bas (1,1 m sous plafond)
	Rect2(30.0, -7.0, 32.0, 2.0),   # fond de la fosse (dessus à -5)
	Rect2(48.0, -5.0, 14.0, 7.0),   # chœur surélevé (dessus à 2)
]
const PLATFORMS: Array[Rect2] = [
	# Au-dessus du départ (dessus à 2,2) : le dessous à 1,95 m laisse passer
	# le héros (1,8 m) sans qu'il s'y cogne la tête.
	Rect2(1.0, 1.95, 4.0, 0.25),
	# Remontée de la fosse : 2 m entre deux dessus (saut lourd + accroche).
	Rect2(34.0, -3.25, 3.0, 0.25),
	Rect2(37.5, -1.25, 3.0, 0.25),
	# Contre le chœur : il reste 1 m à enjamber.
	Rect2(42.5, 0.75, 5.5, 0.25),
]
## Abscisses des fenêtres en arc brisé du mur du fond.
const WINDOWS: Array[float] = [2.0, 12.5, 23.0, 33.5, 45.0, 55.5]
const BACK_WALL_Z := -4.5
const COLUMN_Z := -3.5

const CANDLE_LIGHT := Color(1.0, 0.55, 0.22)
const MOON_LIGHT := Color(0.55, 0.65, 0.95)
const ENVERS_LIGHT := Color(0.45, 0.75, 1.0)
const PENITENT := preload("res://scenes/enemies/penitent.tscn")
const DESSERVANT := preload("res://scenes/enemies/desservant.tscn")
const HIEROPHANT := preload("res://scenes/enemies/hierophant.tscn")
## Éclairage au lancement (0 normal à 2 maximal, voir `Room.LIGHT_LEVEL_NAMES`).
@export var start_light_level: int = 0
## Vitesse du jeu (`Engine.time_scale`) tant que la chapelle est chargée :
## déplacements, combat et animations du héros et des ennemis ensemble, sans
## changer les distances (sauts, roulade, ruées). 1,3 : 30 % plus vif.
@export var game_speed: float = 1.3
## Ennemis : scène et position (pieds) ; tous regardent vers le départ.
var enemies_layout: Array = [
	[PENITENT, Vector3(5.5, 0.0, 0.0)],
	[DESSERVANT, Vector3(38.5, -5.0, 0.0)],
	[PENITENT, Vector3(44.0, -5.0, 0.0)],
	[HIEROPHANT, Vector3(55.0, 2.0, 0.0)],
]

## Bulles d'aide du niveau d'initiation (touches des actions, voir
## `_build_hints`).
@export var show_hints: bool = true

var _reliquary: Node3D
var hints: TutorialHints
## Ennemis tués depuis le lancement : l'aide de base du combat (attaquer,
## parer) ne s'affiche que jusqu'au premier.
var kills := 0

@onready var camera: SideCamera = $SideCamera
@onready var player: Player = $Player


func _ready() -> void:
	Engine.time_scale = game_speed
	bounds = Rect2(-5.0, -7.0, 67.0, 21.0)
	_build_environment()
	for rect in BLOCKS:
		add_block(rect)
	for rect in PLATFORMS:
		add_platform(rect, 14.0)
	_build_back_wall()
	_build_columns()
	_build_candles()
	_build_braziers()
	_build_hanging_chains()
	_build_reliquary_altar()
	finish_chains()
	for entry: Array in enemies_layout:
		add_enemy(entry[0] as PackedScene, entry[1] as Vector3, -1.0)
	register_player(player)
	for enemy in get_tree().get_nodes_in_group(&"enemies"):
		if enemy is Enemy and is_ancestor_of(enemy):
			(enemy as Enemy).died.connect(func() -> void: kills += 1)
	if show_hints:
		_build_hints()
	set_light_level(start_light_level)
	camera.bounds = bounds
	camera.snap()


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _process(delta: float) -> void:
	super(delta)
	if _reliquary != null:
		_reliquary.rotate_y(delta * 0.4)
		_reliquary.rotate_object_local(Vector3.RIGHT, delta * 0.25)


# --- Bulles d'aide -----------------------------------------------------------

## Bulles du parcours (devant chaque obstacle, à la hauteur des pieds du
## héros) et des situations de combat (au-dessus du héros, par priorité).
func _build_hints() -> void:
	hints = TutorialHints.new()
	hints.name = "TutorialHints"
	add_child(hints)
	hints.setup(player, camera.camera)
	# Combat : la première situation vraie s'affiche.
	hints.add_situation(func() -> bool: return player.can_counter(), [["J", "contre !"]])
	hints.add_situation(func() -> bool: return player.find_execution_target() != null, [["J", "exécution de l'ennemi à genoux"]])
	hints.add_situation(func() -> bool: return player.extase >= player.stats.psalm_cost and _enemy_near(6.0) != null, [["O", "Psaume du Glas (moitié de l'Extase)"]])
	hints.add_situation(func() -> bool: return _enemy_winding_up(false), [["Maj", "roulade : annonce rouge, imparable"]])
	hints.add_situation(func() -> bool: return _enemy_winding_up(true), [["I", "parer l'annonce orangée"]])
	hints.add_situation(func() -> bool: return not player.armed and _enemy_near(6.0) != null, [["A", "sortir le Croc"]])
	hints.add_situation(func() -> bool: return kills == 0 and _enemy_near(6.0) != null, [["J", "attaquer"], ["I", "parer"]])
	# Parcours.
	hints.add_place(Rect2(-5.0, -0.5, 7.5, 1.5), Vector3(-1.0, 2.9, 0.0), [["Q+D", "marcher"], ["C", "courir"], ["↑+↓", "fond / avant"]])
	_climb_hint(Rect2(4.5, -0.5, 2.5, 1.0), Vector3(7.0, 1.7, 0.0), "enjamber")
	_climb_hint(Rect2(10.3, -0.5, 1.7, 2.0), Vector3(12.0, 1.9, 0.0), "enjamber")
	_climb_hint(Rect2(13.4, -0.5, 1.6, 1.0), Vector3(15.0, 2.6, 0.0), "escalader (tenir)")
	hints.add_place(Rect2(18.5, 4.0, 2.5, 1.0), Vector3(21.0, 5.4, 0.0), [["X", "descendre le long du mur"]])
	hints.add_place(Rect2(21.0, -0.5, 3.0, 1.0), Vector3(24.0, 1.7, 0.0), [["Maj", "roulade sous le passage bas"]])
	hints.add_place(Rect2(28.6, -0.5, 1.4, 1.0), Vector3(30.0, 1.0, 0.0), [["X", "se pendre au bord, puis descendre"]])
	hints.add_place(Rect2(30.0, -5.5, 4.0, 1.0), Vector3(34.0, -2.3, 0.0), [["Espace", "sauter sous le bord"], ["S", "se hisser"]], func() -> bool: return not player.armed)
	hints.add_place(Rect2(30.0, -5.5, 4.0, 1.0), Vector3(34.0, -2.3, 0.0), [["A", "ranger le Croc"], ["Espace", "sauter"], ["S", "se hisser"]], func() -> bool: return player.armed)
	hints.add_place(Rect2(35.5, -3.5, 2.0, 1.0), Vector3(37.5, -0.3, 0.0), [["Espace", "sauter"], ["S", "se hisser"]])
	hints.add_place(Rect2(40.5, -1.5, 2.0, 1.0), Vector3(42.5, 1.7, 0.0), [["Espace", "sauter"], ["S", "se hisser"]])
	_climb_hint(Rect2(45.8, 0.5, 2.2, 1.0), Vector3(48.0, 2.8, 0.0), "enjamber")


## Bulle devant un obstacle à franchir avec haut : Croc en main, rappelle de
## le ranger d'abord.
func _climb_hint(zone: Rect2, anchor: Vector3, action: String) -> void:
	hints.add_place(zone, anchor, [["S", action]], func() -> bool: return not player.armed)
	hints.add_place(zone, anchor, [["A", "ranger le Croc"], ["S", action]], func() -> bool: return player.armed)


## Ennemi vivant à moins de `reach` m devant ou derrière le héros, à peu près
## à sa hauteur ; null sinon.
func _enemy_near(reach: float) -> Enemy:
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy
		if enemy == null or enemy.is_dead() or not is_ancestor_of(enemy):
			continue
		var d := enemy.global_position - player.global_position
		if absf(d.x) < reach and absf(d.y) < 1.6:
			return enemy
	return null


## Vrai si un ennemi proche prépare une attaque parable (`parryable`) ou
## imparable.
func _enemy_winding_up(parryable: bool) -> bool:
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy
		if enemy == null or enemy.is_dead() or not is_ancestor_of(enemy):
			continue
		if enemy.state != Enemy.State.WINDUP or enemy.attack == null or enemy.attack.parryable != parryable:
			continue
		var d := enemy.global_position - player.global_position
		if absf(d.x) < 6.0 and (absf(d.y) < 1.6 or enemy.attack.at_target):
			return true
	return false


# --- Ambiance --------------------------------------------------------------

func _build_environment() -> void:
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
	sky.position = Vector3(28.0, 4.0, -14.0)
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sky)


# --- Architecture ----------------------------------------------------------

## Mur du fond percé de fenêtres en arc brisé et d'une rosace (CSG).
func _build_back_wall() -> void:
	var wall := CSGBox3D.new()
	wall.name = "BackWall"
	wall.size = Vector3(bounds.size.x + 6.0, 23.0, 1.0)
	wall.position = Vector3(bounds.get_center().x, 3.5, BACK_WALL_Z)
	wall.material = stone_material()
	add_child(wall)
	for x in WINDOWS:
		_cut_lancet(wall, Vector3(x, 4.5, BACK_WALL_Z), 1.8, 4.2)
	# Rosace au-dessus du chœur : disque évidé, remplage en losanges (motif
	# du Reliquaire) et vitrail rouge sang.
	var rose_at := Vector3(50.25, 10.2, BACK_WALL_Z)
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


## Colonnes engagées entre les fenêtres, avec base et chapiteau.
func _build_columns() -> void:
	for i in WINDOWS.size() + 1:
		var x := -2.0 + 10.5 * i
		var shaft := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.42
		cyl.bottom_radius = 0.42
		cyl.height = 21.0
		cyl.radial_segments = 12
		shaft.mesh = cyl
		shaft.material_override = stone_material()
		shaft.position = Vector3(x, 3.5, COLUMN_Z)
		add_child(shaft)
		for y: float in [-4.6, 0.4, 12.0]:
			var ring := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(1.1, 0.4, 1.1)
			ring.mesh = box
			ring.material_override = stone_material()
			ring.position = Vector3(x, y, COLUMN_Z)
			add_child(ring)


# --- Mobilier --------------------------------------------------------------

## Groupes de cierges sur les sols, au pied du mur.
func _build_candles() -> void:
	var groups: Array[Vector2] = [
		Vector2(-3.5, 0.0), Vector2(5.5, 0.0), Vector2(9.0, 1.0), Vector2(17.0, 4.5),
		Vector2(20.0, 4.5), Vector2(31.5, -5.0), Vector2(41.0, -5.0), Vector2(52.0, 2.0),
	]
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


## Braseros de fer dans la crypte (fond de la fosse) : grande lumière chaude.
func _build_braziers() -> void:
	var ember := StandardMaterial3D.new()
	ember.albedo_color = Color(1.0, 0.4, 0.1)
	ember.emission_enabled = true
	ember.emission = Color(1.0, 0.35, 0.08)
	ember.emission_energy_multiplier = 5.0
	for x: float in [36.0, 46.0]:
		var at := Vector3(x, -5.0, -2.95)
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
## unes au premier plan, en silhouette.
func _build_hanging_chains() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var hook_mesh := TorusMesh.new()
	hook_mesh.inner_radius = 0.12
	hook_mesh.outer_radius = 0.16
	hook_mesh.rings = 16
	for i in 16:
		var x := -3.0 + 4.2 * i + rng.randf_range(-1.0, 1.0)
		var z := rng.randf_range(-2.8, -1.4) if i % 4 != 2 else rng.randf_range(2.2, 3.5)
		var bottom := rng.randf_range(5.0, 10.0)
		add_chain(Vector3(x, 14.0, z), Vector3(x, bottom, z))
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


## Autel du chœur et le Reliquaire : cube de laiton aux faces décalées, qui
## tourne lentement dans une lumière froide.
func _build_reliquary_altar() -> void:
	var altar := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(2.2, 1.1, 1.2)
	altar.mesh = box
	altar.material_override = stone_material()
	altar.position = Vector3(58.0, 2.55, -3.1)
	add_child(altar)
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color(0.6, 0.45, 0.18)
	brass.metallic = 0.95
	brass.roughness = 0.3
	var seam := StandardMaterial3D.new()
	seam.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	seam.albedo_color = ENVERS_LIGHT
	seam.emission_enabled = true
	seam.emission = ENVERS_LIGHT
	seam.emission_energy_multiplier = 3.0
	_reliquary = Node3D.new()
	_reliquary.name = "Reliquary"
	_reliquary.position = Vector3(58.0, 4.3, -3.1)
	_reliquary.scale = Vector3.ONE * 2.0
	add_child(_reliquary)
	var core := MeshInstance3D.new()
	var glow := BoxMesh.new()
	glow.size = Vector3.ONE * 0.36
	core.mesh = glow
	core.material_override = seam
	_reliquary.add_child(core)
	# Huit coins de laiton légèrement écartés : la lumière filtre entre eux.
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				var piece := MeshInstance3D.new()
				var cube := BoxMesh.new()
				cube.size = Vector3.ONE * 0.19
				piece.mesh = cube
				piece.material_override = brass
				piece.position = Vector3(x, y, z) * 0.105
				piece.rotation.y = 0.15 * x * y * z
				_reliquary.add_child(piece)
	var light := OmniLight3D.new()
	light.light_color = ENVERS_LIGHT
	light.light_energy = 1.5
	light.omni_range = 4.0
	light.shadow_enabled = true
	_reliquary.add_child(light)
