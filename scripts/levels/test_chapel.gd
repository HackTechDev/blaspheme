class_name TestChapel
extends GothicRoom
## Salle d'essai des déplacements et du combat (M0-M3) : une chapelle en
## ruine, gardée par un Pénitent enchaîné dans la nef, un Desservant et un
## second Pénitent dans la crypte, et un Hiérophante sur le chœur, qui fait
## jaillir ses chaînes dans la crypte.
##
## De gauche à droite : plateforme traversante au-dessus du départ (saut +
## accroche), marche et sarcophage à enjamber (haut), grand mur à escalader
## (haut, bas pour redescendre), passage bas (roulade), fosse (réception
## lourde, ou descente le long du bord), plateformes suspendues pour
## remonter, chœur (enjamber depuis la dernière plateforme), autel, puis la
## porte du cloître (`Cloister`).

## Géométrie de jeu : Rect2(x, y du bas, largeur, hauteur).
const BLOCKS: Array[Rect2] = [
	Rect2(-8.0, -7.0, 3.0, 22.0),   # mur gauche
	Rect2(62.0, -7.0, 4.0, 9.0),    # mur droit, sous la porte du cloître
	Rect2(62.0, 4.6, 4.0, 10.4),    # mur droit, au-dessus de la porte
	Rect2(65.0, 2.0, 1.0, 2.6),     # fond de la porte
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
## Appuis des fenêtres en arc brisé du mur du fond.
const WINDOWS: Array[Vector2] = [
	Vector2(2.0, 4.5), Vector2(12.5, 4.5), Vector2(23.0, 4.5),
	Vector2(33.5, 4.5), Vector2(45.0, 4.5), Vector2(55.5, 4.5),
]

var _reliquary: Node3D
var hints: TutorialHints


func _ready() -> void:
	bounds = Rect2(-5.0, -7.0, 67.0, 21.0)
	build_environment(28.0)
	for rect in BLOCKS:
		add_block(rect)
	for rect in PLATFORMS:
		add_platform(rect, 14.0)
	add_rose_window(build_back_wall(Rect2(-8.0, -8.0, 73.0, 23.0), WINDOWS), Vector2(50.25, 10.2))
	add_columns([-2.0, 8.5, 19.0, 29.5, 40.0, 50.5, 61.0], -7.0, 14.0, [-4.6, 0.4, 12.0])
	add_candles([
		Vector2(-3.5, 0.0), Vector2(5.5, 0.0), Vector2(9.0, 1.0), Vector2(17.0, 4.5),
		Vector2(20.0, 4.5), Vector2(31.5, -5.0), Vector2(41.0, -5.0), Vector2(52.0, 2.0),
	])
	add_braziers([Vector2(36.0, -5.0), Vector2(46.0, -5.0)])
	add_hanging_chains(16, -3.0, 14.0, 5.0, 10.0)
	_build_reliquary_altar()
	finish_chains()
	# Lueur de la porte, pour la repérer depuis le chœur.
	add_flame_light(Vector3(63.8, 3.8, -1.5), CANDLE_LIGHT, 2.2, 4.5)
	# Ennemis : tous regardent vers le départ.
	enemies_layout = [
		[PENITENT, Vector3(5.5, 0.0, 0.0)],
		[DESSERVANT, Vector3(38.5, -5.0, 0.0)],
		[PENITENT, Vector3(44.0, -5.0, 0.0)],
		[HIEROPHANT, Vector3(55.0, 2.0, 0.0)],
	]
	add_passage(Passage.entry(&"start", Vector3(-2.0, 0.05, 0.0), 1.0))
	add_passage(Passage.door(&"choir", Vector3(61.0, 2.05, 0.0), -1.0, Rect2(62.8, 1.5, 3.2, 3.5), &"cloister", &"west"))


func _process(delta: float) -> void:
	super(delta)
	if _reliquary != null:
		_reliquary.rotate_y(delta * 0.4)
		_reliquary.rotate_object_local(Vector3.RIGHT, delta * 0.25)


func _on_entered(cam: SideCamera) -> void:
	if show_hints:
		_build_hints(cam)


# --- Bulles d'aide -----------------------------------------------------------

## Bulles du parcours (devant chaque obstacle, à la hauteur des pieds du
## héros) et des situations de combat (au-dessus du héros, par priorité).
func _build_hints(cam: SideCamera) -> void:
	hints = TutorialHints.new()
	hints.name = "TutorialHints"
	add_child(hints)
	hints.setup(player_ref, cam.camera)
	# Combat : la première situation vraie s'affiche.
	hints.add_situation(func() -> bool: return player_ref.can_counter(), [["J", "contre !"]])
	hints.add_situation(func() -> bool: return player_ref.find_execution_target() != null, [["J", "exécution de l'ennemi à genoux"]])
	hints.add_situation(func() -> bool: return player_ref.extase >= player_ref.stats.psalm_cost and _enemy_near(6.0) != null, [["O", "Psaume du Glas (moitié de l'Extase)"]])
	hints.add_situation(func() -> bool: return _enemy_winding_up(false), [["Maj", "roulade : annonce rouge, imparable"]])
	hints.add_situation(func() -> bool: return _enemy_winding_up(true), [["I", "parer l'annonce orangée"]])
	hints.add_situation(func() -> bool: return not player_ref.armed and _enemy_near(6.0) != null, [["A", "sortir le Croc"]])
	hints.add_situation(func() -> bool: return GameState.kills == 0 and _enemy_near(6.0) != null, [["J", "attaquer"], ["I", "parer"]])
	# Parcours.
	hints.add_place(Rect2(-5.0, -0.5, 7.5, 1.5), Vector3(-1.0, 2.9, 0.0), [["Q+D", "marcher"], ["C", "courir"], ["↑+↓", "fond / avant"]])
	_climb_hint(Rect2(4.5, -0.5, 2.5, 1.0), Vector3(7.0, 1.7, 0.0), "enjamber")
	_climb_hint(Rect2(10.3, -0.5, 1.7, 2.0), Vector3(12.0, 1.9, 0.0), "enjamber")
	_climb_hint(Rect2(13.4, -0.5, 1.6, 1.0), Vector3(15.0, 2.6, 0.0), "escalader (tenir)")
	hints.add_place(Rect2(18.5, 4.0, 2.5, 1.0), Vector3(21.0, 5.4, 0.0), [["X", "descendre le long du mur"]])
	hints.add_place(Rect2(21.0, -0.5, 3.0, 1.0), Vector3(24.0, 1.7, 0.0), [["Maj", "roulade sous le passage bas"]])
	hints.add_place(Rect2(28.6, -0.5, 1.4, 1.0), Vector3(30.0, 1.0, 0.0), [["X", "se pendre au bord, puis descendre"]])
	hints.add_place(Rect2(30.0, -5.5, 4.0, 1.0), Vector3(34.0, -2.3, 0.0), [["Espace", "sauter sous le bord"], ["S", "se hisser"]], func() -> bool: return not player_ref.armed)
	hints.add_place(Rect2(30.0, -5.5, 4.0, 1.0), Vector3(34.0, -2.3, 0.0), [["A", "ranger le Croc"], ["Espace", "sauter"], ["S", "se hisser"]], func() -> bool: return player_ref.armed)
	hints.add_place(Rect2(35.5, -3.5, 2.0, 1.0), Vector3(37.5, -0.3, 0.0), [["Espace", "sauter"], ["S", "se hisser"]])
	hints.add_place(Rect2(40.5, -1.5, 2.0, 1.0), Vector3(42.5, 1.7, 0.0), [["Espace", "sauter"], ["S", "se hisser"]])
	_climb_hint(Rect2(45.8, 0.5, 2.2, 1.0), Vector3(48.0, 2.8, 0.0), "enjamber")
	hints.add_place(Rect2(59.0, 1.5, 3.8, 1.0), Vector3(61.5, 4.4, 0.0), [["→", "vers le cloître"]])


## Bulle devant un obstacle à franchir avec haut : Croc en main, rappelle de
## le ranger d'abord.
func _climb_hint(zone: Rect2, anchor: Vector3, action: String) -> void:
	hints.add_place(zone, anchor, [["S", action]], func() -> bool: return not player_ref.armed)
	hints.add_place(zone, anchor, [["A", "ranger le Croc"], ["S", action]], func() -> bool: return player_ref.armed)


## Ennemi vivant à moins de `reach` m devant ou derrière le héros, à peu près
## à sa hauteur ; null sinon.
func _enemy_near(reach: float) -> Enemy:
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy
		if enemy == null or enemy.is_dead() or not is_ancestor_of(enemy):
			continue
		var d := enemy.global_position - player_ref.global_position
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
		var d := enemy.global_position - player_ref.global_position
		if absf(d.x) < 6.0 and (absf(d.y) < 1.6 or enemy.attack.at_target):
			return true
	return false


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
