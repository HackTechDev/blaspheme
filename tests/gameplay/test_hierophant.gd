extends RoomTest
## Hiérophante : garde ses distances, chaînes sous le héros (annonce rouge au
## sol, imparable), revers parable de près.


func _eruptions() -> Array[Node]:
	return room.find_children("*", "ChainEruption", true, false)


func test_keeps_distance() -> void:
	await make_room([], [], Vector3(0.0, 0.0, 0.0))
	var enemy := await add_hierophant(Vector3(2.5, 0.0, 0.0), -1.0)
	# Pas de chaînes pendant ce test.
	enemy.stats = enemy.stats.duplicate() as EnemyStats
	enemy.stats.attacks = [enemy.stats.attacks[0]]
	await frames(150)
	assert_gt(enemy.global_position.x, 3.5, "il recule")
	assert_eq(enemy.facing, -1.0, "sans tourner le dos")


func test_chains_erupt_where_player_stood() -> void:
	await make_room([], [], Vector3(0.0, 0.0, 0.0))
	var enemy := await add_hierophant(Vector3(6.0, 0.0, 0.0), -1.0)
	assert_gt(await frames_until(func() -> bool: return _eruptions().size() > 0, 150), -1, "signe au sol")
	assert_eq(enemy.attack_index, 1)
	assert_eq(enemy.model.telegraph_color, EnemyModel.UNPARRYABLE_COLOR)
	var glyph := _eruptions()[0] as ChainEruption
	assert_almost_eq(glyph.global_position.x, player.global_position.x, 0.05)
	assert_almost_eq(glyph.global_position.y, 0.0, 0.05, "posé au sol")
	await frames_until(func() -> bool: return enemy.state == Enemy.State.RECOVER, 90)
	assert_almost_eq(player.health.health, player.stats.max_health - enemy.stats.attacks[1].damage, 0.01, "resté dessus")


func test_stepping_out_avoids_chains() -> void:
	await make_room([], [], Vector3(0.0, 0.0, 0.0))
	var enemy := await add_hierophant(Vector3(6.0, 0.0, 0.0), -1.0)
	await frames_until(func() -> bool: return _eruptions().size() > 0, 150)
	player.controls.move.x = -1.0
	await frames_until(func() -> bool: return enemy.state == Enemy.State.RECOVER, 90)
	player.controls.move.x = 0.0
	assert_almost_eq(player.health.health, player.stats.max_health, 0.01)


func test_hit_cancels_invocation() -> void:
	await make_room([], [], Vector3(0.0, 0.0, 0.0))
	var enemy := await add_hierophant(Vector3(6.0, 0.0, 0.0), -1.0)
	await frames_until(func() -> bool: return _eruptions().size() > 0, 150)
	enemy.take_hit(Hit.make(5.0, 1.0, 2.0, player))
	assert_eq(enemy.state, Enemy.State.HURT)
	await frames(40)
	assert_eq(_eruptions().size(), 0, "le signe s'éteint")
	assert_almost_eq(player.health.health, player.stats.max_health, 0.01)


func test_backhand_is_parryable() -> void:
	await make_room()
	player.armed = true
	await settle()
	var enemy := await add_hierophant(Vector3(1.2, 0.0, 0.0), -1.0)
	assert_gt(await frames_until(func() -> bool: return enemy.state == Enemy.State.WINDUP, 90), -1)
	assert_eq(enemy.attack_index, 0, "revers de près")
	await frames_until(func() -> bool: return enemy.model.telegraph >= 0.75, 60)
	await press_parry()
	assert_gt(await frames_until(func() -> bool: return enemy.state == Enemy.State.STAGGER, 30), -1)
	assert_almost_eq(player.health.health, player.stats.max_health, 0.01)
