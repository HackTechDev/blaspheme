extends GutTest
## La salle d'essai se charge, le héros s'y pose et la caméra le suit.

var level: TestChapel


func after_each() -> void:
	if is_instance_valid(level):
		get_tree().root.remove_child(level)
		level.free()


func test_chapel_loads_and_player_lands() -> void:
	level = load("res://scenes/levels/test_chapel/test_chapel.tscn").instantiate() as TestChapel
	get_tree().root.add_child(level)
	level.player.controls.scripted = true
	for i in 90:
		await get_tree().physics_frame
	assert_true(level.player.is_grounded())
	assert_almost_eq(level.player.global_position.y, 0.0, 0.05)
	assert_almost_eq(level.camera.global_position.x, level.player.global_position.x, 15.0)
	assert_eq(level.camera.bounds, level.bounds)


func test_camera_stays_inside_bounds() -> void:
	level = load("res://scenes/levels/test_chapel/test_chapel.tscn").instantiate() as TestChapel
	get_tree().root.add_child(level)
	level.player.controls.scripted = true
	level.player.controls.move.x = -1.0
	for i in 120:
		await get_tree().physics_frame
	# Le héros est contre le mur gauche ; la caméra ne montre pas au-delà.
	assert_gt(level.camera.global_position.x, level.bounds.position.x + 1.0)


## Du départ, on court sans obstacle jusqu'à la marche (x = 7).
func test_nave_can_be_crossed_on_foot() -> void:
	level = load("res://scenes/levels/test_chapel/test_chapel.tscn").instantiate() as TestChapel
	get_tree().root.add_child(level)
	level.player.controls.scripted = true
	level.player.running = true
	for i in 30:
		await get_tree().physics_frame
	level.player.controls.move.x = 1.0
	for i in 120:
		await get_tree().physics_frame
	assert_gt(level.player.global_position.x, 6.0)
