extends RoomTest
## Pénitent enchaîné : patrouille, repérage, poursuite, attaque annoncée,
## esquive par la roulade, encaissement, mort.


func test_patrols_around_home() -> void:
	await make_room([], [], Vector3(-15.0, 0.0, 0.0))
	var enemy := await add_penitent(Vector3(6.0, 0.0, 0.0))
	var turned := false
	var start_facing := enemy.facing
	var min_x := 99.0
	var max_x := -99.0
	for i in 480:
		await frames(1)
		min_x = minf(min_x, enemy.global_position.x)
		max_x = maxf(max_x, enemy.global_position.x)
		turned = turned or enemy.facing != start_facing
	assert_eq(enemy.state, Penitent.State.PATROL)
	assert_true(turned, "demi-tour au bout de la patrouille")
	assert_gt(max_x - min_x, 1.5, "il marche")
	assert_gt(min_x, 6.0 - enemy.stats.patrol_range - 0.3)
	assert_lt(max_x, 6.0 + enemy.stats.patrol_range + 0.3)


func test_spots_player_then_chases() -> void:
	await make_room([], [], Vector3(0.0, 0.0, 0.0))
	var enemy := await add_penitent(Vector3(5.0, 0.0, 0.0), -1.0)
	assert_gt(await frames_until(func() -> bool: return enemy.state == Penitent.State.ALERT, 30), -1, "repéré")
	assert_gt(await frames_until(func() -> bool: return enemy.state == Penitent.State.CHASE, 60), -1, "poursuite")
	await frames(30)
	assert_lt(enemy.global_position.x, 4.9, "il approche")


func test_does_not_see_behind_or_through_walls() -> void:
	await make_room([Rect2(2.5, 0.0, 0.5, 3.0)], [], Vector3(0.0, 0.0, 0.0))
	var enemy := await add_penitent(Vector3(5.0, 0.0, 0.0), -1.0)
	var behind := await add_penitent(Vector3(-4.0, 0.0, 0.0), -1.0)
	await frames(40)
	assert_eq(enemy.state, Penitent.State.PATROL, "mur entre eux")
	assert_eq(behind.state, Penitent.State.PATROL, "le héros est dans son dos")


func test_attack_is_telegraphed_then_hits() -> void:
	await make_room([], [], Vector3(0.0, 0.0, 0.0))
	var enemy := await add_penitent(Vector3(1.6, 0.0, 0.0), -1.0)
	assert_gt(await frames_until(func() -> bool: return enemy.state == Penitent.State.WINDUP, 90), -1)
	var flashed := await frames_until(func() -> bool: return enemy.model.telegraph > 0.5, 60)
	assert_gt(flashed, -1, "éclat lumineux pendant la préparation")
	assert_eq(enemy.state, Penitent.State.WINDUP, "l'éclat précède le coup")
	assert_gt(await frames_until(func() -> bool: return enemy.state == Penitent.State.STRIKE, 60), -1)
	await frames_until(func() -> bool: return enemy.state == Penitent.State.RECOVER, 30)
	assert_almost_eq(player.health.health, player.stats.max_health - enemy.stats.attacks[0].damage, 0.01)


func test_roll_avoids_the_sweep() -> void:
	await make_room([], [], Vector3(0.0, 0.0, 0.0))
	var enemy := await add_penitent(Vector3(1.6, 0.0, 0.0), -1.0)
	# Roulade à travers lui pendant l'éclat, juste avant le coup.
	await frames_until(func() -> bool: return enemy.model.telegraph > 0.85, 150)
	player.controls.move.x = 1.0
	await press_dodge()
	player.controls.move.x = 0.0
	await frames_until(func() -> bool: return enemy.state == Penitent.State.RECOVER, 30)
	assert_almost_eq(player.health.health, player.stats.max_health, 0.01)


func test_light_hits_do_not_interrupt_windup() -> void:
	await make_room([], [], Vector3(-15.0, 0.0, 0.0))
	var enemy := await add_penitent(Vector3(6.0, 0.0, 0.0))
	enemy.target = player
	enemy._set_state(Penitent.State.WINDUP)
	enemy.take_hit(Hit.make(5.0, 1.0, 3.0, player))
	assert_eq(enemy.state, Penitent.State.WINDUP, "il encaisse sans broncher")
	enemy.take_hit(Hit.make(5.0, 1.0, 3.0, player, true))
	assert_eq(enemy.state, Penitent.State.HURT, "un coup lourd l'interrompt")


func test_hit_turns_him_around() -> void:
	await make_room([], [], Vector3(-15.0, 0.0, 0.0))
	var enemy := await add_penitent(Vector3(6.0, 0.0, 0.0), 1.0)
	player.teleport(Vector3(5.0, 0.0, 0.0))
	enemy.take_hit(Hit.make(5.0, 1.0, 2.0, player))
	assert_eq(enemy.state, Penitent.State.HURT)
	assert_eq(enemy.facing, -1.0, "tourné vers celui qui l'a frappé")


func test_does_not_walk_off_ledges() -> void:
	# Estrade de 1 m, le héros loin et caché.
	await make_room([Rect2(4.0, 0.0, 4.0, 1.0)], [], Vector3(-15.0, 0.0, 0.0))
	var enemy := await add_penitent(Vector3(6.0, 1.0, 0.0))
	enemy.stats = enemy.stats.duplicate() as EnemyStats
	enemy.stats.patrol_range = 5.0
	await frames(400)
	assert_gt(enemy.global_position.y, 0.9, "reste sur l'estrade")


func test_ignores_dead_player() -> void:
	await make_room([], [], Vector3(0.0, 0.0, 0.0))
	var enemy := await add_penitent(Vector3(4.0, 0.0, 0.0), -1.0)
	player.take_hit(Hit.make(500.0, 1.0, 0.0))
	await frames(40)
	assert_eq(enemy.state, Penitent.State.PATROL)


func test_flail_survives_long_frames() -> void:
	# Une image très longue (saccade, fenêtre déplacée) ne doit pas faire
	# diverger le ressort de la boule jusqu'à des transformées NaN.
	await make_room([], [], Vector3(-15.0, 0.0, 0.0))
	var enemy := await add_penitent(Vector3(6.0, 0.0, 0.0))
	var model := enemy.model as PenitentModel
	model._ball_target = Vector3(1.5, 2.0, 1.5)
	for i in 40:
		model._place_flail(0.4 if i % 2 == 0 else 0.15)
		model._ball_target = -model._ball_target
	assert_true(model._ball_pos.is_finite(), "boule finie")
	assert_true(model._ball_vel.is_finite(), "vitesse finie")
	assert_lt(model._ball_vel.length(), 100.0, "pas d'emballement")
	for link: Node3D in model._links:
		assert_true(link.transform.is_finite(), "maillons finis")
