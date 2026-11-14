class_name DesservantModel
extends EnemyModel
## Modèle 3D procédural du Desservant : serviteur de l'Ordre, maigre et
## voûté, crâne rasé, bouche serrée par une sangle de cuir, long tablier de
## cuir taché sur une chemise grise, bras nus, scalpel à la main droite et
## crochet de boucher à la main gauche. Il se déplace vite, à petits pas
## courbés.
##
## Attaques (indices de `EnemyStats.attacks`) : 0 taillade au scalpel
## (parable), 1 ruée crochet en avant (imparable).

const HIP_HEIGHT := 0.88
const SHOULDER := Vector3(0.2, 0.46, 0.0)
const UPPER_ARM := 0.3
const FOREARM := 0.29

@export var apron_color := Color(0.3, 0.19, 0.12)
@export var shirt_color := Color(0.4, 0.4, 0.38)
@export var trouser_color := Color(0.13, 0.12, 0.13)
@export var skin_color := Color(0.7, 0.62, 0.58)
@export var steel_color := Color(0.6, 0.6, 0.62)
@export var blood_color := Color(0.33, 0.03, 0.03)

var _body: Node3D
var _hips: Node3D
var _torso: Node3D
var _head: Node3D
var _legs: Array[Node3D] = []
var _knees: Array[Node3D] = []
## [épaule G, coude G, épaule D, coude D]
var _arms: Array[Node3D] = []
var _hand_light: OmniLight3D
var _phase := 0.0

var _m_apron: StandardMaterial3D
var _m_shirt: StandardMaterial3D
var _m_trouser: StandardMaterial3D
var _m_skin: StandardMaterial3D
var _m_steel: StandardMaterial3D
var _m_blood: StandardMaterial3D


class Pose:
	var hips_y := HIP_HEIGHT
	var lean := 0.35
	var head := 0.15
	var twist := 0.0
	var thigh := Vector2.ZERO
	var knee := Vector2(-0.15, -0.15)
	## Épaules (x : avant +, y : écart) et coudes (x : avant +), G puis D.
	var shoulder_l := Vector2(0.35, -0.15)
	var shoulder_r := Vector2(0.35, 0.15)
	var elbow := Vector2(0.7, 0.7)
	var rate := 12.0


func _build() -> void:
	_m_apron = _mat(apron_color, 0.65)
	_m_shirt = _mat(shirt_color, 0.95)
	_m_trouser = _mat(trouser_color, 0.95)
	_m_skin = _mat(skin_color, 0.75)
	_m_steel = _mat(steel_color, 0.5, 0.4)
	_m_steel.emission_enabled = true
	_m_steel.emission = PARRYABLE_COLOR
	_m_steel.emission_energy_multiplier = 0.0
	_m_blood = _mat(blood_color, 0.5)
	_flash_materials = [_m_apron, _m_shirt, _m_skin]
	_body = _pivot(self, Vector3.ZERO, "Body")
	_hips = _pivot(_body, Vector3(0.0, HIP_HEIGHT, 0.0), "Hips")
	_build_legs()
	_build_torso()
	_build_head()
	_build_arms()
	stun_mark_height = 1.3


func _reset_pose() -> void:
	_apply_pose(Pose.new(), 1.0)


func _animate(delta: float) -> void:
	_m_steel.emission = telegraph_color
	_m_steel.emission_energy_multiplier = 0.9 * telegraph
	_hand_light.light_color = telegraph_color
	_hand_light.light_energy = 2.5 * telegraph
	_hand_light.visible = telegraph > 0.01
	var pose := Pose.new()
	pose.head = 0.0 if alert else 0.3
	if dead_progress >= 0.0:
		_pose_dead(pose, dead_progress)
	elif stagger_progress >= 0.0:
		_pose_stagger(pose, stagger_progress)
	elif stun_time >= 0.0:
		_pose_stunned(pose, stun_time)
	elif hurt_progress >= 0.0:
		_pose_hurt(pose, hurt_progress)
	elif attack_phase >= 0.0:
		if attack_index == 1:
			_pose_lunge(pose, attack_phase)
		else:
			_pose_slash(pose, attack_phase)
	else:
		_pose_walk(pose, delta)
	_apply_pose(pose, 1.0 - exp(-pose.rate * delta))


# --- Poses -----------------------------------------------------------------

## Petits pas rapides, courbé, lames tenues devant lui.
func _pose_walk(p: Pose, delta: float) -> void:
	var r := clampf(move_ratio, 0.0, 1.0)
	_phase += delta * (7.0 + 9.0 * r) * minf(r * 3.0, 1.0)
	var s := sin(_phase)
	var swing := 0.5 * minf(r * 2.0, 1.0)
	p.thigh = Vector2(s * swing, -s * swing) + Vector2(0.25, 0.25) * r
	p.knee = Vector2(-maxf(-cos(_phase), 0.0) * swing * 1.5 - 0.3 * r - 0.15, -maxf(cos(_phase), 0.0) * swing * 1.5 - 0.3 * r - 0.15)
	p.hips_y = HIP_HEIGHT - 0.06 * r + absf(s) * 0.03 * r
	p.lean = 0.35 + 0.3 * r + 0.03 * sin(_time * 2.0)
	p.twist = -s * 0.15 * r
	p.shoulder_l = Vector2(0.45 + 0.2 * s * r, -0.2)
	p.shoulder_r = Vector2(0.45 - 0.2 * s * r, 0.2)
	p.rate = 18.0


## Taillade : scalpel levé haut derrière l'épaule, puis tranché vers le bas
## devant lui.
func _pose_slash(p: Pose, phase: float) -> void:
	var i := clampi(floori(phase), 0, 2)
	var u := clampf(phase - float(i), 0.0, 1.0)
	var w := 1.0 - (1.0 - u) * (1.0 - u) if i == 1 else smoothstep(0.0, 1.0, u)
	var shoulder: Array[float] = [0.45, -2.3, 1.4, 0.6]
	var elbows: Array[float] = [0.7, 1.4, 0.1, 0.5]
	var leans: Array[float] = [0.4, 0.05, 0.75, 0.5]
	var twists: Array[float] = [0.0, 0.5, -0.45, -0.1]
	p.shoulder_r = Vector2(lerpf(shoulder[i], shoulder[i + 1], w), 0.25)
	p.elbow.y = lerpf(elbows[i], elbows[i + 1], w)
	p.lean = lerpf(leans[i], leans[i + 1], w)
	p.twist = lerpf(twists[i], twists[i + 1], w)
	p.shoulder_l = Vector2(0.2, -0.45)
	var stance := clampf(phase, 0.0, 1.0)
	p.thigh = Vector2(0.55, -0.3) * stance
	p.knee = Vector2(-0.6, -0.25) * stance
	p.hips_y = HIP_HEIGHT - 0.1 * stance
	p.head = -0.1
	p.rate = 30.0 if i == 1 else 16.0


## Ruée : ramassé très bas, bras en arrière, puis jeté en avant, crochet et
## scalpel tendus.
func _pose_lunge(p: Pose, phase: float) -> void:
	var i := clampi(floori(phase), 0, 2)
	var u := clampf(phase - float(i), 0.0, 1.0)
	var w := 1.0 - (1.0 - u) * (1.0 - u) if i == 1 else smoothstep(0.0, 1.0, u)
	var hips: Array[float] = [HIP_HEIGHT, 0.6, 0.72, HIP_HEIGHT]
	var leans: Array[float] = [0.4, 0.85, 1.05, 0.5]
	var arms: Array[float] = [0.45, -0.9, 1.6, 0.5]
	var elbows: Array[float] = [0.7, 0.9, 0.05, 0.6]
	var front: Array[float] = [0.2, 1.2, 1.0, 0.1]
	var back: Array[float] = [0.0, -0.5, -0.9, 0.0]
	var knees: Array[float] = [-0.15, -1.5, -0.4, -0.2]
	var back_knees: Array[float] = [-0.15, -1.2, -0.6, -0.2]
	p.hips_y = lerpf(hips[i], hips[i + 1], w)
	p.lean = lerpf(leans[i], leans[i + 1], w)
	var arm := lerpf(arms[i], arms[i + 1], w)
	p.shoulder_l = Vector2(arm, -0.2)
	p.shoulder_r = Vector2(arm, 0.2)
	p.elbow = Vector2.ONE * lerpf(elbows[i], elbows[i + 1], w)
	p.thigh = Vector2(lerpf(front[i], front[i + 1], w), lerpf(back[i], back[i + 1], w))
	p.knee = Vector2(lerpf(knees[i], knees[i + 1], w), lerpf(back_knees[i], back_knees[i + 1], w))
	p.head = -0.35
	p.rate = 30.0 if i == 1 else 14.0


func _pose_hurt(p: Pose, t: float) -> void:
	var k := 1.0 - smoothstep(0.3, 1.0, t)
	p.lean = 0.35 - 0.5 * k
	p.head = 0.15 - 0.6 * k
	p.shoulder_l = Vector2(-0.4 * k, -0.6)
	p.shoulder_r = Vector2(-0.4 * k, 0.6)
	p.rate = 22.0


## Paré : rejeté en arrière, bras écartés, il manque de tomber.
func _pose_stagger(p: Pose, t: float) -> void:
	var k := 1.0 - smoothstep(0.5, 1.0, t)
	p.lean = 0.35 - 0.8 * k
	p.head = -0.6 * k
	p.shoulder_l = Vector2(-0.7 * k, -0.9 * k)
	p.shoulder_r = Vector2(-1.2 * k, 0.9 * k)
	p.thigh = Vector2(-0.2, 0.45) * k
	p.knee = Vector2(-0.3, -0.6) * k
	p.rate = 18.0


## Étourdi : à genoux, lames pendantes, il oscille.
func _pose_stunned(p: Pose, t: float) -> void:
	var kneel := smoothstep(0.0, 0.3, t)
	p.hips_y = lerpf(HIP_HEIGHT, 0.46, kneel)
	p.thigh = Vector2(1.5, 0.3) * kneel
	p.knee = Vector2(-1.6, -1.8) * kneel
	p.lean = 0.3 + 0.1 * sin(_time * 2.4)
	p.head = 0.8
	p.twist = 0.12 * sin(_time * 1.7)
	p.shoulder_l = Vector2(0.1, -0.1)
	p.shoulder_r = Vector2(0.1, 0.1)
	p.elbow = Vector2(0.15, 0.15)
	p.rate = 10.0


## Mort : tombe à genoux, puis sur le flanc.
func _pose_dead(p: Pose, t: float) -> void:
	var kneel := smoothstep(0.0, 0.4, t)
	var fall := smoothstep(0.4, 1.0, t)
	p.hips_y = lerpf(HIP_HEIGHT, 0.45, kneel) - 0.15 * fall
	p.thigh = Vector2(1.5, 1.2) * kneel
	p.knee = Vector2(-1.6, -1.5) * kneel
	p.lean = 0.4 + 1.0 * fall
	p.head = 0.6
	p.shoulder_l = Vector2(0.4 + 0.9 * fall, -0.3)
	p.shoulder_r = Vector2(0.4 + 0.9 * fall, 0.3)
	p.elbow = Vector2(0.2, 0.2)
	p.rate = 8.0


func _apply_pose(p: Pose, w: float) -> void:
	_hips.position.y = lerpf(_hips.position.y, p.hips_y, w)
	_torso.rotation = _torso.rotation.lerp(Vector3(-p.lean, p.twist, 0.0), w)
	_head.rotation.x = lerp_angle(_head.rotation.x, -p.head + 0.6 * p.lean, w)
	for i in 2:
		_legs[i].rotation.x = lerp_angle(_legs[i].rotation.x, p.thigh[i], w)
		_knees[i].rotation.x = lerp_angle(_knees[i].rotation.x, p.knee[i], w)
	_arms[0].rotation = _arms[0].rotation.lerp(Vector3(p.shoulder_l.x, 0.0, p.shoulder_l.y), w)
	_arms[1].rotation.x = lerp_angle(_arms[1].rotation.x, p.elbow.x, w)
	_arms[2].rotation = _arms[2].rotation.lerp(Vector3(p.shoulder_r.x, 0.0, p.shoulder_r.y), w)
	_arms[3].rotation.x = lerp_angle(_arms[3].rotation.x, p.elbow.y, w)


# --- Construction ----------------------------------------------------------

func _build_legs() -> void:
	for side: float in [-1.0, 1.0]:
		var leg := _pivot(_hips, Vector3(0.1 * side, 0.0, 0.0), "Leg")
		_box(leg, Vector3(0.1, 0.44, 0.11), Vector3(0.0, -0.22, 0.0), _m_trouser)
		var knee := _pivot(leg, Vector3(0.0, -0.45, 0.0), "Knee")
		_box(knee, Vector3(0.085, 0.4, 0.095), Vector3(0.0, -0.2, 0.0), _m_trouser)
		# Sabot de cuir.
		_box(knee, Vector3(0.1, 0.07, 0.22), Vector3(0.0, -0.41, -0.05), _m_apron)
		_legs.append(leg)
		_knees.append(knee)


func _build_torso() -> void:
	_torso = _pivot(_hips, Vector3.ZERO, "Torso")
	# Buste étroit en chemise grise.
	_box(_torso, Vector3(0.36, 0.54, 0.22), Vector3(0.0, 0.28, 0.0), _m_shirt)
	# Long tablier de cuir, du haut de la poitrine aux genoux, taché de sang.
	_box(_torso, Vector3(0.38, 1.0, 0.03), Vector3(0.0, 0.02, -0.13), _m_apron)
	_box(_torso, Vector3(0.2, 0.3, 0.035), Vector3(-0.05, -0.12, -0.135), _m_blood)
	_box(_torso, Vector3(0.12, 0.12, 0.035), Vector3(0.1, 0.25, -0.135), _m_blood)
	# Lanières du tablier sur les épaules et à la taille.
	for side: float in [-1.0, 1.0]:
		_box(_torso, Vector3(0.04, 0.04, 0.26), Vector3(0.13 * side, 0.52, 0.0), _m_apron)
	_box(_torso, Vector3(0.38, 0.04, 0.24), Vector3(0.0, 0.08, 0.0), _m_apron)


func _build_head() -> void:
	_head = _pivot(_torso, Vector3(0.0, 0.56, -0.04), "Head")
	_cylinder(_head, 0.05, 0.06, 0.12, Vector3(0.0, 0.04, 0.0), _m_skin)
	var skull := _sphere(_head, 0.115, Vector3(0.0, 0.17, -0.01), _m_skin)
	skull.scale = Vector3(0.95, 1.15, 1.05)
	# Sangle de cuir serrée sur la bouche, boucle de fer.
	var strap := _torus(_head, 0.1, 0.125, Vector3(0.0, 0.12, -0.01), _m_apron)
	strap.scale = Vector3(1.0, 0.5, 1.05)
	_box(_head, Vector3(0.04, 0.04, 0.02), Vector3(0.0, 0.12, -0.13), _m_steel)
	# Orbites creuses.
	for side: float in [-1.0, 1.0]:
		_box(_head, Vector3(0.045, 0.025, 0.02), Vector3(0.045 * side, 0.2, -0.115), _m_blood)


func _build_arms() -> void:
	for side: float in [-1.0, 1.0]:
		var shoulder := _pivot(_torso, Vector3(SHOULDER.x * side, SHOULDER.y, SHOULDER.z), "Shoulder")
		_box(shoulder, Vector3(0.075, UPPER_ARM, 0.075), Vector3(0.0, -UPPER_ARM * 0.5, 0.0), _m_skin)
		var elbow := _pivot(shoulder, Vector3(0.0, -UPPER_ARM, 0.0), "Elbow")
		_box(elbow, Vector3(0.065, FOREARM, 0.065), Vector3(0.0, -FOREARM * 0.5, 0.0), _m_skin)
		# Brassard de cuir.
		_box(elbow, Vector3(0.08, 0.12, 0.08), Vector3(0.0, -FOREARM * 0.6, 0.0), _m_apron)
		var hand := _pivot(elbow, Vector3(0.0, -FOREARM - 0.04, 0.0), "Hand")
		_box(hand, Vector3(0.06, 0.07, 0.06), Vector3.ZERO, _m_skin)
		if side > 0.0:
			# Scalpel : manche court, longue lame fine vers l'avant.
			_box(hand, Vector3(0.025, 0.025, 0.1), Vector3(0.0, -0.02, -0.06), _m_apron)
			_spike(hand, Vector3(0.0, -0.02, -0.1), Vector3(0.0, -0.02, -0.36), 0.025, _m_steel)
			_hand_light = OmniLight3D.new()
			_hand_light.omni_range = 2.5
			_hand_light.light_volumetric_fog_energy = 0.0
			_hand_light.visible = false
			_hand_light.position = Vector3(0.0, -0.02, -0.25)
			hand.add_child(_hand_light)
		else:
			# Crochet de boucher : tige puis courbe pointue.
			_box(hand, Vector3(0.02, 0.2, 0.02), Vector3(0.0, -0.12, 0.0), _m_steel)
			var bend := _box(hand, Vector3(0.02, 0.1, 0.02), Vector3(0.0, -0.24, -0.04), _m_steel)
			bend.rotation.x = -0.9
			_spike(hand, Vector3(0.0, -0.27, -0.08), Vector3(0.0, -0.17, -0.14), 0.018, _m_steel)
		_arms.append(shoulder)
		_arms.append(elbow)
