extends GutTest
## Salles reliées : portes, fondu, ce qui est gardé d'une salle à l'autre.

var world: World


func before_each() -> void:
	world = load("res://scenes/world/world.tscn").instantiate() as World
	get_tree().root.add_child(world)
	world.player.controls.scripted = true
	await _frames(2)


func after_each() -> void:
	if is_instance_valid(world):
		get_tree().root.remove_child(world)
		world.free()
	GameState.new_game()


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _until(condition: Callable, max_frames: int) -> bool:
	for i in max_frames:
		await get_tree().physics_frame
		if condition.call():
			return true
	return false


func _travel(room_id: StringName, passage_id: StringName) -> void:
	world.travel(room_id, passage_id)
	await _until(func() -> bool: return not world.is_travelling(), 120)


func _enemies() -> Array[Node]:
	return world.room.find_children("*", "Enemy", true, false)


func test_starts_in_the_chapel() -> void:
	assert_true(world.room is TestChapel)
	assert_almost_eq(world.player.global_position.x, -2.0, 0.1)


## À pied, par la porte du chœur, puis retour par celle du cloître.
func test_walking_through_the_door_and_back() -> void:
	world.player.running = true
	world.player.teleport(Vector3(60.0, 2.05, -1.0), 1.0)
	world.player.controls.move.x = 1.0
	assert_true(await _until(func() -> bool: return world.room is Cloister, 180), "entre dans le cloître")
	world.player.controls.move.x = 0.0
	assert_almost_eq(world.player.global_position.z, -1.0, 0.05, "même profondeur")
	assert_eq(world.camera.bounds, world.room.bounds)
	assert_eq(world.player.facing, 1.0)
	assert_true(await _until(func() -> bool: return world.player.is_grounded(), 30), "posé au sol")
	await _frames(40)
	assert_true(world.room is Cloister, "ne repart pas aussitôt")
	world.player.controls.move.x = -1.0
	assert_true(await _until(func() -> bool: return world.room is TestChapel, 180), "revient dans la chapelle")
	world.player.controls.move.x = 0.0
	assert_almost_eq(world.player.global_position.x, 61.0, 0.5, "devant la porte du chœur")
	assert_eq(world.player.facing, -1.0)


func test_only_one_room_at_a_time() -> void:
	await _travel(&"cloister", &"west")
	assert_eq(world.find_children("*", "WorldEnvironment", true, false).size(), 1)
	assert_eq(get_tree().get_nodes_in_group(&"enemies").size(), world.room.enemies_layout.size())


func test_health_extase_and_settings_are_kept() -> void:
	world.player.health.take_damage(30.0)
	world.player.add_extase(40.0)
	world.player.running = true
	world.set_light_level(2)
	await _travel(&"cloister", &"west")
	assert_almost_eq(world.player.health.health, 70.0, 0.01)
	assert_almost_eq(world.player.extase, 40.0, 0.01)
	assert_true(world.player.running)
	assert_eq(world.room.light_level, 2)
	assert_almost_eq(Engine.time_scale, world.game_speed, 0.001)


func test_new_enemies_get_the_pixel_cadence() -> void:
	(world.get_node("PixelRenderer") as PixelRenderer).set_mode(1)
	await _travel(&"cloister", &"west")
	for enemy in _enemies():
		assert_eq((enemy as Enemy).model.animation_fps, PixelRenderer.ANIMATION_FPS)


## Un ennemi vaincu ne revient pas quand on repasse, mais tous reviennent à la
## mort du héros, qui réapparaît à l'entrée de la salle.
func test_defeated_enemies_stay_dead_until_the_hero_dies() -> void:
	var penitent := _enemies()[0] as Enemy
	penitent.take_hit(Hit.make(500.0, 1.0, 0.0))
	assert_eq(GameState.kills, 1)
	await _travel(&"cloister", &"west")
	await _travel(&"chapel", &"choir")
	assert_eq(_enemies().size(), 3, "le Pénitent de la nef reste mort")
	world.player.teleport(Vector3(52.0, 2.05, 0.0))
	world.player.take_hit(Hit.make(500.0, 1.0, 0.0))
	assert_true(await _until(func() -> bool: return not world.player.is_dead(), 240), "réapparaît")
	assert_almost_eq(world.player.global_position.x, 61.0, 0.1)
	assert_eq(_enemies().size(), 4, "tous les ennemis sont revenus")


func test_dead_hero_does_not_change_room() -> void:
	world.player.teleport(Vector3(63.5, 2.05, 0.0))
	world.player.take_hit(Hit.make(500.0, 1.0, 0.0))
	await _frames(20)
	assert_false(world.is_travelling())
	assert_true(world.room is TestChapel)


## Chaque porte mène à un passage existant, dont la porte revient ici ; aucune
## arrivée n'est dans une porte.
func test_doors_are_paired() -> void:
	var rooms: Dictionary[StringName, Room] = {}
	for id in World.ROOMS:
		var room := (load(World.ROOMS[id]) as PackedScene).instantiate() as Room
		add_child_autofree(room)
		rooms[id] = room
	for id in rooms:
		for passage in rooms[id].passages:
			assert_null(rooms[id].door_at(passage.arrival), "%s/%s : arrivée hors des portes" % [id, passage.id])
			if not passage.is_door():
				continue
			var back := rooms[passage.target_room].find_passage(passage.target_passage)
			assert_not_null(back, "%s/%s mène à un passage" % [id, passage.id])
			assert_eq(back.target_room, id)
			assert_eq(back.target_passage, passage.id)
