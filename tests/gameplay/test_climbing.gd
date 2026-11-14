extends RoomTest
## Enjamber un obstacle à mi-hauteur, escalader un grand mur (haut), et saut
## lourd.

## Caisse de 1 m dont la face gauche est à x = 1,5.
const CRATE := Rect2(1.5, 0.0, 1.5, 1.0)
## Grand mur de 4,5 m dont la face gauche est à x = 2.
const TALL_WALL := Rect2(2.0, 0.0, 4.0, 4.5)


func test_vault_onto_crate_with_up() -> void:
	await make_room([CRATE])
	await settle()
	player.controls.move.x = 1.0
	await frames(40)
	assert_lt(player.global_position.x, CRATE.position.x, "la caisse bloque la course")
	watch_signals(player)
	player.controls.move = Vector2(0.0, 1.0)
	await frames(2)
	assert_signal_emitted(player, "vaulted")
	assert_eq(player.state, Player.State.VAULT)
	player.controls.move = Vector2.ZERO
	await frames_until(func() -> bool: return player.state != Player.State.VAULT, 90)
	await frames(5)
	assert_true(player.is_grounded())
	assert_almost_eq(player.global_position.y, CRATE.end.y, 0.05)
	assert_gt(player.global_position.x, CRATE.position.x + Player.RADIUS)


## Le mouvement est progressif : le héros monte et avance sans à-coup.
func test_vault_is_smooth() -> void:
	await make_room([CRATE], [], Vector3(1.1, 0.0, 0.0))
	await settle()
	player.controls.move = Vector2(0.0, 1.0)
	await frames(1)
	player.controls.move = Vector2.ZERO
	var previous := player.global_position
	var frames_in_vault := 0
	while player.state == Player.State.VAULT and frames_in_vault < 120:
		await frames(1)
		frames_in_vault += 1
		assert_lt(player.global_position.distance_to(previous), 0.12, "pas de téléportation")
		assert_gte(player.global_position.x, previous.x - 0.02, "pas de recul visible")
		previous = player.global_position
	assert_gt(frames_in_vault, 30, "au moins une demi-seconde")


func test_no_vault_without_up() -> void:
	await make_room([CRATE], [], Vector3(1.1, 0.0, 0.0))
	await settle()
	player.controls.move.x = 1.0
	await frames(40)
	assert_eq(player.state, Player.State.GROUND)
	assert_lt(player.global_position.x, CRATE.position.x)


## Obstacle bas (moins de 0,35 m) : rien à enjamber.
func test_no_vault_on_tiny_step() -> void:
	await make_room([Rect2(1.5, 0.0, 1.5, 0.2)], [], Vector3(1.1, 0.0, 0.0))
	await settle()
	watch_signals(player)
	player.controls.move = Vector2(0.0, 1.0)
	await frames(5)
	assert_signal_not_emitted(player, "vaulted")


## Pas d'enjambement si un plafond empêche de se tenir sur la caisse.
func test_no_vault_under_ceiling() -> void:
	await make_room([CRATE, Rect2(1.0, 2.2, 3.0, 1.0)], [], Vector3(1.1, 0.0, 0.0))
	await settle()
	watch_signals(player)
	player.controls.move = Vector2(0.0, 1.0)
	await frames(5)
	assert_signal_not_emitted(player, "vaulted")


func test_vault_facing_left() -> void:
	await make_room([Rect2(-3.0, 0.0, 1.5, 1.0)], [], Vector3(-1.1, 0.0, 0.0))
	player.facing = -1.0
	await settle()
	player.controls.move = Vector2(-0.3, 1.0)
	await frames(2)
	player.controls.move = Vector2.ZERO
	await frames_until(func() -> bool: return player.state != Player.State.VAULT, 90)
	await frames(5)
	assert_almost_eq(player.global_position.y, 1.0, 0.05)
	assert_lt(player.global_position.x, -1.5 - Player.RADIUS)


## Devant un grand mur, haut fait grimper progressivement jusqu'au rebord,
## puis se hisser dessus.
func test_climbs_tall_wall_progressively() -> void:
	await make_room([TALL_WALL], [], Vector3(1.5, 0.0, 0.0))
	await settle()
	watch_signals(player)
	player.controls.move = Vector2(0.0, 1.0)
	await frames(2)
	assert_signal_emitted(player, "wall_climb_started")
	assert_eq(player.state, Player.State.WALL)
	await frames(30)
	var climbed := player.global_position.y
	assert_gt(climbed, 0.3, "il monte")
	assert_lt(climbed, 1.0, "lentement (habillé lourdement)")
	assert_almost_eq(player.global_position.x, TALL_WALL.position.x - Player.RADIUS - 0.02, 0.01)
	await frames_until(func() -> bool: return player.is_grounded(), 300)
	player.controls.move = Vector2.ZERO
	await frames(10)
	assert_signal_emitted(player, "ledge_climbed")
	assert_almost_eq(player.global_position.y, TALL_WALL.end.y, 0.05)
	assert_gt(player.global_position.x, TALL_WALL.position.x + Player.RADIUS)


## Relâcher haut : il reste agrippé, sans glisser.
func test_stays_on_wall_when_idle() -> void:
	await make_room([TALL_WALL], [], Vector3(1.5, 0.0, 0.0))
	await settle()
	player.controls.move = Vector2(0.0, 1.0)
	await frames(40)
	player.controls.move = Vector2.ZERO
	var held := player.global_position.y
	await frames(60)
	assert_eq(player.state, Player.State.WALL)
	assert_almost_eq(player.global_position.y, held, 0.001)


## Bas pendant l'escalade : redescend jusqu'au sol et se relève.
func test_climbs_back_down_to_floor() -> void:
	await make_room([TALL_WALL], [], Vector3(1.5, 0.0, 0.0))
	await settle()
	player.controls.move = Vector2(0.0, 1.0)
	await frames(60)
	player.controls.move = Vector2(0.0, -1.0)
	await frames_until(func() -> bool: return player.state == Player.State.GROUND, 120)
	player.controls.move = Vector2.ZERO
	assert_eq(player.state, Player.State.GROUND)
	assert_almost_eq(player.global_position.y, 0.0, 0.05)


## Un mur hors de portée d'escalade (plus de 5,5 m) ne s'escalade pas.
func test_no_climb_on_too_tall_wall() -> void:
	await make_room([Rect2(2.0, 0.0, 4.0, 8.0)], [], Vector3(1.5, 0.0, 0.0))
	await settle()
	watch_signals(player)
	player.controls.move = Vector2(0.0, 1.0)
	await frames(5)
	assert_signal_not_emitted(player, "wall_climb_started")


## Saut lourd : petit bond (moins d'un mètre), il retombe vite.
func test_jump_is_a_small_hop() -> void:
	await make_room()
	await settle()
	player.controls.jump = true
	var top := 0.0
	var airborne := 0
	for i in 90:
		await frames(1)
		top = maxf(top, player.global_position.y)
		if not player.is_grounded():
			airborne += 1
	player.controls.jump = false
	assert_lt(top, 1.05)
	assert_gt(top, 0.8)
	assert_lt(airborne, 32, "moins d'une demi-seconde en l'air")
