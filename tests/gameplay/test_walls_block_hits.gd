extends RoomTest
## Les murs arrêtent les coups (héros et ennemis), sauf l'onde du Psaume.

## Mur mince entre le héros (x = 0) et un ennemi collé derrière.
const THIN_WALL := Rect2(0.5, 0.0, 0.2, 4.0)


func _box_hits(from: Vector3, target: Node3D) -> bool:
	return Hit.reaches(room.get_world_3d().direct_space_state, from, target)


func test_croc_is_stopped_by_a_wall() -> void:
	await make_room([THIN_WALL])
	await settle()
	var enemy := make_passive(await add_penitent(Vector3(1.15, 0.0, 0.0)))
	# Déjà en main : le mur empêcherait de sortir le Croc.
	player.armed = true
	await press_attack()
	assert_eq(player.attack_kind(), 0)
	await frames(40)
	assert_almost_eq(enemy.health.health, enemy.stats.max_health, 0.01)


func test_no_execution_through_a_wall() -> void:
	await make_room([THIN_WALL])
	await settle()
	var enemy := make_passive(await add_penitent(Vector3(1.15, 0.0, 0.0)))
	var hit := Hit.make(1.0, 1.0, 0.0, player, true)
	hit.counter = true
	enemy.take_hit(hit)
	assert_true(enemy.can_be_executed())
	assert_null(player.find_execution_target())


func test_enemy_strike_is_stopped_by_a_wall() -> void:
	await make_room([THIN_WALL])
	await settle()
	var enemy := make_passive(await add_penitent(Vector3(1.15, 0.0, 0.0)))
	enemy._start_attack(0)
	assert_gt(await frames_until(func() -> bool: return enemy.state == Enemy.State.RECOVER, 120), -1, "le coup est parti")
	assert_almost_eq(player.health.health, player.stats.max_health, 0.01)


func test_psalm_goes_through_walls() -> void:
	await make_room([THIN_WALL])
	await settle()
	var enemy := make_passive(await add_penitent(Vector3(1.15, 0.0, 0.0)))
	player.armed = true
	player.add_extase(100.0)
	await press_psalm()
	await frames(60)
	assert_lt(enemy.health.health, enemy.stats.max_health)


## Une cible à moitié découverte reste touchable : sur une marche, ou en
## roulade à l'entrée d'un passage bas.
func test_partial_cover_does_not_protect() -> void:
	await make_room([Rect2(1.0, 0.0, 3.0, 1.0), Rect2(-6.0, 1.1, 4.0, 3.0)])
	await settle()
	var on_step := make_passive(await add_penitent(Vector3(1.4, 1.0, 0.0)))
	assert_true(_box_hits(Vector3.ZERO, on_step), "sur la marche")
	player.teleport(Vector3(-2.6, 0.0, 0.0))
	assert_true(_box_hits(Vector3(-1.4, 0.0, 0.0), player), "sous le passage bas")
