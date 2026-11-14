extends RoomTest
## Se laisser descendre du haut d'un mur jusqu'à pendre au rebord, puis
## lâcher.

## Mur de 3 m dont la face gauche est à x = 2.
const WALL := Rect2(2.0, 0.0, 4.0, 3.0)


func _climb_up() -> void:
	await settle()
	player.controls.move.x = 1.0
	player.controls.jump = true
	await frames_until(func() -> bool: return player.state == Player.State.HANG, 90)
	player.controls.jump = false
	player.controls.move = Vector2(0.0, 1.0)
	await frames_until(func() -> bool: return player.is_grounded(), 90)
	player.controls.move = Vector2.ZERO
	await frames(5)


func _press_down() -> void:
	player.controls.move.y = -1.0
	await frames(2)
	player.controls.move.y = 0.0


## Juste après s'être hissé, le vide est derrière : bas le fait redescendre
## au même rebord.
func test_climb_down_after_climbing_up() -> void:
	await make_room([WALL], [], Vector3(0.5, 0.0, 0.0))
	await _climb_up()
	watch_signals(player)
	await _press_down()
	assert_eq(player.state, Player.State.CLIMB, "commence par s'accroupir au bord")
	await frames_until(func() -> bool: return player.state == Player.State.HANG, 90)
	assert_signal_emitted(player, "ledge_descended")
	assert_eq(player.state, Player.State.HANG)
	assert_almost_eq(player.global_position.y, WALL.end.y - Player.HANG_HEIGHT, 0.01)
	assert_almost_eq(player.global_position.x, WALL.position.x - Player.RADIUS - 0.02, 0.01)
	assert_eq(player.facing, 1.0, "tourné vers le mur")
	# Il reste suspendu tant qu'on ne réappuie pas.
	await frames(30)
	assert_eq(player.state, Player.State.HANG)


func test_descend_wall_after_climbing_down() -> void:
	await make_room([WALL], [], Vector3(0.5, 0.0, 0.0))
	await _climb_up()
	await _press_down()
	await frames_until(func() -> bool: return player.state == Player.State.HANG, 90)
	player.controls.move.y = -1.0
	await settle(150)
	player.controls.move.y = 0.0
	assert_almost_eq(player.global_position.y, 0.0, 0.05, "redescendu au sol")


## Debout au bord, face au vide : il se retourne vers le mur pour descendre.
func test_climb_down_facing_the_void() -> void:
	await make_room([WALL], [], Vector3(2.35, 3.0, 0.0))
	player.facing = -1.0
	await settle()
	await _press_down()
	await frames_until(func() -> bool: return player.state == Player.State.HANG, 90)
	assert_eq(player.state, Player.State.HANG)
	assert_eq(player.facing, 1.0)
	assert_almost_eq(player.global_position.x, WALL.position.x - Player.RADIUS - 0.02, 0.01)


## Montée puis descente puis montée : on retombe sur ses pieds au même endroit.
func test_climb_down_then_up_again() -> void:
	await make_room([WALL], [], Vector3(0.5, 0.0, 0.0))
	await _climb_up()
	var stand := player.global_position
	await _press_down()
	await frames_until(func() -> bool: return player.state == Player.State.HANG, 90)
	player.controls.move = Vector2(0.0, 1.0)
	await frames_until(func() -> bool: return player.is_grounded(), 90)
	player.controls.move = Vector2.ZERO
	await frames(5)
	assert_almost_eq(player.global_position.distance_to(stand), 0.0, 0.05)


func test_no_climb_down_far_from_edge() -> void:
	await make_room([WALL], [], Vector3(4.0, 3.0, 0.0))
	await settle()
	await _press_down()
	await frames(10)
	assert_true(player.is_grounded())


## Une marche basse ne laisse pas la place de pendre : rien ne se passe.
func test_no_climb_down_on_low_step() -> void:
	await make_room([Rect2(2.0, 0.0, 4.0, 1.0)], [], Vector3(2.3, 1.0, 0.0))
	await settle()
	await _press_down()
	await frames(10)
	assert_true(player.is_grounded())
	assert_almost_eq(player.global_position.y, 1.0, 0.05)


## Bas + saut sur une plateforme garde son sens : la traverser.
func test_down_jump_on_platform_edge_drops_through() -> void:
	var platform := Rect2(-2.0, 1.95, 4.0, 0.25)
	await make_room([], [platform], Vector3(1.6, 2.4, 0.0))
	await settle()
	player.controls.move.y = -1.0
	player.controls.jump = true
	await frames(3)
	player.controls.move.y = 0.0
	player.controls.jump = false
	await settle()
	assert_almost_eq(player.global_position.y, 0.0, 0.05)
