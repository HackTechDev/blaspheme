extends GutTest

var model: CaptiveModel


func before_each() -> void:
	model = CaptiveModel.new()
	add_child_autofree(model)


func test_keys_interpolate_and_clamp() -> void:
	var times: Array[float] = [0.0, 0.5, 1.0]
	var values: Array[float] = [0.0, 2.0, 1.0]
	assert_eq(CaptiveModel._keys(times, values, -1.0), 0.0)
	assert_eq(CaptiveModel._keys(times, values, 0.5), 2.0)
	assert_almost_eq(CaptiveModel._keys(times, values, 0.25), 1.0, 0.001)
	assert_eq(CaptiveModel._keys(times, values, 2.0), 1.0)


func test_knee_bend_lowers_hips_by_dip() -> void:
	var dip := 0.1
	var bend := CaptiveModel._knee_bend(dip)
	# Cuisse inclinée de `bend`, tibia de -`bend` : hauteur des hanches.
	var height := (CaptiveModel.THIGH_LENGTH + CaptiveModel.SHIN_LENGTH) * cos(bend)
	assert_almost_eq(height, CaptiveModel.THIGH_LENGTH + CaptiveModel.SHIN_LENGTH - dip, 0.001)


## L'IK amène la main à la cible quand elle est à portée.
func test_arm_ik_reaches_target() -> void:
	var target := Vector3(0.3, 0.2, -0.3)
	var pose := model._solve_arms(Vector3(-0.3, 0.1, -0.1), target)
	var shoulder := model._shoulder_position(1.0)
	var upper := Basis(pose[2])
	var lower := upper * Basis(pose[3])
	var hand := shoulder + upper * Vector3(0.0, -CaptiveModel.UPPER_ARM_LENGTH, 0.0) + lower * Vector3(0.0, -CaptiveModel.FOREARM_LENGTH, 0.0)
	assert_almost_eq(hand.distance_to(target), 0.0, 0.005)


func test_poses_run_without_errors() -> void:
	for state in 6:
		model.airborne = state == 1
		model.hanging = state == 2
		model.climb_progress = 0.5 if state == 3 else -1.0
		model.roll_progress = 0.5 if state == 4 else -1.0
		model.recover_progress = 0.5 if state == 5 else -1.0
		model.move_ratio = 1.0 if state == 0 else 0.0
		model._process(1.0 / 60.0)
	assert_true(true)


## La roulade fait un tour complet : le corps est à l'endroit au début et à la fin.
func test_roll_completes_a_full_turn() -> void:
	model.roll_progress = 0.5
	model._process(1.0 / 60.0)
	var body := model.get_node("Body") as Node3D
	var mid := body.rotation.x
	assert_almost_eq(absf(wrapf(mid, -PI, PI)), PI, 0.3)
	model.roll_progress = 1.0
	model._process(1.0 / 60.0)
	assert_almost_eq(wrapf(body.rotation.x, -PI, PI), 0.0, 0.01)


## Croc rangé : il rejoint le côté (hanche droite) ; sorti : la main.
func test_sword_goes_to_side_when_unarmed() -> void:
	model.armed = false
	for i in 40:
		model._process(1.0 / 60.0)
	var side := model.sword_transform()
	assert_almost_eq(side.origin.distance_to(CaptiveModel.sword_side.origin), 0.0, 0.01)
	model.armed = true
	for i in 40:
		model._process(1.0 / 60.0)
	assert_gt(model.sword_transform().origin.distance_to(CaptiveModel.sword_side.origin), 0.2)


## Escalade : jambes bien pliées (genoux fléchis d'au moins 0,7 rad).
func test_wall_pose_bends_legs() -> void:
	model.wall_climbing = true
	model.ledge = Vector3(0.0, 2.5, -0.32)
	var knee_l := model.get_node("Body/Hips/LegL/Knee") as Node3D
	var knee_r := model.get_node("Body/Hips/LegR/Knee") as Node3D
	for i in 90:
		model.wall_travel += 0.02
		model._process(1.0 / 60.0)
		if i >= 30:
			assert_lt(maxf(knee_l.rotation.x, knee_r.rotation.x), -0.7)


## Cadence réduite (pixel-art) : la pose est tenue entre deux pas, puis
## rattrape tout le temps écoulé.
func test_animation_fps_holds_pose_between_steps() -> void:
	model.animation_fps = 12.0
	model._process(0.1)
	model.armed = false
	model._process(1.0 / 60.0)
	var held := model.sword_transform()
	for i in 3:
		model._process(1.0 / 60.0)
	assert_eq(model.sword_transform(), held, "pose tenue avant 1/12 s")
	model._process(1.0 / 60.0)
	assert_ne(model.sword_transform(), held, "pose mise à jour au pas suivant")
