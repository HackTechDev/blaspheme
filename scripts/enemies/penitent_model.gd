class_name PenitentModel
extends Node3D
## Modèle 3D procédural du Pénitent enchaîné.
##
## Silhouette voûtée en robe de toile, tête couverte d'un sac cousu serré
## par une corde, collier de fer dont la chaîne traîne dans le dos, chaînes
## en bandoulière, pieds nus. Il tient un fléau : une longue chaîne terminée
## par une boule de fer hérissée, qui traîne au sol et balaie en frappant.
## La boule suit sa position cible avec un ressort amorti (balancement) ; les
## maillons sont placés chaque image sur une courbe entre la main et la
## boule. Le modèle regarde vers -Z, pieds à l'origine.

const HIP_HEIGHT := 0.86
const SHOULDER := Vector3(0.24, 0.5, 0.0)
const UPPER_ARM := 0.3
const FOREARM := 0.3
## Longueur de la chaîne du fléau, nombre de maillons, rayon de la boule.
const CHAIN_LENGTH := 1.35
const LINKS := 14
const BALL_RADIUS := 0.13
## Ressort de la boule (raideur 1/s², amortissement relatif).
const BALL_STIFFNESS := 140.0
const BALL_DAMPING := 0.75

@export var cloth_color := Color(0.34, 0.29, 0.21)
@export var skin_color := Color(0.56, 0.51, 0.48)
@export var iron_color := Color(0.3, 0.3, 0.32)
@export var rope_color := Color(0.42, 0.35, 0.22)
@export var blood_color := Color(0.26, 0.04, 0.03)
## Lueur d'annonce de l'attaque (boule de fer).
@export var telegraph_color := Color(1.0, 0.55, 0.18)

## Cadence des poses (0 = chaque image), comme `CaptiveModel.animation_fps`.
var animation_fps: float = 0.0
## Vitesse de marche, de 0 à 1.
var move_ratio: float = 0.0
## A repéré le héros : tête relevée.
var alert: bool = false
## Attaque : 0 à 1 préparation, 1 à 2 coup, 2 à 3 retour ; négatif sinon.
var attack_phase: float = -1.0
## Éclat de l'annonce (0 à 1).
var telegraph: float = 0.0
## Recul après un coup (0 à 1), mort (secondes) ; négatifs hors de ces états.
var hurt_progress: float = -1.0
var dead_progress: float = -1.0

var _body: Node3D
var _hips: Node3D
var _torso: Node3D
var _head: Node3D
var _legs: Array[Node3D] = []
var _knees: Array[Node3D] = []
## [épaule G, coude G, épaule D, coude D]
var _arms: Array[Node3D] = []
var _links: Array[MeshInstance3D] = []
var _ball: Node3D
var _ball_light: OmniLight3D
var _ball_pos := Vector3(0.3, BALL_RADIUS, -0.5)
var _ball_vel := Vector3.ZERO
var _ball_target := Vector3(0.3, BALL_RADIUS, -0.5)
var _phase := 0.0
var _time := 0.0
var _flash := 0.0
var _held := 0.0

var _m_cloth: StandardMaterial3D
var _m_skin: StandardMaterial3D
var _m_iron: StandardMaterial3D
var _m_rope: StandardMaterial3D
var _m_blood: StandardMaterial3D
var _m_ball: StandardMaterial3D
var _flash_materials: Array[StandardMaterial3D] = []


func _ready() -> void:
	add_to_group(&"pixel_animated")
	_m_cloth = _mat(cloth_color, 0.95)
	_m_skin = _mat(skin_color, 0.8)
	_m_iron = _mat(iron_color, 0.5, 0.8)
	_m_rope = _mat(rope_color, 0.9)
	_m_blood = _mat(blood_color, 0.6)
	# Fer mat (pas de reflet en dégradé, illisible en pixel-art).
	_m_ball = _mat(iron_color, 0.85, 0.3)
	_m_ball.emission_enabled = true
	_m_ball.emission = telegraph_color
	_m_ball.emission_energy_multiplier = 0.0
	_flash_materials = [_m_cloth, _m_skin, _m_rope]
	for m in _flash_materials:
		m.emission_enabled = true
		m.emission = Color.WHITE
		m.emission_energy_multiplier = 0.0

	_body = _pivot(self, Vector3.ZERO, "Body")
	_hips = _pivot(_body, Vector3(0.0, HIP_HEIGHT, 0.0), "Hips")
	_build_legs()
	_build_torso()
	_build_head()
	_build_arms()
	_build_flail()
	reset_pose()


## Pose de repos immédiate (réapparition).
func reset_pose() -> void:
	attack_phase = -1.0
	telegraph = 0.0
	hurt_progress = -1.0
	dead_progress = -1.0
	_flash = 0.0
	_ball_pos = Vector3(0.3, BALL_RADIUS, -0.5)
	_ball_vel = Vector3.ZERO
	if _body != null:
		_apply_pose(_rest_pose(), 1.0)
		_place_flail(0.0)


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
	# Éclat sous le seuil du halo (glow) : la boule et ses pointes restent
	# lisibles ; la lumière orangée autour porte l'annonce.
	_m_ball.emission_energy_multiplier = 0.9 * telegraph
	_ball_light.light_energy = 3.0 * telegraph
	_ball_light.visible = telegraph > 0.01
	var pose := _rest_pose()
	if dead_progress >= 0.0:
		_pose_dead(pose, dead_progress)
	elif hurt_progress >= 0.0:
		_pose_hurt(pose, hurt_progress)
	elif attack_phase >= 0.0:
		_pose_attack(pose, attack_phase)
	else:
		_pose_walk(pose, delta)
	_apply_pose(pose, 1.0 - exp(-pose.rate * delta))
	_place_flail(delta)


# --- Poses -----------------------------------------------------------------

class Pose:
	var hips_y := HIP_HEIGHT
	var lean := 0.5
	var head := 0.45
	var thigh := Vector2.ZERO
	var knee := Vector2.ZERO
	## Rotation des épaules (x : avant +, z : écart) et des coudes (x).
	var shoulder_l := Vector2(0.1, -0.12)
	var shoulder_r := Vector2(0.2, 0.15)
	var elbow := Vector2(0.3, 0.25)
	## Position cible de la boule (repère du modèle).
	var ball := Vector3(0.3, BALL_RADIUS, -0.5)
	var twist := 0.0
	var rate := 8.0


func _rest_pose() -> Pose:
	var p := Pose.new()
	# Tête basse en patrouille, relevée quand il a repéré le héros.
	p.head = 0.15 if alert else 0.55
	return p


## Marche traînante : petits pas, buste qui oscille, boule traînée derrière.
func _pose_walk(p: Pose, delta: float) -> void:
	var r := clampf(move_ratio, 0.0, 1.0)
	_phase += delta * 6.5 * minf(r * 3.0, 1.0)
	var s := sin(_phase)
	var swing := 0.32 * minf(r * 3.0, 1.0)
	p.thigh = Vector2(s * swing, -s * swing)
	p.knee = Vector2(-maxf(-cos(_phase), 0.0) * swing * 1.2 - 0.1, -maxf(cos(_phase), 0.0) * swing * 1.2 - 0.1)
	p.hips_y = HIP_HEIGHT - 0.03 + absf(s) * 0.03 * r
	p.lean = 0.5 + 0.05 * sin(_time * 1.3) + 0.05 * r
	p.twist = -s * 0.12 * r
	p.shoulder_l = Vector2(0.1 + 0.25 * s * r, -0.12)
	# La boule traîne derrière en marchant, repose devant à l'arrêt.
	p.ball = Vector3(0.3, BALL_RADIUS, -0.5).lerp(Vector3(0.35, BALL_RADIUS, 0.85), minf(r * 2.0, 1.0))


## Attaque : bras droit levé loin derrière (préparation, chaîne tendue au-
## dessus de lui), puis balayage au ras du sol vers l'avant, puis bras
## retombé, boule au sol devant lui.
func _pose_attack(p: Pose, phase: float) -> void:
	var i := clampi(floori(phase), 0, 2)
	var u := clampf(phase - float(i), 0.0, 1.0)
	var w := 1.0 - (1.0 - u) * (1.0 - u) if i == 1 else smoothstep(0.0, 1.0, u)
	var shoulder: Array[float] = [0.2, -2.5, 1.25, 0.6]
	var elbows: Array[float] = [0.25, 0.4, 0.1, 0.35]
	var leans: Array[float] = [0.5, 0.15, 0.85, 0.7]
	var twists: Array[float] = [0.0, 0.55, -0.45, -0.2]
	var balls: Array[Vector3] = [Vector3(0.3, BALL_RADIUS, -0.5), Vector3(0.45, 1.9, 1.05), Vector3(-0.2, 0.3, -1.8), Vector3(0.1, BALL_RADIUS, -1.35)]
	p.shoulder_r = Vector2(lerpf(shoulder[i], shoulder[i + 1], w), 0.25)
	p.elbow.y = lerpf(elbows[i], elbows[i + 1], w)
	p.lean = lerpf(leans[i], leans[i + 1], w)
	p.twist = lerpf(twists[i], twists[i + 1], w)
	p.ball = balls[i].lerp(balls[i + 1], w)
	p.head = 0.1 + 0.2 * float(i == 2)
	# Fente : jambe gauche avancée, genoux fléchis.
	var stance := clampf(phase, 0.0, 1.0)
	p.thigh = Vector2(0.4, -0.25) * stance
	p.knee = Vector2(-0.45, -0.2) * stance
	p.hips_y = HIP_HEIGHT - 0.08 * stance
	p.shoulder_l = Vector2(0.5 * stance, -0.4)
	p.rate = 22.0 if i == 1 else 12.0


func _pose_hurt(p: Pose, t: float) -> void:
	var k := 1.0 - smoothstep(0.3, 1.0, t)
	p.lean = 0.5 - 0.45 * k
	p.head = 0.45 - 0.6 * k
	p.shoulder_l = Vector2(-0.4 * k, -0.4)
	p.shoulder_r = Vector2(-0.3 * k, 0.4)
	p.rate = 20.0


## Mort : tombe à genoux, puis s'affaisse face contre terre.
func _pose_dead(p: Pose, t: float) -> void:
	var kneel := smoothstep(0.0, 0.5, t)
	var fall := smoothstep(0.5, 1.2, t)
	p.hips_y = lerpf(HIP_HEIGHT, 0.42, kneel) - 0.12 * fall
	p.thigh = Vector2(1.5, 1.3) * kneel
	p.knee = Vector2(-1.6, -1.5) * kneel
	p.lean = 0.5 + 0.9 * fall
	p.head = 0.6
	p.shoulder_l = Vector2(0.4 + 0.8 * fall, -0.2)
	p.shoulder_r = Vector2(0.4 + 0.8 * fall, 0.2)
	p.ball = Vector3(0.4, BALL_RADIUS, -0.7)
	p.rate = 7.0


func _apply_pose(p: Pose, w: float) -> void:
	_hips.position.y = lerpf(_hips.position.y, p.hips_y, w)
	_torso.rotation = _torso.rotation.lerp(Vector3(-p.lean, p.twist, 0.0), w)
	_head.rotation.x = lerp_angle(_head.rotation.x, -p.head + 0.5 * p.lean, w)
	for i in 2:
		_legs[i].rotation.x = lerp_angle(_legs[i].rotation.x, p.thigh[i], w)
		_knees[i].rotation.x = lerp_angle(_knees[i].rotation.x, p.knee[i], w)
	_arms[0].rotation = _arms[0].rotation.lerp(Vector3(p.shoulder_l.x, 0.0, p.shoulder_l.y), w)
	_arms[1].rotation.x = lerp_angle(_arms[1].rotation.x, p.elbow.x, w)
	_arms[2].rotation = _arms[2].rotation.lerp(Vector3(p.shoulder_r.x, 0.0, p.shoulder_r.y), w)
	_arms[3].rotation.x = lerp_angle(_arms[3].rotation.x, p.elbow.y, w)
	_ball_target = p.ball


## Boule au bout de la chaîne : ressort vers sa cible, tenue à la longueur de
## la chaîne et au-dessus du sol ; maillons sur une courbe main → boule, qui
## pend d'autant plus que la chaîne est lâche.
func _place_flail(delta: float) -> void:
	var hand := to_local(_arms[3].to_global(Vector3(0.0, -FOREARM - 0.05, 0.0)))
	if delta > 0.0:
		var damping := 2.0 * sqrt(BALL_STIFFNESS) * BALL_DAMPING
		_ball_vel += ((_ball_target - _ball_pos) * BALL_STIFFNESS - _ball_vel * damping) * delta
		_ball_pos += _ball_vel * delta
	else:
		_ball_pos = _ball_target
	var span := _ball_pos - hand
	if span.length() > CHAIN_LENGTH:
		_ball_pos = hand + span.normalized() * CHAIN_LENGTH
	_ball_pos.y = maxf(_ball_pos.y, BALL_RADIUS)
	_ball.position = _ball_pos
	var slack := maxf(CHAIN_LENGTH - hand.distance_to(_ball_pos), 0.0)
	var control := (hand + _ball_pos) * 0.5 + Vector3.DOWN * slack * 0.7
	control.y = maxf(control.y, 0.03)
	var prev := hand
	for i in LINKS:
		var t := float(i + 1) / LINKS
		var a := hand.lerp(control, t)
		var b := control.lerp(_ball_pos, t)
		var point := a.lerp(b, t)
		var link := _links[i]
		var dir := point - prev
		if dir.length_squared() > 0.000001:
			var up := Vector3.UP if absf(dir.normalized().dot(Vector3.UP)) < 0.99 else Vector3.FORWARD
			link.basis = Basis.looking_at(dir.normalized(), up) * Basis(Vector3.BACK, PI / 2.0 * (i % 2))
		link.position = (prev + point) * 0.5
		prev = point


# --- Construction ----------------------------------------------------------

func _build_legs() -> void:
	for side: float in [-1.0, 1.0]:
		var leg := _pivot(_hips, Vector3(0.11 * side, 0.0, 0.0), "Leg")
		_box(leg, Vector3(0.12, 0.42, 0.13), Vector3(0.0, -0.21, 0.0), _m_cloth)
		var knee := _pivot(leg, Vector3(0.0, -0.43, 0.0), "Knee")
		_box(knee, Vector3(0.09, 0.4, 0.1), Vector3(0.0, -0.2, 0.0), _m_skin)
		# Pied nu, anneau de fer à la cheville.
		_box(knee, Vector3(0.1, 0.05, 0.22), Vector3(0.0, -0.41, -0.05), _m_skin)
		var ring := _torus(knee, 0.06, 0.085, Vector3(0.0, -0.33, 0.0), _m_iron)
		ring.rotation.x = 0.0
		_legs.append(leg)
		_knees.append(knee)
	# Robe : jupe de toile évasée attachée au bassin, jusqu'aux genoux.
	var skirt := _cylinder(_hips, 0.2, 0.31, 0.55, Vector3(0.0, -0.24, 0.0), _m_cloth)
	skirt.scale = Vector3(1.0, 1.0, 0.85)
	# Lambeaux de la robe et sang séché.
	for i in 5:
		var a := float(i) / 5.0 * TAU
		var rag := _box(_hips, Vector3(0.12, 0.25, 0.02), Vector3(sin(a) * 0.27, -0.55, cos(a) * 0.23), _m_cloth)
		rag.rotation.y = a
	_box(_hips, Vector3(0.2, 0.2, 0.02), Vector3(0.08, -0.35, -0.27), _m_blood)


func _build_torso() -> void:
	_torso = _pivot(_hips, Vector3.ZERO, "Torso")
	_box(_torso, Vector3(0.44, 0.58, 0.3), Vector3(0.0, 0.3, 0.0), _m_cloth)
	# Bosse du dos voûté.
	var hump := _sphere(_torso, 0.2, Vector3(0.0, 0.45, 0.1), _m_cloth)
	hump.scale = Vector3(1.1, 0.8, 0.8)
	# Corde à la taille, chaînes en bandoulière.
	var belt := _torus(_torso, 0.2, 0.235, Vector3(0.0, 0.04, 0.0), _m_rope)
	belt.scale = Vector3(1.0, 1.0, 0.72)
	_chain(_torso, Vector3(-0.22, 0.55, -0.16), Vector3(0.2, 0.06, -0.16), 9)
	_chain(_torso, Vector3(0.22, 0.55, 0.16), Vector3(-0.2, 0.06, 0.16), 9)


func _build_head() -> void:
	_head = _pivot(_torso, Vector3(0.0, 0.6, -0.04), "Head")
	# Sac de toile sur la tête, serré au cou par une corde, yeux cousus.
	var sack := _sphere(_head, 0.15, Vector3(0.0, 0.14, -0.02), _m_cloth)
	sack.scale = Vector3(1.0, 1.25, 1.05)
	var top := _sphere(_head, 0.08, Vector3(0.03, 0.3, 0.02), _m_cloth)
	top.scale = Vector3(1.0, 0.7, 1.0)
	_torus(_head, 0.08, 0.1, Vector3(0.0, 0.0, -0.01), _m_rope)
	for side: float in [-1.0, 1.0]:
		for k: float in [-1.0, 1.0]:
			var stitch := _box(_head, Vector3(0.07, 0.012, 0.012), Vector3(0.055 * side, 0.17, -0.165), _m_blood)
			stitch.rotation.z = 0.7 * k
	# Collier de fer et sa chaîne qui traîne dans le dos jusqu'au sol.
	var collar := _torus(_torso, 0.12, 0.16, Vector3(0.0, 0.58, -0.02), _m_iron)
	collar.rotation.x = 0.2
	_chain(_torso, Vector3(0.0, 0.55, 0.15), Vector3(0.05, -0.75, 0.6), 12)


func _build_arms() -> void:
	for side: float in [-1.0, 1.0]:
		var shoulder := _pivot(_torso, Vector3(SHOULDER.x * side, SHOULDER.y, SHOULDER.z), "Shoulder")
		_box(shoulder, Vector3(0.1, UPPER_ARM, 0.1), Vector3(0.0, -UPPER_ARM * 0.5, 0.0), _m_cloth)
		var elbow := _pivot(shoulder, Vector3(0.0, -UPPER_ARM, 0.0), "Elbow")
		_box(elbow, Vector3(0.075, FOREARM, 0.075), Vector3(0.0, -FOREARM * 0.5, 0.0), _m_skin)
		_sphere(elbow, 0.055, Vector3(0.0, -FOREARM - 0.03, 0.0), _m_skin)
		# Bandes de cuir tachées au poignet.
		_box(elbow, Vector3(0.085, 0.06, 0.085), Vector3(0.0, -FOREARM * 0.8, 0.0), _m_blood)
		_arms.append(shoulder)
		_arms.append(elbow)


func _build_flail() -> void:
	var link_mesh := TorusMesh.new()
	link_mesh.inner_radius = 0.022
	link_mesh.outer_radius = 0.04
	link_mesh.rings = 8
	link_mesh.ring_segments = 5
	for i in LINKS:
		var link := MeshInstance3D.new()
		link.mesh = link_mesh
		link.material_override = _m_iron
		add_child(link)
		_links.append(link)
	_ball = _pivot(self, _ball_pos, "Ball")
	# Boule à facettes (aplats francs) ; pointes de fer sombre, sans éclat.
	var ball_mesh := SphereMesh.new()
	ball_mesh.radius = BALL_RADIUS
	ball_mesh.height = BALL_RADIUS * 2.0
	ball_mesh.radial_segments = 8
	ball_mesh.rings = 4
	_mesh(_ball, ball_mesh, Vector3.ZERO, _m_ball)
	var spike_mat := _mat(iron_color.darkened(0.3), 0.85, 0.3)
	# Huit pointes dans le plan de profil (YZ du modèle, vu par la caméra) :
	# elles dessinent toutes la silhouette.
	for k in 8:
		var angle := TAU * float(k) / 8.0
		var v := Vector3(0.0, cos(angle), sin(angle))
		var spike := _cylinder(_ball, 0.0, 0.035, 0.12, v * (BALL_RADIUS + 0.04), spike_mat)
		spike.basis = Basis(_perpendicular(v), v, _perpendicular(v).cross(v))
	_ball_light = OmniLight3D.new()
	_ball_light.light_color = telegraph_color
	_ball_light.omni_range = 3.0
	_ball_light.light_volumetric_fog_energy = 0.0
	_ball_light.visible = false
	_ball.add_child(_ball_light)


static func _perpendicular(v: Vector3) -> Vector3:
	return (Vector3.FORWARD if absf(v.dot(Vector3.UP)) > 0.9 else Vector3.UP).cross(v).normalized()


## Chaîne immobile de maillons alternés entre deux points (repère de `parent`).
func _chain(parent: Node3D, from: Vector3, to: Vector3, links: int) -> void:
	var link := TorusMesh.new()
	link.inner_radius = 0.016
	link.outer_radius = 0.028
	link.rings = 8
	link.ring_segments = 5
	var dir := (to - from).normalized()
	for i in links:
		var at := from.lerp(to, (float(i) + 0.5) / links)
		var m := _mesh(parent, link, at, _m_iron)
		var up := Vector3.FORWARD if absf(dir.dot(Vector3.UP)) > 0.99 else Vector3.UP
		m.basis = (Basis.looking_at(dir, up) * Basis(Vector3.BACK, PI / 2.0 * (i % 2))).scaled_local(Vector3(1.0, 1.0, 1.3))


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
