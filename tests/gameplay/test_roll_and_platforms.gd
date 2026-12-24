extends RoomTest
## Roulade et plateformes traversantes (M1).


func test_roll_moves_and_ends_standing() -> void:
	await make_room()
	await settle()
	watch_signals(player)
	await press_dodge()
	assert_signal_emitted(player, "rolled")
	assert_eq(player.state, Player.State.ROLL)
	await frames_until(func() -> bool: return player.state != Player.State.ROLL, 60)
	assert_true(player.is_grounded())
	assert_gt(player.global_position.x, 2.5, "une roulade couvre environ 3 m")


func test_roll_follows_input_direction() -> void:
	await make_room()
	await settle()
	player.controls.move.x = -1.0
	await press_dodge()
	await frames(10)
	assert_lt(player.global_position.x, -0.5)
	assert_eq(player.facing, -1.0)


func test_roll_is_invulnerable_only_in_window() -> void:
	await make_room()
	await settle()
	assert_false(player.is_invulnerable())
	await press_dodge()
	await frames(6)
	assert_true(player.is_invulnerable())
	await frames_until(func() -> bool: return player.state != Player.State.ROLL, 60)
	assert_false(player.is_invulnerable())


## Passage de 1,1 m : on ne passe qu'en roulant, et la roulade se prolonge
## jusqu'à pouvoir se relever.
func test_roll_under_low_ceiling() -> void:
	var low := Rect2(2.0, 1.1, 5.0, 4.0)
	await make_room([low])
	await settle()
	player.controls.move.x = 1.0
	await frames(40)
	assert_lt(player.global_position.x, low.position.x, "debout, le passage bloque")
	await press_dodge()
	await frames_until(func() -> bool: return player.state != Player.State.ROLL, 180)
	assert_gt(player.global_position.x, low.end.x + Player.RADIUS - 0.05)
	assert_true(player.is_grounded())


## Touché sous le passage bas, le héros ne peut pas se relever sur place : la
## roulade reprend jusqu'à la sortie, puis il retrouve sa collision debout.
func test_hit_while_rolling_under_low_ceiling() -> void:
	var low := Rect2(2.0, 1.1, 8.0, 4.0)
	await make_room([low])
	await settle()
	player.controls.move.x = 1.0
	await press_dodge()
	await frames_until(func() -> bool: return player.global_position.x > 4.5, 180)
	assert_eq(player.state, Player.State.ROLL)
	assert_true(player.take_hit(Hit.make(10.0, 1.0, 3.0)), "le coup porte sous le passage")
	assert_eq(player.state, Player.State.HURT)
	await frames_until(func() -> bool: return player.state != Player.State.HURT, 90)
	assert_lt(player.global_position.x, low.end.x, "encore sous le passage")
	assert_eq(player.state, Player.State.ROLL, "la roulade reprend")
	await frames_until(func() -> bool: return player.state != Player.State.ROLL, 180)
	assert_gt(player.global_position.x, low.end.x + Player.RADIUS - 0.05)
	assert_true(player.is_grounded())
	assert_standing_shape()


## Repoussé hors du passage par le coup : il se relève à la fin du recul.
func test_hit_out_of_low_ceiling_stands_up() -> void:
	var low := Rect2(2.0, 1.1, 8.0, 4.0)
	await make_room([low])
	await settle()
	player.controls.move.x = 1.0
	await press_dodge()
	await frames_until(func() -> bool: return player.global_position.x > 2.1, 180)
	# Attend la fin de l'invulnérabilité de la roulade.
	await frames_until(func() -> bool: return not player.is_invulnerable(), 60)
	player.controls.move.x = 0.0
	player.global_position.x = 2.1
	assert_true(player.take_hit(Hit.make(10.0, -1.0, 8.0)))
	await frames_until(func() -> bool: return player.state != Player.State.HURT, 90)
	assert_lt(player.global_position.x, low.position.x, "repoussé hors du passage")
	assert_true(player.is_grounded())
	assert_standing_shape()


## Passage bas sans issue : la roulade bute au fond, mais pousser dans l'autre
## sens fait demi-tour et le héros ressort debout par l'entrée.
func test_roll_turns_back_in_low_dead_end() -> void:
	var low := Rect2(2.0, 1.1, 6.0, 4.0)
	var end_wall := Rect2(8.0, 0.0, 1.0, 5.0)
	await make_room([low, end_wall])
	await settle()
	player.controls.move.x = 1.0
	await press_dodge()
	await frames(120)
	assert_gt(player.global_position.x, 7.5, "arrivé au fond")
	assert_eq(player.state, Player.State.ROLL, "pas la place de se relever")
	player.controls.move.x = -1.0
	await frames(2)
	assert_eq(player.facing, -1.0, "demi-tour")
	assert_gt(await frames_until(func() -> bool: return player.state != Player.State.ROLL, 180), -1, "il ressort")
	assert_lt(player.global_position.x, low.position.x - Player.RADIUS + 0.05)
	assert_true(player.is_grounded())
	assert_standing_shape()


## À l'écran, ce demi-tour pivote face à la caméra au lieu de retourner le
## modèle d'un coup, et la vitesse s'inverse en freinant.
func test_low_roll_turn_is_smooth() -> void:
	await make_room([Rect2(2.0, 1.1, 12.0, 4.0)])
	await settle()
	player.controls.move.x = 1.0
	await press_dodge()
	await frames(40)
	assert_eq(player.state, Player.State.ROLL)
	player.controls.move.x = -1.0
	var visual := player.get_node(^"Visual") as Node3D
	var yaw := visual.rotation.y
	var speed := player.velocity.x
	var faced_camera := false
	for i in 30:
		await frames(1)
		assert_lt(absf(visual.rotation.y - yaw), 0.6, "pas de saut d'orientation")
		assert_lt(absf(player.velocity.x - speed), 1.0, "pas de saut de vitesse")
		yaw = visual.rotation.y
		speed = player.velocity.x
		faced_camera = faced_camera or absf(yaw - PI) < 0.1
	assert_true(faced_camera, "passe face à la caméra")
	assert_almost_eq(yaw, PI / 2.0, 0.01, "tourné vers la gauche")
	assert_lt(speed, -3.0)


## Sous le plafond, le modèle reste en boule ; à l'air libre, il se déplie.
func test_model_stays_tucked_under_low_ceiling() -> void:
	await make_room([Rect2(2.0, 1.1, 5.0, 4.0)])
	await settle()
	var model := player.get_node(^"Visual/Model") as CaptiveModel
	player.controls.move.x = 1.0
	await press_dodge()
	await frames(2)
	assert_false(model.roll_tucked, "pas encore sous le passage")
	await frames_until(func() -> bool: return player.global_position.x > 4.0, 120)
	assert_true(model.roll_tucked)
	await frames_until(func() -> bool: return player.state != Player.State.ROLL, 180)
	assert_false(model.roll_tucked)


## Le demi-tour est réservé à la roulade prolongée : une esquive garde son sens.
func test_normal_roll_keeps_its_direction() -> void:
	await make_room()
	await settle()
	player.controls.move.x = 1.0
	await press_dodge()
	player.controls.move.x = -1.0
	await frames(20)
	assert_eq(player.state, Player.State.ROLL)
	assert_eq(player.facing, 1.0)
	assert_gt(player.velocity.x, 0.0)


func assert_standing_shape() -> void:
	assert_false((player.get_node(^"StandShape") as CollisionShape3D).disabled, "collision debout active")
	assert_true((player.get_node(^"LowShape") as CollisionShape3D).disabled, "collision basse retirée")


func test_no_roll_in_air() -> void:
	await make_room()
	await settle()
	player.controls.jump = true
	await frames(5)
	await press_dodge()
	assert_ne(player.state, Player.State.ROLL)
	player.controls.jump = false


func test_jump_through_platform_and_land_on_it() -> void:
	# Saut lourd (0,95 m) : plateforme basse, dessus à 0,75.
	var platform := Rect2(-2.0, 0.5, 4.0, 0.25)
	await make_room([], [platform])
	await settle()
	player.controls.jump = true
	await frames(50)
	player.controls.jump = false
	await settle()
	assert_almost_eq(player.global_position.y, platform.end.y, 0.05, "posé sur la plateforme")


func test_drop_through_platform() -> void:
	var platform := Rect2(-2.0, 1.75, 4.0, 0.25)
	await make_room([], [platform], Vector3(0.0, 2.3, 0.0))
	await settle()
	assert_almost_eq(player.global_position.y, platform.end.y, 0.05)
	player.controls.move.y = -1.0
	await press_jump(2)
	await frames(5)
	player.controls.move.y = 0.0
	await settle()
	assert_almost_eq(player.global_position.y, 0.0, 0.05, "retombé au sol")


func test_down_jump_on_solid_floor_just_jumps() -> void:
	await make_room()
	await settle()
	player.controls.move.y = -1.0
	watch_signals(player)
	await press_jump(10)
	assert_signal_emitted(player, "jumped")
	player.controls.move.y = 0.0


func test_platform_ledge_can_be_grabbed() -> void:
	# Plateforme haute (dessus à 3) : saut vertical juste à côté du bord
	# (en avançant, on passerait dessous puis au travers).
	var platform := Rect2(2.0, 2.75, 3.0, 0.25)
	await make_room([], [platform], Vector3(1.6, 0.0, 0.0))
	await settle()
	player.controls.jump = true
	await frames_until(func() -> bool: return player.state == Player.State.HANG, 90)
	player.controls.jump = false
	assert_eq(player.state, Player.State.HANG)
	player.controls.move = Vector2(0.0, 1.0)
	await frames_until(func() -> bool: return player.is_grounded(), 90)
	player.controls.move = Vector2.ZERO
	await frames(20)
	assert_almost_eq(player.global_position.y, platform.end.y, 0.05)
