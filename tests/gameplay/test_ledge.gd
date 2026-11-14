extends RoomTest
## Accroche aux rebords, escalade et lâcher (M1).

## Mur de 3 m dont la face gauche est à x = 2.
const WALL := Rect2(2.0, 0.0, 4.0, 3.0)


func _jump_at_wall() -> void:
	await settle()
	player.controls.move.x = 1.0
	player.controls.jump = true
	await frames_until(func() -> bool: return player.state == Player.State.HANG, 90)
	player.controls.jump = false


func test_grabs_ledge_out_of_jump_reach() -> void:
	await make_room([WALL], [], Vector3(0.5, 0.0, 0.0))
	watch_signals(player)
	await _jump_at_wall()
	assert_eq(player.state, Player.State.HANG)
	assert_signal_emitted(player, "ledge_grabbed")
	assert_almost_eq(player.global_position.y, WALL.end.y - Player.HANG_HEIGHT, 0.01)
	assert_almost_eq(player.global_position.x, WALL.position.x - Player.RADIUS - 0.02, 0.01)
	# Suspendu : pas de chute.
	await frames(30)
	assert_eq(player.state, Player.State.HANG)


func test_climbs_onto_ledge() -> void:
	await make_room([WALL], [], Vector3(0.5, 0.0, 0.0))
	await _jump_at_wall()
	watch_signals(player)
	player.controls.move = Vector2(0.0, 1.0)
	await frames_until(func() -> bool: return player.is_grounded(), 90)
	player.controls.move = Vector2.ZERO
	assert_signal_emitted(player, "ledge_climbed")
	await frames(10)
	assert_true(player.is_grounded())
	assert_almost_eq(player.global_position.y, WALL.end.y, 0.05)
	assert_gt(player.global_position.x, WALL.position.x + Player.RADIUS)


func test_jump_button_also_climbs() -> void:
	await make_room([WALL], [], Vector3(0.5, 0.0, 0.0))
	await _jump_at_wall()
	await frames(2)
	await press_jump(2)
	await frames(60)
	assert_almost_eq(player.global_position.y, WALL.end.y, 0.05)


## Bas depuis le rebord : il redescend le long du mur, progressivement.
func test_climbs_down_wall_from_ledge() -> void:
	await make_room([WALL], [], Vector3(0.5, 0.0, 0.0))
	await _jump_at_wall()
	var start := player.global_position.y
	player.controls.move = Vector2(0.0, -1.0)
	await frames(10)
	assert_eq(player.state, Player.State.WALL)
	assert_lt(player.global_position.y, start)
	assert_gt(player.global_position.y, start - 0.5, "descente lente, pas une chute")
	await settle(120)
	player.controls.move = Vector2.ZERO
	assert_true(player.is_grounded())
	assert_almost_eq(player.global_position.y, 0.0, 0.05)


## Saut pendant l'escalade : il lâche le mur et ne le ressaisit pas aussitôt.
func test_jump_lets_go_of_wall() -> void:
	await make_room([WALL], [], Vector3(0.5, 0.0, 0.0))
	await _jump_at_wall()
	player.controls.move = Vector2(0.0, -1.0)
	await frames(5)
	player.controls.move = Vector2.ZERO
	await press_jump(2)
	await frames(5)
	assert_eq(player.state, Player.State.AIR)
	await settle()
	assert_almost_eq(player.global_position.y, 0.0, 0.05)


func test_no_grab_when_holding_down() -> void:
	await make_room([WALL], [], Vector3(0.5, 0.0, 0.0))
	await settle()
	player.controls.move = Vector2(1.0, -1.0)
	player.controls.jump = true
	var hung := await frames_until(func() -> bool: return player.state == Player.State.HANG, 60)
	assert_eq(hung, -1)


## Pas de prise sous un plafond : on ne pourrait pas se tenir sur le rebord.
func test_no_grab_without_room_above() -> void:
	await make_room([WALL, Rect2(1.0, 4.0, 6.0, 1.0)], [], Vector3(0.5, 0.0, 0.0))
	await settle()
	player.controls.move.x = 1.0
	player.controls.jump = true
	var hung := await frames_until(func() -> bool: return player.state == Player.State.HANG, 60)
	assert_eq(hung, -1)


## Un mur sans dessus à portée (trop haut) ne se saisit pas.
func test_no_grab_on_tall_wall() -> void:
	await make_room([Rect2(2.0, 0.0, 4.0, 8.0)], [], Vector3(0.5, 0.0, 0.0))
	await settle()
	player.controls.move.x = 1.0
	player.controls.jump = true
	var hung := await frames_until(func() -> bool: return player.state == Player.State.HANG, 60)
	assert_eq(hung, -1)


func test_grabs_ledge_facing_left() -> void:
	await make_room([Rect2(-6.0, 0.0, 4.0, 3.0)], [], Vector3(-0.5, 0.0, 0.0))
	await settle()
	player.controls.move.x = -1.0
	player.controls.jump = true
	await frames_until(func() -> bool: return player.state == Player.State.HANG, 90)
	assert_eq(player.state, Player.State.HANG)
	assert_almost_eq(player.global_position.x, -2.0 + Player.RADIUS + 0.02, 0.01)
