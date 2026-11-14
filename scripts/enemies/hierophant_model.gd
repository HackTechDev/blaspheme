class_name HierophantModel
extends EnemyModel
## Modèle 3D procédural du Hiérophante : prêtre de l'Ordre, grand et
## décharné, longue soutane rouge sombre qui traîne au sol (il glisse plus
## qu'il ne marche), haut col raide, poitrine, crâne et avant-bras nus
## couverts de scarifications géométriques (losanges, triangles), éventail
## de clous de fer planté derrière la tête.
##
## Attaques (indices de `EnemyStats.attacks`) : 0 revers de la main (de
## près, parable), 1 invocation de chaînes sous le héros (bras levés puis
## abattus, imparable) ; les scarifications s'allument pendant l'annonce.

const HIP_HEIGHT := 0.98
const SHOULDER := Vector3(0.22, 0.56, 0.0)
const UPPER_ARM := 0.33
const FOREARM := 0.32

@export var robe_color := Color(0.27, 0.05, 0.06)
@export var trim_color := Color(0.62, 0.55, 0.42)
@export var skin_color := Color(0.8, 0.74, 0.7)
@export var scar_color := Color(0.36, 0.06, 0.07)
@export var iron_color := Color(0.3, 0.29, 0.31)

var _body: Node3D
var _hips: Node3D
var _robe: Node3D
var _torso: Node3D
var _head: Node3D
## [épaule G, coude G, épaule D, coude D]
var _arms: Array[Node3D] = []
var _glow_light: OmniLight3D
var _phase := 0.0

var _m_robe: StandardMaterial3D
var _m_trim: StandardMaterial3D
var _m_skin: StandardMaterial3D
var _m_scar: StandardMaterial3D
var _m_iron: StandardMaterial3D


class Pose:
	var hips_y := HIP_HEIGHT
	var lean := 0.1
	var head := 0.1
	var twist := 0.0
	## Balancement de la soutane (avant +).
	var robe := 0.0
	## Épaules (x : avant +, y : écart) et coudes (x : avant +), G puis D.
	var shoulder_l := Vector2(0.25, -0.1)
	var shoulder_r := Vector2(0.25, 0.1)
	var elbow := Vector2(0.9, 0.9)
	var rate := 8.0


func _build() -> void:
	_m_robe = _mat(robe_color, 0.85)
	_m_trim = _mat(trim_color, 0.7)
	_m_skin = _mat(skin_color, 0.7)
	_m_scar = _mat(scar_color, 0.6)
	_m_scar.emission_enabled = true
	_m_scar.emission = UNPARRYABLE_COLOR
	_m_scar.emission_energy_multiplier = 0.0
	_m_iron = _mat(iron_color, 0.55, 0.7)
	_flash_materials = [_m_robe, _m_skin, _m_trim]
	_body = _pivot(self, Vector3.ZERO, "Body")
	_hips = _pivot(_body, Vector3(0.0, HIP_HEIGHT, 0.0), "Hips")
	_build_robe()
	_build_torso()
	_build_head()
	_build_arms()
	_glow_light = OmniLight3D.new()
	_glow_light.omni_range = 3.0
	_glow_light.light_volumetric_fog_energy = 0.0
	_glow_light.position = Vector3(0.0, 0.45, -0.4)
	_glow_light.visible = false
	_torso.add_child(_glow_light)
	stun_mark_height = 1.55


func _reset_pose() -> void:
	_apply_pose(Pose.new(), 1.0)


func _animate(delta: float) -> void:
	_m_scar.emission = telegraph_color
	_m_scar.emission_energy_multiplier = 1.0 * telegraph
	_glow_light.light_color = telegraph_color
	_glow_light.light_energy = 2.5 * telegraph
	_glow_light.visible = telegraph > 0.01
	var pose := Pose.new()
	pose.head = -0.05 if alert else 0.35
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
			_pose_invoke(pose, attack_phase)
		else:
			_pose_backhand(pose, attack_phase)
	else:
		_pose_idle(pose, delta)
	_apply_pose(pose, 1.0 - exp(-pose.rate * delta))


# --- Poses -----------------------------------------------------------------

## Il glisse : léger balancement, soutane qui suit, mains jointes devant lui.
func _pose_idle(p: Pose, delta: float) -> void:
	var r := clampf(move_ratio, 0.0, 1.0)
	_phase += delta * (1.5 + 5.0 * r)
	p.hips_y = HIP_HEIGHT + 0.015 * sin(_phase * 2.0) * r + 0.01 * sin(_time * 1.2)
	p.robe = 0.12 * r + 0.04 * sin(_phase)
	p.lean = 0.1 + 0.03 * sin(_time * 0.9)
	p.twist = 0.06 * sin(_phase) * r
	p.shoulder_l = Vector2(0.45, -0.05)
	p.shoulder_r = Vector2(0.45, 0.05)
	p.elbow = Vector2(1.1, 1.1)


## Revers : main droite ramenée derrière, puis balayée devant lui.
func _pose_backhand(p: Pose, phase: float) -> void:
	var i := clampi(floori(phase), 0, 2)
	var u := clampf(phase - float(i), 0.0, 1.0)
	var w := 1.0 - (1.0 - u) * (1.0 - u) if i == 1 else smoothstep(0.0, 1.0, u)
	var shoulder: Array[float] = [0.45, -0.9, 1.5, 0.5]
	var spread: Array[float] = [0.05, 0.7, -0.15, 0.1]
	var elbows: Array[float] = [1.1, 0.6, 0.1, 0.8]
	var twists: Array[float] = [0.0, 0.6, -0.5, -0.1]
	p.shoulder_r = Vector2(lerpf(shoulder[i], shoulder[i + 1], w), lerpf(spread[i], spread[i + 1], w))
	p.elbow.y = lerpf(elbows[i], elbows[i + 1], w)
	p.twist = lerpf(twists[i], twists[i + 1], w)
	p.lean = 0.1 + 0.2 * float(i == 1) * w
	p.robe = -0.1 * w if i == 1 else 0.0
	p.shoulder_l = Vector2(0.2, -0.3)
	p.head = -0.05
	p.rate = 26.0 if i == 1 else 14.0


## Invocation : bras levés au-dessus de la tête, tête renversée, puis
## abattus vers le sol devant lui (les chaînes jaillissent).
func _pose_invoke(p: Pose, phase: float) -> void:
	var i := clampi(floori(phase), 0, 2)
	var u := clampf(phase - float(i), 0.0, 1.0)
	var w := 1.0 - (1.0 - u) * (1.0 - u) if i == 1 else smoothstep(0.0, 1.0, u)
	var arms: Array[float] = [0.45, 2.9, 0.7, 0.45]
	var spread: Array[float] = [0.05, 0.35, 0.25, 0.05]
	var elbows: Array[float] = [1.1, 0.15, 0.1, 1.0]
	var leans: Array[float] = [0.1, -0.15, 0.45, 0.15]
	var heads: Array[float] = [0.0, -0.5, 0.3, 0.05]
	var arm := lerpf(arms[i], arms[i + 1], w)
	var s := lerpf(spread[i], spread[i + 1], w)
	p.shoulder_l = Vector2(arm, -s)
	p.shoulder_r = Vector2(arm, s)
	p.elbow = Vector2.ONE * lerpf(elbows[i], elbows[i + 1], w)
	p.lean = lerpf(leans[i], leans[i + 1], w)
	p.head = lerpf(heads[i], heads[i + 1], w)
	p.hips_y = HIP_HEIGHT - 0.06 * float(i >= 1) * (w if i == 1 else 1.0 - w * float(i == 2))
	p.robe = -0.05 + 0.15 * float(i == 1) * w
	p.rate = 28.0 if i == 1 else 10.0


func _pose_hurt(p: Pose, t: float) -> void:
	var k := 1.0 - smoothstep(0.3, 1.0, t)
	p.lean = 0.1 - 0.35 * k
	p.head = 0.1 - 0.5 * k
	p.robe = -0.15 * k
	p.shoulder_l = Vector2(-0.3 * k, -0.5)
	p.shoulder_r = Vector2(-0.3 * k, 0.5)
	p.rate = 20.0


## Paré : rejeté en arrière, bras écartés.
func _pose_stagger(p: Pose, t: float) -> void:
	var k := 1.0 - smoothstep(0.5, 1.0, t)
	p.lean = 0.1 - 0.6 * k
	p.head = -0.6 * k
	p.robe = -0.25 * k
	p.shoulder_l = Vector2(-0.5 * k, -1.0 * k)
	p.shoulder_r = Vector2(-0.8 * k, 1.0 * k)
	p.elbow = Vector2(0.3, 0.3)
	p.rate = 16.0


## Étourdi : effondré à genoux dans sa soutane, tête basse.
func _pose_stunned(p: Pose, t: float) -> void:
	var kneel := smoothstep(0.0, 0.35, t)
	p.hips_y = lerpf(HIP_HEIGHT, 0.5, kneel)
	p.lean = 0.35 + 0.08 * sin(_time * 2.0)
	p.head = 0.8
	p.twist = 0.1 * sin(_time * 1.5)
	p.shoulder_l = Vector2(0.1, -0.15)
	p.shoulder_r = Vector2(0.1, 0.15)
	p.elbow = Vector2(0.2, 0.2)
	p.rate = 9.0


## Mort : s'affaisse à genoux, puis face contre terre.
func _pose_dead(p: Pose, t: float) -> void:
	var kneel := smoothstep(0.0, 0.5, t)
	var fall := smoothstep(0.5, 1.2, t)
	p.hips_y = lerpf(HIP_HEIGHT, 0.45, kneel) - 0.15 * fall
	p.lean = 0.3 + 1.1 * fall
	p.head = 0.6
	p.shoulder_l = Vector2(0.5 + 0.9 * fall, -0.3)
	p.shoulder_r = Vector2(0.5 + 0.9 * fall, 0.3)
	p.elbow = Vector2(0.2, 0.2)
	p.rate = 7.0


func _apply_pose(p: Pose, w: float) -> void:
	_hips.position.y = lerpf(_hips.position.y, p.hips_y, w)
	# La soutane reste au sol : elle s'écrase quand il s'agenouille.
	_robe.scale.y = lerpf(_robe.scale.y, clampf(p.hips_y / HIP_HEIGHT, 0.3, 1.1), w)
	_robe.rotation.x = lerp_angle(_robe.rotation.x, -p.robe, w)
	_torso.rotation = _torso.rotation.lerp(Vector3(-p.lean, p.twist, 0.0), w)
	_head.rotation.x = lerp_angle(_head.rotation.x, -p.head + 0.5 * p.lean, w)
	_arms[0].rotation = _arms[0].rotation.lerp(Vector3(p.shoulder_l.x, 0.0, p.shoulder_l.y), w)
	_arms[1].rotation.x = lerp_angle(_arms[1].rotation.x, p.elbow.x, w)
	_arms[2].rotation = _arms[2].rotation.lerp(Vector3(p.shoulder_r.x, 0.0, p.shoulder_r.y), w)
	_arms[3].rotation.x = lerp_angle(_arms[3].rotation.x, p.elbow.y, w)


# --- Construction ----------------------------------------------------------

## Soutane : cône tronqué du bassin au sol (pivot au sol), avec un ourlet
## clair.
func _build_robe() -> void:
	_robe = _pivot(_body, Vector3.ZERO, "Robe")
	_cylinder(_robe, 0.2, 0.36, HIP_HEIGHT, Vector3(0.0, HIP_HEIGHT * 0.5, 0.0), _m_robe)
	var hem := _torus(_robe, 0.33, 0.37, Vector3(0.0, 0.03, 0.0), _m_trim)
	hem.scale = Vector3(1.0, 0.6, 1.0)
	# Étole claire qui pend devant, frappée de losanges.
	_box(_robe, Vector3(0.12, HIP_HEIGHT - 0.1, 0.02), Vector3(0.0, HIP_HEIGHT * 0.5 + 0.05, -0.29), _m_trim)
	for k in 3:
		var mark := _box(_robe, Vector3(0.06, 0.06, 0.01), Vector3(0.0, 0.3 + 0.22 * k, -0.305), _m_scar)
		mark.rotation.z = PI / 4.0


func _build_torso() -> void:
	_torso = _pivot(_hips, Vector3.ZERO, "Torso")
	# Haut de la soutane, ouvert en V sur la poitrine scarifiée.
	_box(_torso, Vector3(0.42, 0.62, 0.26), Vector3(0.0, 0.31, 0.0), _m_robe)
	_box(_torso, Vector3(0.18, 0.32, 0.02), Vector3(0.0, 0.42, -0.13), _m_skin)
	# Scarifications de la poitrine : losange et deux triangles.
	_scar_diamond(_torso, Vector3(0.0, 0.44, -0.142), 0.11)
	for side: float in [-1.0, 1.0]:
		var line := _box(_torso, Vector3(0.11, 0.012, 0.01), Vector3(0.045 * side, 0.32, -0.142), _m_scar)
		line.rotation.z = 0.6 * side
	# Haut col raide.
	var collar := _cylinder(_torso, 0.13, 0.15, 0.14, Vector3(0.0, 0.66, 0.0), _m_robe)
	collar.scale = Vector3(1.0, 1.0, 0.9)
	_torus(_torso, 0.13, 0.155, Vector3(0.0, 0.73, 0.0), _m_trim)
	# Ceinture de cuir clouté.
	var belt := _torus(_torso, 0.21, 0.24, Vector3(0.0, 0.05, 0.0), _m_iron)
	belt.scale = Vector3(1.0, 1.0, 0.7)


func _build_head() -> void:
	_head = _pivot(_torso, Vector3(0.0, 0.72, -0.02), "Head")
	var skull := _sphere(_head, 0.12, Vector3(0.0, 0.15, -0.01), _m_skin)
	skull.scale = Vector3(0.9, 1.25, 1.0)
	# Crâne scarifié : losange au front, lignes sur les tempes.
	_scar_diamond(_head, Vector3(0.0, 0.23, -0.12), 0.05)
	for side: float in [-1.0, 1.0]:
		var line := _box(_head, Vector3(0.01, 0.1, 0.05), Vector3(0.105 * side, 0.2, -0.02), _m_scar)
		line.rotation.x = 0.3
		# Yeux enfoncés, sombres.
		_box(_head, Vector3(0.04, 0.02, 0.02), Vector3(0.04 * side, 0.14, -0.11), _m_scar)
	# Éventail de clous de fer planté derrière la tête.
	for k in 7:
		var a := lerpf(-1.1, 1.1, float(k) / 6.0)
		var dir := Vector3(sin(a), cos(a), 0.25).normalized()
		var base := Vector3(0.0, 0.17, 0.1)
		_spike(_head, base + dir * 0.06, base + dir * (0.3 if k % 2 == 0 else 0.22), 0.018, _m_iron)


func _build_arms() -> void:
	for side: float in [-1.0, 1.0]:
		var shoulder := _pivot(_torso, Vector3(SHOULDER.x * side, SHOULDER.y, SHOULDER.z), "Shoulder")
		# Manche large de la soutane.
		_cylinder(shoulder, 0.06, 0.09, UPPER_ARM, Vector3(0.0, -UPPER_ARM * 0.5, 0.0), _m_robe)
		var elbow := _pivot(shoulder, Vector3(0.0, -UPPER_ARM, 0.0), "Elbow")
		_box(elbow, Vector3(0.065, FOREARM, 0.065), Vector3(0.0, -FOREARM * 0.5, 0.0), _m_skin)
		# Scarifications de l'avant-bras : chevrons.
		for k in 2:
			var chevron := _box(elbow, Vector3(0.07, 0.012, 0.01), Vector3(0.0, -0.1 - 0.08 * k, -0.035), _m_scar)
			chevron.rotation.z = 0.5 * side
		# Main longue, anneaux de fer.
		_box(elbow, Vector3(0.06, 0.12, 0.04), Vector3(0.0, -FOREARM - 0.06, 0.0), _m_skin)
		_box(elbow, Vector3(0.065, 0.02, 0.045), Vector3(0.0, -FOREARM - 0.08, 0.0), _m_iron)
		_arms.append(shoulder)
		_arms.append(elbow)


## Losange de scarification (quatre traits) centré en `at`, dans le plan XY.
func _scar_diamond(parent: Node3D, at: Vector3, size: float) -> void:
	for k in 4:
		var a := PI / 4.0 + PI / 2.0 * k
		var line := _box(parent, Vector3(size * 1.1, 0.012, 0.01), at + Vector3(cos(a), sin(a), 0.0) * size * 0.5, _m_scar)
		line.rotation.z = a + PI / 2.0
