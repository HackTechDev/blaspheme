extends RoomTest
## Coups reçus par le héros : dégâts, recul, invulnérabilité, roulade, mort
## et réapparition.


func test_hit_hurts_and_knocks_back() -> void:
	await make_room()
	await settle()
	watch_signals(player)
	assert_true(player.take_hit(Hit.make(20.0, 1.0, 0.0)))
	assert_almost_eq(player.health.health, player.stats.max_health - 20.0, 0.01)
	assert_eq(player.state, Player.State.HURT)
	assert_gt(player.velocity.x, 0.0, "repoussé dans le sens du coup")
	assert_signal_emitted(player, "hurt")
	assert_true(player.is_invulnerable())
	assert_false(player.take_hit(Hit.make(20.0, 1.0, 0.0)), "invulnérable juste après")
	await frames(ceili(player.stats.hurt_invulnerability * 60.0) + 2)
	assert_false(player.is_invulnerable())
	assert_eq(player.state, Player.State.GROUND, "contrôle rendu")
	assert_true(player.take_hit(Hit.make(20.0, -1.0, 0.0)))


func test_hit_interrupts_attack() -> void:
	await make_room()
	player.armed = true
	await settle()
	await press_attack()
	player.take_hit(Hit.make(10.0, -1.0, 0.0))
	assert_eq(player.attack_kind(), -1)
	assert_eq(player.state, Player.State.HURT)


func test_roll_iframes_avoid_hit() -> void:
	await make_room()
	await settle()
	await press_dodge()
	await frames(4)
	assert_false(player.take_hit(Hit.make(20.0, 1.0, 0.0)))
	assert_almost_eq(player.health.health, player.stats.max_health, 0.01)


func test_death_then_respawn_at_start() -> void:
	await make_room()
	await settle()
	var start := player.global_position
	player.teleport(Vector3(6.0, 0.5, 0.0))
	await settle()
	watch_signals(player)
	watch_signals(EventBus)
	player.take_hit(Hit.make(500.0, 1.0, 0.0))
	assert_true(player.is_dead())
	assert_signal_emitted(player, "died")
	assert_false(player.take_hit(Hit.make(10.0, 1.0, 0.0)), "plus de coups une fois mort")
	await frames(ceili(player.stats.death_time * 60.0) + 2)
	assert_signal_emitted(EventBus, "player_died", "fondu au noir")
	await frames(ceili(Room.RESPAWN_FADE * 60.0) + 2)
	assert_signal_emitted(player, "respawned")
	assert_false(player.is_dead())
	assert_almost_eq(player.global_position.x, start.x, 0.05)
	assert_almost_eq(player.health.health, player.stats.max_health, 0.01)


func test_respawn_resets_enemies() -> void:
	await make_room([], [], Vector3(-6.0, 0.0, 0.0))
	await settle()
	var enemy := await add_penitent(Vector3(6.0, 0.0, 0.0))
	enemy.take_hit(Hit.make(500.0, 1.0, 3.0))
	assert_true(enemy.is_dead())
	player.take_hit(Hit.make(500.0, 1.0, 0.0))
	await frames(ceili((player.stats.death_time + Room.RESPAWN_FADE) * 60.0) + 4)
	assert_false(enemy.is_dead())
	assert_almost_eq(enemy.health.health, enemy.stats.max_health, 0.01)
	assert_almost_eq(enemy.global_position.x, 6.0, 0.05)
	assert_eq(enemy.collision_layer, Penitent.LAYER_ENEMIES)
