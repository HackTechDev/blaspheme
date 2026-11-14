extends RoomTest
## Course, saut, chute et réception (M1).


func test_lands_on_floor() -> void:
	await make_room([], [], Vector3(0.0, 1.0, 0.0))
	await settle()
	assert_true(player.is_grounded())
	assert_almost_eq(player.global_position.y, 0.0, 0.05)


func test_runs_right_then_stops() -> void:
	await make_room()
	await settle()
	player.controls.move.x = 1.0
	await frames(60)
	assert_gt(player.global_position.x, 4.0, "une seconde de course : plus de 4 m")
	assert_almost_eq(player.velocity.x, player.stats.run_speed, 0.01)
	assert_eq(player.facing, 1.0)
	player.controls.move.x = 0.0
	await frames(10)
	assert_almost_eq(player.velocity.x, 0.0, 0.001, "freinage en moins de 0,2 s")


func test_turns_to_face_left() -> void:
	await make_room()
	await settle()
	player.controls.move.x = -1.0
	await frames(20)
	assert_eq(player.facing, -1.0)
	var visual := player.get_node("Visual") as Node3D
	# Modèle tourné vers -X : son axe avant (-Z local) pointe vers -X.
	var forward := -visual.global_basis.z
	assert_almost_eq(forward.x, -1.0, 0.01)


func test_full_jump_reaches_jump_height() -> void:
	await make_room()
	await settle()
	player.controls.jump = true
	var top := 0.0
	for i in 60:
		await frames(1)
		top = maxf(top, player.global_position.y)
	player.controls.jump = false
	assert_almost_eq(top, player.stats.jump_height, 0.15)


func test_short_hop_when_released_early() -> void:
	await make_room()
	await settle()
	await press_jump(3)
	var top := 0.0
	for i in 40:
		await frames(1)
		top = maxf(top, player.global_position.y)
	assert_lt(top, player.stats.jump_height * 0.5, "saut court nettement plus bas")
	assert_gt(top, 0.2)


## Saut accordé juste après avoir quitté le bord (« coyote time »).
func test_coyote_jump_after_leaving_edge() -> void:
	# Corniche : dessus à 0 jusqu'à x = 2, vide au-delà (sol à -6).
	await make_room([Rect2(-20.0, -8.0, 60.0, 2.0)], [], Vector3(0.0, 0.0, 0.0), Rect2(-20.0, -2.0, 22.0, 2.0))
	await settle()
	player.controls.move.x = 1.0
	await frames_until(func() -> bool: return not player.is_grounded(), 60)
	await frames(2)
	watch_signals(player)
	await press_jump(10)
	assert_signal_emitted(player, "jumped")


func test_no_jump_long_after_leaving_edge() -> void:
	await make_room([Rect2(-20.0, -8.0, 60.0, 2.0)], [], Vector3(0.0, 0.0, 0.0), Rect2(-20.0, -2.0, 22.0, 2.0))
	await settle()
	player.controls.move.x = 1.0
	await frames_until(func() -> bool: return not player.is_grounded(), 60)
	await frames(15)
	watch_signals(player)
	await press_jump(2)
	assert_signal_not_emitted(player, "jumped")


## Un saut demandé juste avant de toucher le sol part dès la réception.
func test_jump_buffered_before_landing() -> void:
	await make_room([], [], Vector3(0.0, 1.5, 0.0))
	await frames_until(func() -> bool: return player.global_position.y < 0.3, 60)
	watch_signals(player)
	player.controls.jump = true
	await frames(12)
	assert_signal_emitted(player, "jumped")
	assert_gt(player.global_position.y, 0.3)
	player.controls.jump = false


func test_heavy_landing_from_high_fall() -> void:
	await make_room([], [], Vector3(0.0, 7.0, 0.0))
	watch_signals(player)
	await frames_until(func() -> bool: return player.state == Player.State.RECOVER, 120)
	assert_signal_emitted_with_parameters(player, "landed", [true])
	# Pas de contrôle pendant la récupération.
	player.controls.move.x = 1.0
	await frames(10)
	assert_almost_eq(player.global_position.x, 0.0, 0.05)
	await frames(30)
	assert_true(player.is_grounded())
	await frames(10)
	assert_gt(player.global_position.x, 0.2)


func test_light_landing_keeps_control() -> void:
	await make_room([], [], Vector3(0.0, 1.0, 0.0))
	watch_signals(player)
	await settle()
	assert_signal_emitted_with_parameters(player, "landed", [false])


func test_cannot_run_through_wall() -> void:
	await make_room([Rect2(3.0, 0.0, 1.0, 5.0)])
	await settle()
	player.controls.move.x = 1.0
	await frames(60)
	assert_lt(player.global_position.x, 3.0 - Player.RADIUS + 0.02)
	assert_almost_eq(player.global_position.z, 0.0, 0.0001, "reste sur le plan de jeu")


## Le demi-tour est progressif et passe face à la caméra (+Z), jamais de dos.
func test_turn_is_gradual_and_faces_camera() -> void:
	await make_room()
	await settle()
	var visual := player.get_node("Visual") as Node3D
	player.controls.move.x = -1.0
	await frames(3)
	var early := -visual.global_basis.z
	assert_gt(early.x, -0.9, "pas encore tourné après 3 images")
	var toward_camera := 0.0
	for i in 30:
		await frames(1)
		var forward := -visual.global_basis.z
		toward_camera = maxf(toward_camera, forward.z)
		assert_gt(forward.z, -0.05, "jamais de dos à la caméra")
	assert_gt(toward_camera, 0.95, "passe face à la caméra")
	assert_almost_eq((-visual.global_basis.z).x, -1.0, 0.01)


## Pendant le demi-tour, le héros reste face à la caméra assez longtemps
## pour qu'on voie son visage (au moins 0,15 s à moins de 25° de face).
func test_turn_shows_face_to_camera() -> void:
	await make_room()
	await settle()
	var visual := player.get_node("Visual") as Node3D
	player.controls.move.x = -1.0
	var facing_camera := 0
	for i in 40:
		await frames(1)
		if (-visual.global_basis.z).z > cos(deg_to_rad(25.0)):
			facing_camera += 1
	assert_gte(facing_camera, 9)


## Repartir dans l'autre sens pendant le demi-tour : retour sans à-coup.
func test_turn_cancelled_midway_returns_smoothly() -> void:
	await make_room()
	await settle()
	var visual := player.get_node("Visual") as Node3D
	player.controls.move.x = -1.0
	await frames(5)
	player.controls.move.x = 1.0
	var previous := (-visual.global_basis.z).x
	for i in 30:
		await frames(1)
		var x := (-visual.global_basis.z).x
		assert_lt(absf(x - previous), 0.35, "pas de saut d'orientation")
		previous = x
	assert_almost_eq(previous, 1.0, 0.01)


## Demi-tour en pleine course : dérapage avant de repartir dans l'autre sens.
func test_reversal_skids_before_running_back() -> void:
	await make_room()
	await settle()
	player.controls.move.x = 1.0
	await frames(30)
	player.controls.move.x = -1.0
	await frames(5)
	assert_gt(player.velocity.x, 0.0, "encore sur sa lancée")
	await frames(20)
	assert_almost_eq(player.velocity.x, -player.stats.run_speed, 0.01)
