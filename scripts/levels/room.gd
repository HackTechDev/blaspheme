class_name Room
extends Node3D
## Salle du monde : construction de la géométrie de jeu (blocs pleins,
## plateformes traversantes) et du décor à partir de rectangles du plan XY.
##
## Les blocs et les plateformes vont de z = -`BACK_DEPTH` (fond) à
## z = `FRONT_DEPTH` (vers la caméra) ; le héros et les ennemis se déplacent
## en profondeur entre `depth_min` et `depth_max`. Les chaînes du décor sont
## regroupées dans un seul `MultiMeshInstance3D`.
##
## La salle gère aussi la réapparition du héros (`register_player`) : à sa
## mort, effondrement, fondu au noir, retour à l'entrée de la salle en pleine
## santé, et tous les ennemis reviennent (ici et dans les autres salles).
##
## Une salle du monde déclare ses ennemis (`enemies_layout`) et ses passages
## (`add_passage`) ; `World` la charge, y place le héros (`enter`) et change
## de salle quand il franchit une porte. Le héros, la caméra et l'interface
## ne lui appartiennent pas.

## Des ennemis viennent d'apparaître (à l'entrée ou à la réapparition).
signal enemies_spawned

const BACK_DEPTH := 3.0
const FRONT_DEPTH := 1.5
## Plateformes : presque toute la profondeur praticable (et un peu plus,
## pour qu'on n'en tombe pas au bord).
const PLATFORM_BACK := 2.8
const PLATFORM_FRONT := 1.4
## Pas entre deux maillons de chaîne (m).
const LINK_STEP := 0.085

## Limites de la salle pour la caméra (plan z = 0).
@export var bounds: Rect2 = Rect2(-10.0, -2.0, 40.0, 16.0)
## Profondeur praticable (z, m) : du fond à l'avant.
@export var depth_min: float = -2.5
@export var depth_max: float = 1.2

## Pierre de taille : taille de l'image (pixels) et côté couvert (m). Une
## assise fait `MASONRY_SPAN` / 8, soit 0,4 m (le héros mesure 4 à 5 assises).
const MASONRY_SIZE := 128
const MASONRY_SPAN := 3.2

## Planches : taille de l'image (pixels) et côté couvert (m), soit des
## planches de 0,2 m de large.
const PLANK_SIZE := 64
const PLANK_SPAN := 1.6

const STONE_SHADER := preload("res://scripts/levels/stone.gdshader")

static var _stone: ShaderMaterial
static var _wood: StandardMaterial3D
static var _iron: StandardMaterial3D

## Fondu au noir avant la réapparition (après `PlayerStats.death_time`).
const RESPAWN_FADE := 0.5

## Point et sens de réapparition du héros.
var spawn_point := Vector3.ZERO
var spawn_facing := 1.0
var player_ref: Player
## Identifiant dans `World.ROOMS` (vide pour une salle de test) : clé de la
## mémoire des ennemis vaincus (`GameState`).
var room_id: StringName = &""
## Bulles d'aide, dans les salles qui en ont.
var show_hints := true
## Ennemis : [scène, position (pieds)] ou [scène, position, sens du regard]
## (-1, vers la gauche, par défaut).
var enemies_layout: Array = []
var passages: Array[Passage] = []
## Ennemi vivant ou mort de chaque ligne d'`enemies_layout`, null s'il était
## déjà vaincu à l'entrée du héros.
var _spawned: Array[Enemy] = []
## Temps depuis la mort du héros (négatif hors réapparition).
var _respawn_t := -1.0
var _faded := false

var _chain_links: Array[Transform3D] = []
var _flicker: Array[OmniLight3D] = []
var _flicker_base: Array[float] = []
var _time := 0.0


func _process(delta: float) -> void:
	_time += delta
	for i in _flicker.size():
		var t := _time * 9.0 + float(i) * 1.7
		_flicker[i].light_energy = _flicker_base[i] * (0.86 + 0.08 * sin(t) + 0.06 * sin(t * 2.3 + 0.5))


# --- Passages ---------------------------------------------------------------

func add_passage(passage: Passage) -> void:
	passages.append(passage)


## Passage nommé `id`, null s'il n'existe pas.
func find_passage(id: StringName) -> Passage:
	for passage in passages:
		if passage.id == id:
			return passage
	return null


## Porte dont la zone contient `feet` (pieds du héros), sinon null.
func door_at(feet: Vector3) -> Passage:
	for passage in passages:
		if passage.is_door() and passage.zone.has_point(Vector2(feet.x, feet.y)):
			return passage
	return null


## Le héros entre par le passage `passage_id`, à la profondeur où il est ;
## il y réapparaîtra s'il meurt.
func enter(p: Player, cam: SideCamera, passage_id: StringName) -> void:
	var passage := find_passage(passage_id)
	if passage == null:
		push_error("Salle « %s » : passage « %s » inconnu" % [room_id, passage_id])
		passage = passages[0]
	p.depth_min = depth_min
	p.depth_max = depth_max
	p.teleport(Vector3(passage.arrival.x, passage.arrival.y, p.global_position.z), passage.facing)
	register_player(p)
	spawn_enemies()
	_on_entered(cam)


## À compléter par la salle : le héros vient d'entrer.
func _on_entered(_cam: SideCamera) -> void:
	pass


# --- Héros et ennemis ------------------------------------------------------

## Fait apparaître les ennemis d'`enemies_layout` absents, sauf ceux que
## `GameState` sait vaincus.
func spawn_enemies() -> void:
	_spawned.resize(enemies_layout.size())
	for i in enemies_layout.size():
		if _spawned[i] != null or GameState.is_defeated(room_id, i):
			continue
		var entry: Array = enemies_layout[i]
		var facing: float = entry[2] if entry.size() > 2 else -1.0
		var enemy := add_enemy(entry[0] as PackedScene, entry[1] as Vector3, facing) as Enemy
		enemy.died.connect(GameState.record_defeat.bind(room_id, i))
		_spawned[i] = enemy
	enemies_spawned.emit()



## Le héros de la salle : sa position actuelle devient le point de
## réapparition.
func register_player(p: Player) -> void:
	player_ref = p
	p.depth_min = depth_min
	p.depth_max = depth_max
	spawn_point = p.global_position
	spawn_facing = p.facing
	if not p.died.is_connected(_on_player_died):
		p.died.connect(_on_player_died)


## Place un ennemi (scène) à `at`, tourné vers `facing`.
func add_enemy(scene: PackedScene, at: Vector3, facing: float = -1.0) -> Node3D:
	var enemy := scene.instantiate() as Node3D
	enemy.set(&"facing", facing)
	enemy.position = at
	add_child(enemy)
	return enemy


func _on_player_died() -> void:
	_respawn_t = 0.0
	_faded = false


func _physics_process(delta: float) -> void:
	if _respawn_t < 0.0 or player_ref == null:
		return
	_respawn_t += delta
	if not _faded and _respawn_t >= player_ref.stats.death_time:
		_faded = true
		EventBus.player_died.emit(player_ref)
	elif _faded and _respawn_t >= player_ref.stats.death_time + RESPAWN_FADE:
		_respawn_t = -1.0
		respawn_player()


## Réapparition : ennemis remis en place, héros à l'entrée de la salle.
func respawn_player() -> void:
	GameState.forget_defeated()
	spawn_enemies()
	for enemy in get_tree().get_nodes_in_group(&"enemies"):
		if is_ancestor_of(enemy) and enemy.has_method(&"reset"):
			enemy.call(&"reset")
	player_ref.respawn(spawn_point, spawn_facing)
	EventBus.player_respawned.emit(player_ref)


# --- Éclairage de mise au point --------------------------------------------

## Nom des niveaux d'éclairage (bouton « Lumière » de l'interface de mise au
## point) ; 0 = éclairage voulu de la salle.
const LIGHT_LEVEL_NAMES: Array[String] = ["normale", "forte", "maximale"]
const LIGHT_AMBIENT_SCALE: Array[float] = [1.0, 2.2, 4.0]
const LIGHT_EXPOSURE_SCALE: Array[float] = [1.0, 1.25, 1.6]
const LIGHT_DEBUG_ENERGY: Array[float] = [0.0, 0.8, 1.6]

var light_level: int = 0
var _base_ambient := -1.0
var _base_exposure := 1.0
var _debug_light: DirectionalLight3D


## Passe au niveau d'éclairage suivant (en boucle) et le renvoie.
func cycle_light_level() -> int:
	set_light_level((light_level + 1) % LIGHT_LEVEL_NAMES.size())
	return light_level


## Éclaircit la salle pour la mise au point : lumière ambiante et exposition
## relevées, et une lumière de face sans ombre ajoutée.
func set_light_level(level: int) -> void:
	light_level = clampi(level, 0, LIGHT_LEVEL_NAMES.size() - 1)
	var world := get_node_or_null(^"WorldEnvironment") as WorldEnvironment
	if world != null and world.environment != null:
		var env := world.environment
		if _base_ambient < 0.0:
			_base_ambient = env.ambient_light_energy
			_base_exposure = env.tonemap_exposure
		env.ambient_light_energy = _base_ambient * LIGHT_AMBIENT_SCALE[light_level]
		env.tonemap_exposure = _base_exposure * LIGHT_EXPOSURE_SCALE[light_level]
	if _debug_light == null:
		_debug_light = DirectionalLight3D.new()
		_debug_light.name = "DebugLight"
		_debug_light.light_color = Color(0.95, 0.92, 0.85)
		_debug_light.light_volumetric_fog_energy = 0.0
		add_child(_debug_light)
		_debug_light.look_at_from_position(Vector3.ZERO, Vector3(0.25, -0.35, -1.0), Vector3.UP)
	_debug_light.light_energy = LIGHT_DEBUG_ENERGY[light_level]
	_debug_light.visible = light_level > 0


## Bloc plein (couche Monde). `rect` : position = coin bas gauche, en mètres.
func add_block(rect: Rect2, material: Material = null, back: float = BACK_DEPTH, front: float = FRONT_DEPTH) -> StaticBody3D:
	var body := _static_body(rect, back, front, 1)
	var visual := _add_visual(body, Vector3(rect.size.x, rect.size.y, back + front), material if material != null else stone_material())
	# Faces verticales assombries sous le dessus (voir `stone.gdshader`).
	visual.set_instance_shader_parameter(&"top_y", rect.end.y)
	add_child(body)
	return body


## Plateforme traversante par le dessous (couche Plateformes) : poutre de bois
## cerclée de fer, suspendue au plafond par deux chaînes si `hang_to` est
## au-dessus.
func add_platform(rect: Rect2, hang_to: float = NAN) -> StaticBody3D:
	var depth := PLATFORM_BACK + PLATFORM_FRONT
	var body := _static_body(rect, PLATFORM_BACK, PLATFORM_FRONT, 2)
	_add_visual(body, Vector3(rect.size.x, rect.size.y, depth), wood_material())
	for x: float in [-0.5 * rect.size.x + 0.15, 0.5 * rect.size.x - 0.15]:
		var band := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.08, rect.size.y + 0.02, depth + 0.02)
		band.mesh = mesh
		band.material_override = iron_material()
		band.position = Vector3(x, 0.0, 0.0)
		body.add_child(band)
	add_child(body)
	if not is_nan(hang_to):
		var top := rect.end.y
		for x: float in [rect.position.x + 0.2, rect.end.x - 0.2]:
			add_chain(Vector3(x, top, -PLATFORM_BACK + 0.1), Vector3(x, hang_to, -PLATFORM_BACK + 0.1))
	return body


## Chaîne droite de maillons entre deux points (décor, sans collision).
func add_chain(from: Vector3, to: Vector3) -> void:
	var length := from.distance_to(to)
	var count := maxi(int(length / LINK_STEP), 1)
	var dir := (to - from) / length
	var up := Vector3.FORWARD if absf(dir.dot(Vector3.UP)) > 0.99 else Vector3.UP
	# L'anneau (plan XZ) contient l'axe -Z, orienté le long de la chaîne ;
	# un maillon sur deux est tourné d'un quart de tour autour de cet axe.
	var basis := Basis.looking_at(dir, up)
	for i in count:
		var link_basis := basis * Basis(Vector3.BACK, PI / 2.0 * (i % 2))
		_chain_links.append(Transform3D(link_basis.scaled_local(Vector3(1.0, 1.0, 1.35)), from + dir * (LINK_STEP * (float(i) + 0.5))))


## Lumière de flamme qui vacille.
func add_flame_light(at: Vector3, color: Color, energy: float, light_range: float, shadows: bool = false) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = energy
	light.omni_range = light_range
	light.omni_attenuation = 1.4
	light.shadow_enabled = shadows
	light.position = at
	add_child(light)
	_flicker.append(light)
	_flicker_base.append(energy)
	return light


## Construit le `MultiMesh` de toutes les chaînes ajoutées.
func finish_chains() -> void:
	if _chain_links.is_empty():
		return
	var link := TorusMesh.new()
	link.inner_radius = 0.028
	link.outer_radius = 0.046
	link.rings = 8
	link.ring_segments = 5
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = link
	multi.instance_count = _chain_links.size()
	for i in _chain_links.size():
		multi.set_instance_transform(i, _chain_links[i])
	var instance := MultiMeshInstance3D.new()
	instance.name = "Chains"
	instance.multimesh = multi
	instance.material_override = iron_material()
	add_child(instance)
	_chain_links.clear()


# --- Matériaux partagés ----------------------------------------------------

## Pierre de taille : assises de blocs décalées, joints sombres, arête haute
## éclairée et arête basse ombrée, taches et rares fissures ; dessinée en
## pixels (`masonry_image`) et plaquée dans les coordonnées du monde
## (`stone.gdshader`). Aplats nets : une fois ramenés à la palette du rendu
## pixel, les blocs se lisent comme dessinés à la main. Les blocs posés par
## `add_block` s'assombrissent sous leur dessus (lecture « éclairée par le
## haut ») ; les autres usages (mur du fond, colonnes, autel) non.
static func stone_material() -> ShaderMaterial:
	if _stone != null:
		return _stone
	_stone = ShaderMaterial.new()
	_stone.shader = STONE_SHADER
	_stone.set_shader_parameter(&"albedo_tex", ImageTexture.create_from_image(masonry_image()))
	_stone.set_shader_parameter(&"span", MASONRY_SPAN)
	return _stone


## Image de la pierre de taille, carrée de `MASONRY_SIZE` pixels,
## raccordable. Tirage fixe : le décor est le même à chaque lancement.
static func masonry_image() -> Image:
	var n := MASONRY_SIZE
	var rows := 8
	var row_h := n / rows
	var rng := RandomNumberGenerator.new()
	rng.seed = 1187
	var albedo := Image.create(n, n, false, Image.FORMAT_RGB8)
	for r in rows:
		var y0 := r * row_h
		# Blocs de 2 à 4 demi-assises de long, assises décalées.
		var x := (r % 2) * row_h + rng.randi_range(0, 3)
		var first_x := x
		while x < first_x + n:
			var w := row_h * rng.randi_range(2, 4) + rng.randi_range(-2, 2)
			w = mini(w, first_x + n - x)
			_draw_block(albedo, rng, x, y0, w, row_h)
			x += w
	albedo.generate_mipmaps()
	return albedo


## Un bloc de `w` × `h` pixels à (`x0`, `y0`) (repli horizontal) : joint en
## haut et à gauche, valeur propre, arêtes, taches et parfois une fissure
## (trait vertical brisé).
static func _draw_block(albedo: Image, rng: RandomNumberGenerator, x0: int, y0: int, w: int, h: int) -> void:
	var n := albedo.get_width()
	var base := rng.randf_range(0.42, 0.62)
	var warm := rng.randf_range(-0.03, 0.03)
	var stains: Array[Vector3] = []
	for i in rng.randi_range(0, 2):
		stains.append(Vector3(rng.randi_range(2, w - 3), rng.randi_range(2, h - 3), rng.randf_range(2.0, 5.0)))
	var crack := rng.randf() < 0.1
	var crack_x := rng.randi_range(3, maxi(w - 4, 3))
	for dy in h:
		for dx in w:
			var px := posmod(x0 + dx, n)
			var py := y0 + dy
			var v := base
			if dy < 2 or dx == 0:
				# Joint.
				v = 0.12
			else:
				if dy == 2:
					v += 0.16
				elif dy == 3:
					v += 0.07
				elif dy == h - 1:
					v -= 0.14
				if dx == 1:
					v += 0.06
				elif dx == w - 1:
					v -= 0.1
				for st in stains:
					if Vector2(dx - st.x, (dy - st.y) * 1.6).length() < st.z:
						v -= 0.07
				if crack and dx == crack_x + (1 if dy * 2 > h else 0) and dy > 3 and dy < h - 2:
					v = 0.2
			v = clampf(v, 0.0, 1.0)
			albedo.set_pixel(px, py, Color(v + warm, v, v - warm * 0.5))


## Bois des plateformes : planches dans la longueur (joints sombres, fil du
## bois, clous), dessinées en pixels et plaquées dans les coordonnées du monde.
static func wood_material() -> StandardMaterial3D:
	if _wood == null:
		_wood = StandardMaterial3D.new()
		_wood.albedo_texture = ImageTexture.create_from_image(plank_image())
		_wood.albedo_color = Color(1.0, 0.74, 0.56)
		_wood.roughness = 0.85
		_wood.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		_wood.uv1_triplanar = true
		_wood.uv1_world_triplanar = true
		_wood.uv1_scale = Vector3.ONE / PLANK_SPAN
	return _wood


## Image des planches, carrée de `PLANK_SIZE` pixels, raccordable : 8 planches
## de largeur fixe, aboutées à des longueurs tirées au hasard.
static func plank_image() -> Image:
	var n := PLANK_SIZE
	var rows := 8
	var row_h := n / rows
	var rng := RandomNumberGenerator.new()
	rng.seed = 2203
	var img := Image.create(n, n, false, Image.FORMAT_RGB8)
	for r in rows:
		var x := rng.randi_range(0, n - 1)
		var first_x := x
		while x < first_x + n:
			var w := mini(rng.randi_range(n / 3, n), first_x + n - x)
			var base := rng.randf_range(0.34, 0.5)
			var grain := rng.randi_range(2, row_h - 2)
			for dx in w:
				for dy in row_h:
					var v := base
					if dy == 0 or dx == 0:
						v = 0.08
					elif dy == 1:
						v += 0.1
					elif dy == row_h - 1:
						v -= 0.1
					elif dy == grain and (dx / 5) % 3 != 0:
						v -= 0.07
					if (dx == 3 or dx == w - 3) and dy == row_h / 2:
						v = 0.62
					img.set_pixel(posmod(x + dx, n), r * row_h + dy, Color(v, v * 0.8, v * 0.65))
			x += w
	img.generate_mipmaps()
	return img


static func iron_material() -> StandardMaterial3D:
	if _iron == null:
		_iron = StandardMaterial3D.new()
		_iron.albedo_color = Color(0.16, 0.16, 0.17)
		_iron.metallic = 0.85
		_iron.roughness = 0.5
	return _iron


# --- Outils ----------------------------------------------------------------

func _static_body(rect: Rect2, back: float, front: float, layer: int) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1 << (layer - 1)
	body.collision_mask = 0
	body.position = Vector3(rect.get_center().x, rect.get_center().y, (front - back) * 0.5)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(rect.size.x, rect.size.y, back + front)
	shape.shape = box
	body.add_child(shape)
	return body


func _add_visual(body: Node3D, size: Vector3, material: Material) -> MeshInstance3D:
	var visual := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	visual.mesh = mesh
	visual.material_override = material
	body.add_child(visual)
	return visual
