class_name EnemyModel
extends Node3D
## Base des modèles 3D procéduraux des ennemis : états lus par le modèle,
## cadence des poses (pixel-art), éclair blanc quand il est frappé, marque
## de l'étourdissement, outils de construction (boîtes, sphères, chaînes).
##
## Le modèle regarde vers -Z, pieds à l'origine. Chaque modèle construit son
## corps dans `_build()` et pose ses articulations dans `_animate(delta)`.

## Couleurs d'annonce : orangé pour une attaque parable, rouge pour une
## attaque imparable (à esquiver).
const PARRYABLE_COLOR := Color(1.0, 0.55, 0.18)
const UNPARRYABLE_COLOR := Color(1.0, 0.08, 0.06)
## Marque d'étourdissement : losanges pâles qui tournent au-dessus de la tête.
const STUN_MARKS := 3
const STUN_COLOR := Color(0.95, 0.85, 0.55)

## Cadence des poses (0 = chaque image), comme `CaptiveModel.animation_fps`.
var animation_fps: float = 0.0
## Vitesse de déplacement, de 0 à 1 (1 : vitesse de poursuite).
var move_ratio: float = 0.0
## A repéré le héros.
var alert: bool = false
## Attaque en cours (indice dans `EnemyStats.attacks`), -1 sans attaque.
var attack_index: int = -1
## Attaque : 0 à 1 préparation, 1 à 2 coup, 2 à 3 retour ; négatif sinon.
var attack_phase: float = -1.0
## Éclat de l'annonce (0 à 1) et sa couleur.
var telegraph: float = 0.0
var telegraph_color: Color = PARRYABLE_COLOR
## Recul après un coup (0 à 1), déséquilibre après une parade (0 à 1),
## étourdissement (secondes), mort (secondes) ; négatifs hors de ces états.
var hurt_progress: float = -1.0
var stagger_progress: float = -1.0
var stun_time: float = -1.0
var dead_progress: float = -1.0
## Hauteur de la marque d'étourdissement (au-dessus de la tête à genoux).
var stun_mark_height: float = 1.45

var _time := 0.0
var _flash := 0.0
var _held := 0.0
var _flash_materials: Array[StandardMaterial3D] = []
var _stun_mark: Node3D


func _ready() -> void:
	add_to_group(&"pixel_animated")
	_build()
	for m in _flash_materials:
		m.emission_enabled = true
		m.emission = Color.WHITE
		m.emission_energy_multiplier = 0.0
	_build_stun_mark()
	reset_pose()


## Pose de repos immédiate (réapparition).
func reset_pose() -> void:
	attack_index = -1
	attack_phase = -1.0
	telegraph = 0.0
	hurt_progress = -1.0
	stagger_progress = -1.0
	stun_time = -1.0
	dead_progress = -1.0
	_flash = 0.0
	_reset_pose()


## Éclair blanc bref quand il est frappé.
func flash() -> void:
	_flash = 1.0


func _process(frame_delta: float) -> void:
	var delta := frame_delta
	if animation_fps > 0.0:
		_held += frame_delta
		if _held < 1.0 / animation_fps:
			return
		delta = _held
		_held = 0.0
	_time += delta
	_flash = maxf(_flash - delta * 7.0, 0.0)
	for m in _flash_materials:
		m.emission_energy_multiplier = 1.6 * _flash
	_stun_mark.visible = stun_time >= 0.0 and dead_progress < 0.0
	if _stun_mark.visible:
		_stun_mark.position.y = stun_mark_height + 0.04 * sin(_time * 3.0)
		_stun_mark.rotation.y = _time * 2.5
	_animate(delta)


# --- À définir par chaque modèle --------------------------------------------

func _build() -> void:
	pass


func _reset_pose() -> void:
	pass


func _animate(_delta: float) -> void:
	pass


# --- Construction ----------------------------------------------------------

func _build_stun_mark() -> void:
	_stun_mark = _pivot(self, Vector3(0.0, stun_mark_height, 0.0), "StunMark")
	var mat := _mat(STUN_COLOR, 0.6)
	mat.emission_enabled = true
	mat.emission = STUN_COLOR
	mat.emission_energy_multiplier = 0.8
	for i in STUN_MARKS:
		var a := TAU * float(i) / STUN_MARKS
		var mark := _box(_stun_mark, Vector3(0.07, 0.07, 0.03), Vector3(cos(a) * 0.22, 0.0, sin(a) * 0.22), mat)
		mark.rotation = Vector3(0.0, -a, PI / 4.0)
	_stun_mark.visible = false


static func _perpendicular(v: Vector3) -> Vector3:
	return (Vector3.FORWARD if absf(v.dot(Vector3.UP)) > 0.9 else Vector3.UP).cross(v).normalized()


## Chaîne immobile de maillons alternés entre deux points (repère de `parent`).
func _chain(parent: Node3D, from: Vector3, to: Vector3, links: int, material: Material) -> void:
	var link := TorusMesh.new()
	link.inner_radius = 0.016
	link.outer_radius = 0.028
	link.rings = 8
	link.ring_segments = 5
	var dir := (to - from).normalized()
	for i in links:
		var at := from.lerp(to, (float(i) + 0.5) / links)
		var m := _mesh(parent, link, at, material)
		var up := Vector3.FORWARD if absf(dir.dot(Vector3.UP)) > 0.99 else Vector3.UP
		m.basis = (Basis.looking_at(dir, up) * Basis(Vector3.BACK, PI / 2.0 * (i % 2))).scaled_local(Vector3(1.0, 1.0, 1.3))


## Lame ou pointe : cône allongé de `from` à `to` (repère de `parent`).
func _spike(parent: Node3D, from: Vector3, to: Vector3, radius: float, material: Material) -> MeshInstance3D:
	var v := to - from
	var spike := _cylinder(parent, 0.0, radius, v.length(), (from + to) * 0.5, material)
	var up := v.normalized()
	spike.basis = Basis(_perpendicular(up), up, _perpendicular(up).cross(up))
	return spike


func _mat(color: Color, roughness: float, metallic: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material


func _pivot(parent: Node3D, at: Vector3, node_name: String) -> Node3D:
	var node := Node3D.new()
	node.name = node_name
	node.position = at
	parent.add_child(node)
	return node


func _mesh(parent: Node3D, mesh: Mesh, at: Vector3, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	instance.material_override = material
	parent.add_child(instance)
	return instance


func _box(parent: Node3D, size: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _mesh(parent, mesh, at, material)


func _sphere(parent: Node3D, radius: float, at: Vector3, material: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 14
	mesh.rings = 7
	return _mesh(parent, mesh, at, material)


func _cylinder(parent: Node3D, top: float, bottom: float, height: float, at: Vector3, material: Material) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 12
	return _mesh(parent, mesh, at, material)


func _torus(parent: Node3D, inner: float, outer: float, at: Vector3, material: Material) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = inner
	mesh.outer_radius = outer
	mesh.rings = 16
	mesh.ring_segments = 6
	return _mesh(parent, mesh, at, material)
