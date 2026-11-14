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
