extends GutTest
## Bulles d'aide de la chapelle d'initiation : touches du parcours devant
## chaque obstacle, et du combat au-dessus du héros.

var level: World


func before_each() -> void:
	level = load("res://scenes/world/world.tscn").instantiate() as World
	get_tree().root.add_child(level)
	level.player.controls.scripted = true


func after_each() -> void:
	if is_instance_valid(level):
		get_tree().root.remove_child(level)
		level.free()


func _texts() -> Array[String]:
	var out: Array[String] = []
	for bubble in (level.room as TestChapel).hints.shown():
		out.append(bubble.text)
	return out


func _remove_enemies() -> void:
	for enemy in get_tree().get_nodes_in_group(&"enemies"):
		enemy.queue_free()


func _go(at: Vector3, armed: bool) -> void:
	await get_tree().physics_frame
	level.player.armed = armed
	level.player.teleport(at, 1.0)
	level.camera.snap()
	for i in 20:
		await get_tree().physics_frame


func test_start_shows_movement_keys() -> void:
	_remove_enemies()
	await _go(Vector3(-2.0, 0.05, 0.0), true)
	assert_has(_texts(), "Q+D : marcher · C : courir · ↑+↓ : fond / avant")


func test_step_reminds_to_sheathe_the_croc() -> void:
	_remove_enemies()
	await _go(Vector3(5.6, 0.05, 0.0), true)
	assert_eq(_texts(), ["A : ranger le Croc · S : enjamber"] as Array[String])
	level.player.armed = false
	for i in 30:
		await get_tree().physics_frame
	assert_eq(_texts(), ["S : enjamber"] as Array[String], "Croc rangé : seulement S")


func test_bubbles_fade_out_when_leaving() -> void:
	_remove_enemies()
	await _go(Vector3(14.2, 0.05, 0.0), false)
	assert_eq(_texts(), ["S : escalader (tenir)"] as Array[String])
	await _go(Vector3(9.0, 1.05, 0.0), false)
	assert_eq(_texts(), [] as Array[String])


func test_combat_bubble_over_hero_hides_place_bubbles() -> void:
	for enemy in get_tree().get_nodes_in_group(&"enemies"):
		(enemy as Enemy).set_physics_process(false)
	await _go(Vector3(2.5, 0.05, 0.0), true)
	assert_eq(_texts(), ["J : attaquer · I : parer"] as Array[String])


func test_bubbles_are_under_the_fade() -> void:
	assert_lt((level.room as TestChapel).hints.layer, (level.get_node("PlayerHud") as PlayerHud).layer)


func test_hints_can_be_disabled() -> void:
	var other := load("res://scenes/world/world.tscn").instantiate() as World
	other.show_hints = false
	get_tree().root.remove_child(level)
	level.free()
	level = other
	get_tree().root.add_child(level)
	assert_null(level.room.get_node_or_null(^"TutorialHints"))
