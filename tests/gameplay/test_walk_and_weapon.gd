extends RoomTest
## Allure (marche par défaut, C pour courir) et le Croc (en main par défaut,
## A pour le porter sur le côté, nécessaire pour escalader).

const CRATE := Rect2(1.5, 0.0, 1.5, 1.0)
const TALL_WALL := Rect2(2.0, 0.0, 4.0, 4.5)


## État par défaut d'un héros neuf (`RoomTest` le met en course, arme rangée).
func _defaults() -> void:
	player.running = false
	player.armed = true


func test_walks_by_default() -> void:
	await make_room()
	_defaults()
	await settle()
	player.controls.move.x = 1.0
	await frames(60)
	assert_almost_eq(player.velocity.x, player.stats.walk_speed, 0.01)
	assert_lt(player.stats.walk_speed, player.stats.run_speed * 0.5)


func test_run_toggle_switches_speed() -> void:
	await make_room()
	_defaults()
	await settle()
	watch_signals(player)
	await press_toggle(&"run_toggle")
	assert_true(player.running)
	assert_signal_emitted_with_parameters(player, "run_toggled", [true])
	player.controls.move.x = 1.0
	await frames(40)
	assert_almost_eq(player.velocity.x, player.stats.run_speed, 0.01)
	# Bascule : un second appui revient à la marche, même sans relâcher la
	# direction.
	await press_toggle(&"run_toggle")
	assert_false(player.running)
	await frames(30)
	assert_almost_eq(player.velocity.x, player.stats.walk_speed, 0.01)


## Tenir la touche ne bascule qu'une fois.
func test_holding_run_toggle_switches_once() -> void:
	await make_room()
	_defaults()
	await settle()
	player.controls.run_toggle = true
	await frames(10)
	player.controls.run_toggle = false
	assert_true(player.running)


func test_weapon_toggle_holsters_and_draws() -> void:
	await make_room()
	_defaults()
	await settle()
	watch_signals(player)
	await press_toggle(&"weapon_toggle")
	assert_false(player.armed)
	assert_signal_emitted_with_parameters(player, "weapon_toggled", [false])
	await press_toggle(&"weapon_toggle")
	assert_true(player.armed)


## Le Croc en main : haut devant une caisse ou un mur ne fait rien.
func test_cannot_vault_or_climb_with_weapon_in_hand() -> void:
	await make_room([CRATE], [], Vector3(1.1, 0.0, 0.0))
	_defaults()
	await settle()
	player.controls.move = Vector2(0.0, 1.0)
	await frames(10)
	assert_eq(player.state, Player.State.GROUND)
	player.controls.move = Vector2.ZERO
	await press_toggle(&"weapon_toggle")
	player.controls.move = Vector2(0.0, 1.0)
	await frames(2)
	assert_eq(player.state, Player.State.VAULT, "arme rangée : il enjambe")


func test_cannot_climb_wall_with_weapon_in_hand() -> void:
	await make_room([TALL_WALL], [], Vector3(0.0, 0.0, 0.0))
	_defaults()
	await settle()
	# On s'approche du mur arme en main ; la ranger reste toujours possible
	# (seule la sortie est limitée par la place).
	player.controls.move.x = 1.0
	await frames(60)
	player.controls.move = Vector2(0.0, 1.0)
	await frames(10)
	assert_eq(player.state, Player.State.GROUND)
	player.controls.move = Vector2.ZERO
	await press_toggle(&"weapon_toggle")
	# Arme rangée, il peut s'approcher du mur, puis l'escalader.
	player.controls.move.x = 1.0
	await frames(30)
	player.controls.move = Vector2(0.0, 1.0)
	await frames(2)
	assert_eq(player.state, Player.State.WALL)


func test_no_ledge_grab_with_weapon_in_hand() -> void:
	await make_room([Rect2(2.0, 0.0, 4.0, 3.0)], [], Vector3(0.5, 0.0, 0.0))
	_defaults()
	await settle()
	player.controls.move.x = 1.0
	player.controls.jump = true
	var hung := await frames_until(func() -> bool: return player.state == Player.State.HANG, 60)
	assert_eq(hung, -1)


## Trop près d'un mur, le Croc ne se sort pas (la lame le heurterait).
func test_cannot_draw_weapon_close_to_wall() -> void:
	await make_room([TALL_WALL], [], Vector3(1.3, 0.0, 0.0))
	await settle()
	assert_false(player.armed)
	assert_false(player.can_draw_weapon())
	watch_signals(player)
	await press_toggle(&"weapon_toggle")
	assert_false(player.armed)
	assert_signal_emitted(player, "weapon_blocked")
	# Dos au mur, la place est libre devant : il le sort.
	player.controls.move.x = -1.0
	await frames(25)
	player.controls.move.x = 0.0
	await frames(5)
	assert_true(player.can_draw_weapon())
	await press_toggle(&"weapon_toggle")
	assert_true(player.armed)


## À bonne distance du mur, la sortie est permise.
func test_can_draw_weapon_away_from_wall() -> void:
	await make_room([TALL_WALL], [], Vector3(0.5, 0.0, 0.0))
	await settle()
	assert_true(player.can_draw_weapon())
	await press_toggle(&"weapon_toggle")
	assert_true(player.armed)


## Pas de changement d'arme pendant l'escalade (mains prises).
func test_no_weapon_toggle_while_climbing() -> void:
	await make_room([TALL_WALL], [], Vector3(1.5, 0.0, 0.0))
	await settle()
	player.controls.move = Vector2(0.0, 1.0)
	await frames(20)
	assert_eq(player.state, Player.State.WALL)
	await press_toggle(&"weapon_toggle")
	assert_false(player.armed)
	player.controls.move = Vector2.ZERO


## Arme en main, le héros s'arrête avant que la lame ne touche le mur ; arme
## rangée, il va jusqu'au mur.
func test_weapon_in_hand_stops_before_wall() -> void:
	await make_room([TALL_WALL], [], Vector3(-2.0, 0.0, 0.0))
	_defaults()
	await settle()
	player.controls.move.x = 1.0
	await frames(120)
	var gap := TALL_WALL.position.x - player.global_position.x
	assert_almost_eq(gap, Player.WEAPON_CLEARANCE, 0.03, "arrêté à la longueur du Croc")
	assert_almost_eq(player.velocity.x, 0.0, 0.01)
	# En courant, en sautant : toujours bloqué.
	player.running = true
	player.controls.jump = true
	await frames(30)
	player.controls.jump = false
	await settle()
	assert_gt(TALL_WALL.position.x - player.global_position.x, Player.WEAPON_CLEARANCE - 0.03)
	# Rangé : il s'approche jusqu'au mur, et peut le ressortir à 1,1 m.
	player.controls.move.x = 0.0
	await press_toggle(&"weapon_toggle")
	assert_false(player.armed)
	await press_toggle(&"weapon_toggle")
	assert_true(player.armed, "ressorti là où il s'était arrêté")
	await press_toggle(&"weapon_toggle")
	player.controls.move.x = 1.0
	await frames(60)
	assert_lt(TALL_WALL.position.x - player.global_position.x, Player.RADIUS + 0.05)


## L'élan d'une attaque ne pousse pas la lame dans le mur.
func test_attack_lunge_stops_before_wall() -> void:
	await make_room([TALL_WALL], [], Vector3(0.75, 0.0, 0.0))
	_defaults()
	await settle()
	for i in 3:
		await press_attack()
		await frames(10)
	await frames(40)
	assert_gt(TALL_WALL.position.x - player.global_position.x, Player.WEAPON_CLEARANCE - 0.03)
