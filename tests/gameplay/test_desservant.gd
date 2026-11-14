extends RoomTest
## Desservant : rapide, taillade parable, ruée imparable, sans résistance aux
## coups pendant ses attaques.


func test_chases_fast() -> void:
	await make_room([], [], Vector3(0.0, 0.0, 0.0))
	var enemy := await add_desservant(Vector3(7.0, 0.0, 0.0), -1.0)
	await frames_until(func() -> bool: return enemy.state == Enemy.State.CHASE, 60)
	await frames(40)
	assert_lt(enemy.global_position.x, 5.5, "bien plus vif que le Pénitent")


func test_rush_is_red_and_unparryable() -> void:
	await make_room()
	player.armed = true
	await settle()
	var enemy := await add_desservant(Vector3(3.3, 0.0, 0.0), -1.0)
	assert_gt(await frames_until(func() -> bool: return enemy.state == Enemy.State.WINDUP, 90), -1)
	assert_eq(enemy.attack_index, 1, "ruée de loin")
	assert_false(enemy.attack.parryable)
	await frames_until(func() -> bool: return enemy.model.telegraph >= 0.8, 60)
	assert_eq(enemy.model.telegraph_color, EnemyModel.UNPARRYABLE_COLOR, "annonce rouge")
	await press_parry()
	await frames_until(func() -> bool: return enemy.state == Enemy.State.RECOVER, 60)
	assert_almost_eq(player.health.health, player.stats.max_health - enemy.stats.attacks[1].damage, 0.01, "la parade ne sert à rien")


func test_rush_can_be_rolled_through() -> void:
	await make_room()
	await settle()
	var enemy := await add_desservant(Vector3(3.3, 0.0, 0.0), -1.0)
	await frames_until(func() -> bool: return enemy.state == Enemy.State.WINDUP and enemy.model.telegraph >= 0.6, 120)
	player.controls.move.x = 1.0
	await press_dodge()
	player.controls.move.x = 0.0
	await frames_until(func() -> bool: return enemy.state == Enemy.State.RECOVER, 60)
	assert_almost_eq(player.health.health, player.stats.max_health, 0.01)


func test_slash_is_parryable() -> void:
	await make_room()
	player.armed = true
	await settle()
	var enemy := await add_desservant(Vector3(1.1, 0.0, 0.0), -1.0)
	assert_gt(await frames_until(func() -> bool: return enemy.state == Enemy.State.WINDUP, 90), -1)
	assert_eq(enemy.attack_index, 0, "taillade de près")
	await frames_until(func() -> bool: return enemy.model.telegraph >= 0.75, 60)
	await press_parry()
	assert_gt(await frames_until(func() -> bool: return enemy.state == Enemy.State.STAGGER, 30), -1)
	assert_almost_eq(player.health.health, player.stats.max_health, 0.01)


func test_light_hit_interrupts_windup() -> void:
	await make_room([], [], Vector3(-15.0, 0.0, 0.0))
	var enemy := await add_desservant(Vector3(6.0, 0.0, 0.0))
	enemy.target = player
	enemy._start_attack(0)
	enemy.take_hit(Hit.make(5.0, 1.0, 3.0, player))
	assert_eq(enemy.state, Enemy.State.HURT, "pas de résistance pendant l'attaque")
	assert_null(enemy.attack)


## Le héros le traverse : trop près, il recule avant d'attaquer.
func test_backs_off_when_on_top_of_player() -> void:
	await make_room()
	await settle()
	var enemy := await add_desservant(Vector3(0.5, 0.0, 0.0), -1.0)
	await frames_until(func() -> bool: return enemy.state == Enemy.State.CHASE, 60)
	await frames(30)
	assert_gt(absf(enemy.global_position.x - player.global_position.x), Enemy.MIN_GAP - 0.1)
