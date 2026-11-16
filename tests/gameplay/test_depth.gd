extends RoomTest
## Déplacement en profondeur (flèches haut et bas, comme dans un beat'em
## all) : limites de la salle, escalade et plateformes à toute profondeur,
## coups seulement sur la même ligne.


func test_moves_in_depth_without_turning() -> void:
	await make_room()
	await settle()
	var facing := player.facing
	player.controls.depth = -1.0
	await frames(20)
	assert_lt(player.global_position.z, -0.5, "vers le fond")
	assert_eq(player.facing, facing, "toujours de profil")
	assert_almost_eq(absf(player.velocity.z), player.move_speed(), 0.01, "aussi vite que de côté")
	await frames(120)
	assert_almost_eq(player.global_position.z, room.depth_min, 0.01, "arrêté au fond")
	player.controls.depth = 1.0
	await frames(160)
	assert_almost_eq(player.global_position.z, room.depth_max, 0.01, "arrêté devant")


func test_depth_only_while_moving_freely() -> void:
	await make_room()
	await settle()
	player.armed = true
	player.controls.depth = -1.0
	await press_attack()
	var z := player.global_position.z
	await frames(10)
	assert_eq(player.state, Player.State.ATTACK)
	assert_almost_eq(player.global_position.z, z, 0.02, "pas de dérive pendant une attaque")
	player.controls.depth = 0.0


func test_climbs_wall_at_depth() -> void:
	await make_room([Rect2(2.0, 0.0, 4.0, 4.5)], [], Vector3(0.0, 0.0, -1.8))
	await settle()
	player.controls.move = Vector2(1.0, 1.0)
	assert_gt(await frames_until(func() -> bool: return player.state == Player.State.WALL, 60), -1)
	assert_almost_eq(player.global_position.z, -1.8, 0.02)
	assert_gt(await frames_until(func() -> bool: return player.is_grounded() and player.global_position.y > 4.0, 600), -1, "hissé en haut")
	player.controls.move = Vector2.ZERO
	assert_almost_eq(player.global_position.z, -1.8, 0.02, "à la même profondeur")


func test_lands_on_platform_at_depth() -> void:
	await make_room([], [Rect2(-1.0, 1.0, 3.0, 0.25)], Vector3(0.0, 2.5, -2.4))
	await settle()
	assert_almost_eq(player.global_position.y, 1.25, 0.05, "la plateforme couvre toute la profondeur")


func test_hits_only_on_same_line() -> void:
	await make_room()
	player.armed = true
	await settle()
	var off := make_passive(await add_penitent(Vector3(1.3, 0.0, 0.9)))
	await press_attack()
	await frames_until(func() -> bool: return player.attack_kind() == -1, 60)
	assert_almost_eq(off.health.health, off.stats.max_health, 0.01, "décalé en profondeur : manqué")
	off.global_position.z = 0.2
	await frames(30)
	await press_attack()
	await frames_until(func() -> bool: return player.attack_kind() == -1, 60)
	assert_lt(off.health.health, off.stats.max_health, "sur la même ligne : touché")


func test_enemy_lines_up_before_attacking() -> void:
	await make_room()
	await settle()
	var enemy := await add_penitent(Vector3(1.6, 0.0, -1.5), -1.0)
	assert_gt(await frames_until(func() -> bool: return enemy.state == Enemy.State.WINDUP, 300), -1)
	assert_lt(absf(enemy.global_position.z - player.global_position.z), Enemy.LANE, "sur la ligne du héros")
	await frames_until(func() -> bool: return enemy.state == Enemy.State.RECOVER, 90)
	assert_lt(player.health.health, player.stats.max_health)


func test_sidestep_dodges_sweep() -> void:
	await make_room()
	await settle()
	var enemy := await add_penitent(Vector3(1.6, 0.0, 0.0), -1.0)
	await frames_until(func() -> bool: return enemy.state == Enemy.State.WINDUP, 90)
	player.controls.depth = 1.0
	await frames_until(func() -> bool: return enemy.state == Enemy.State.RECOVER, 90)
	player.controls.depth = 0.0
	assert_almost_eq(player.health.health, player.stats.max_health, 0.01, "pas de côté en profondeur")


func test_keys() -> void:
	var keys := func(action: StringName) -> Array:
		var found := []
		for e in InputMap.action_get_events(action):
			if e is InputEventKey:
				found.append((e as InputEventKey).physical_keycode)
		return found
	assert_eq(keys.call(&"move_up"), [KEY_S], "monter : S")
	assert_eq(keys.call(&"move_down"), [KEY_X], "descendre : X")
	assert_eq(keys.call(&"depth_back"), [KEY_UP], "vers le fond : flèche haut")
	assert_eq(keys.call(&"depth_front"), [KEY_DOWN], "vers l'avant : flèche bas")


## En poursuite, l'ennemi suit le héros en profondeur aussi vite que lui,
## même un Pénitent (lent de côté) face à un héros qui court.
func test_enemy_follows_depth_as_fast_as_hero() -> void:
	await make_room()
	var enemy := await add_penitent(Vector3(3.5, 0.0, 0.0))
	await settle()
	player.running = true
	await frames_until(func() -> bool: return enemy.state == Enemy.State.CHASE, 120)
	enemy.stats = enemy.stats.duplicate()
	enemy.stats.attacks = []
	player.controls.depth = -1.0
	var max_gap := 0.0
	var top_speed := 0.0
	for i in 40:
		await frames(1)
		max_gap = maxf(max_gap, absf(enemy.global_position.z - player.global_position.z))
		top_speed = maxf(top_speed, absf(enemy.velocity.z))
	assert_lt(player.global_position.z, -1.5, "le héros a couru vers le fond")
	assert_lt(max_gap, 0.6, "l'ennemi reste près de sa ligne")
	assert_almost_eq(top_speed, player.move_speed(), 0.3, "à la vitesse du héros")
