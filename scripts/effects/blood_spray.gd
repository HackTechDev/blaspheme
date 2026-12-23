class_name BloodSpray
extends Node3D
## Gerbe de sang d'un coup de Croc : un jet de gouttes projetées dans le sens
## du coup et vers le haut, retombant sous la gravité, une bruine de fines
## gouttelettes et quelques gros caillots qui retombent lourdement. Petits cubes sans éclairage, du sang vif au sang sombre :
## une fois ramenés à la palette du rendu pixel, des gouttes de 2 à 5 pixels.
## Se détruit seule une fois retombée.

const GROUP := &"blood_sprays"
const LIFETIME := 0.8
const JET_COLORS: Array[Color] = [Color(0.62, 0.03, 0.04), Color(0.42, 0.01, 0.03), Color(0.2, 0.0, 0.02)]

var direction := 1.0
var strength := 1.0


## Ajoute une gerbe à `parent`, jaillissant de `at` dans le sens `dir` (±1
## selon X). `power` : 1 pour un coup ordinaire, plus pour un coup lourd, un
## coup fatal ou une exécution.
static func spawn(parent: Node, at: Vector3, dir: float, power: float = 1.0) -> BloodSpray:
	var spray := BloodSpray.new()
	spray.direction = signf(dir) if dir != 0.0 else 1.0
	spray.strength = power
	# Placée avant d'entrer dans la scène : les gouttes partent dès l'ajout, et
	# jaillissaient sinon aussi de l'origine de la salle.
	var parent_3d := parent as Node3D
	spray.position = parent_3d.to_local(at) if parent_3d != null else at
	parent.add_child(spray)
	return spray


func _ready() -> void:
	add_to_group(GROUP)
	var s := sqrt(strength)
	_emitter(roundi(30.0 * strength), 0.11, Vector3(direction, 0.55, 0.0), 28.0, 3.0 * s, 7.0 * s)
	_emitter(roundi(22.0 * strength), 0.06, Vector3(direction, 0.9, 0.0), 42.0, 1.5 * s, 3.8 * s)
	_emitter(roundi(5.0 * strength), 0.17, Vector3(direction, 0.3, 0.0), 20.0, 1.5 * s, 3.0 * s)
	get_tree().create_timer(LIFETIME + 0.2, false).timeout.connect(queue_free)


func _emitter(amount: int, size: float, aim: Vector3, spread: float, speed_min: float, speed_max: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = maxi(amount, 1)
	p.lifetime = LIFETIME
	p.one_shot = true
	p.explosiveness = 0.92
	p.randomness = 0.5
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.08
	p.direction = aim.normalized()
	p.spread = spread
	p.initial_velocity_min = speed_min
	p.initial_velocity_max = speed_max
	p.gravity = Vector3(0.0, -15.0, 0.0)
	p.damping_min = 0.5
	p.damping_max = 1.5
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 1.0))
	curve.add_point(Vector2(0.7, 0.85))
	curve.add_point(Vector2(1.0, 0.0))
	p.scale_amount_curve = curve
	var ramp := Gradient.new()
	ramp.set_color(0, JET_COLORS[0])
	ramp.set_color(1, JET_COLORS[2])
	ramp.add_point(0.4, JET_COLORS[1])
	p.color_ramp = ramp
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE * size
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	mesh.material = material
	p.mesh = mesh
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	p.emitting = true
	return p
