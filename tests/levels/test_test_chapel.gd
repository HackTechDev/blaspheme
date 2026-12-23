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
	# Croc rangé : arme en main, il s'arrêterait avant la marche. Ennemis
	# retirés : le Pénitent de la nef barrerait le passage (on teste la salle).
	level.player.armed = false
	for enemy in get_tree().get_nodes_in_group(&"enemies"):
		enemy.queue_free()
	for i in 30:
		await get_tree().physics_frame
	level.player.controls.move.x = 1.0
	for i in 120:
		await get_tree().physics_frame
	assert_gt(level.player.global_position.x, 6.0)


## M3 : trois sortes d'ennemis gardent la chapelle ; le héros y réapparaît.
func test_chapel_has_enemies_and_respawn() -> void:
	level = load("res://scenes/levels/test_chapel/test_chapel.tscn").instantiate() as TestChapel
	get_tree().root.add_child(level)
	await get_tree().process_frame
	var enemies := level.find_children("*", "Enemy", true, false)
	assert_eq(enemies.size(), level.enemies_layout.size())
	assert_eq(level.find_children("*", "Penitent", true, false).size(), 2)
	assert_eq(level.find_children("*", "Desservant", true, false).size(), 1)
	assert_eq(level.find_children("*", "Hierophant", true, false).size(), 1)
	assert_eq(level.player_ref, level.player)
	assert_almost_eq(level.spawn_point.x, level.player.global_position.x, 0.01)


func test_player_hud_shows_health_and_fades_on_death() -> void:
	level = load("res://scenes/levels/test_chapel/test_chapel.tscn").instantiate() as TestChapel
	get_tree().root.add_child(level)
	await get_tree().process_frame
	var hud := level.get_node("PlayerHud") as PlayerHud
	assert_almost_eq(hud.health_bar.ratio, 1.0, 0.001)
	level.player.take_hit(Hit.make(25.0, 1.0, 0.0))
	assert_almost_eq(hud.health_bar.ratio, 0.75, 0.001)
	assert_gt(hud.health_bar.trail, hud.health_bar.ratio, "trace claire des dégâts")
	EventBus.player_died.emit(level.player)
	await get_tree().create_timer(PlayerHud.FADE_TIME + 0.1).timeout
	assert_gt(hud.fade.color.a, 0.95, "fondu au noir")


## Le héros a ses propres lumières (face et contre-jour), qui n'éclairent ni
## le décor ni les ennemis (calque de rendu 1).
func test_hero_lights_only_light_the_hero() -> void:
	level = load("res://scenes/levels/test_chapel/test_chapel.tscn").instantiate() as TestChapel
	get_tree().root.add_child(level)
	var model := level.player.get_node(^"Visual/Model") as CaptiveModel
	for light_name: String in ["CharacterLight", "RimLight"]:
		var light := level.player.get_node(light_name) as OmniLight3D
		assert_eq(light.light_cull_mask & 1, 0, "%s n'éclaire pas le décor" % light_name)
		assert_ne(light.light_cull_mask & model.render_layers, 0, "%s éclaire le héros" % light_name)
	assert_lt((level.player.get_node(^"RimLight") as Node3D).position.z, 0.0, "contre-jour derrière le héros")
	for node in get_tree().get_nodes_in_group(&"enemies"):
		for mesh in node.find_children("*", "MeshInstance3D", true, false):
			if (mesh as MeshInstance3D).layers & 2 != 0:
				fail_test("un ennemi est sur le calque du héros")
				return


## Le jeu tourne 30 % plus vite dans la chapelle, et revient à la normale
## quand elle est déchargée (les autres salles et les tests n'en héritent pas).
func test_game_speed_applies_and_resets() -> void:
	level = load("res://scenes/levels/test_chapel/test_chapel.tscn").instantiate() as TestChapel
	get_tree().root.add_child(level)
	assert_almost_eq(Engine.time_scale, 1.3, 0.001)
	get_tree().root.remove_child(level)
	level.free()
	assert_almost_eq(Engine.time_scale, 1.0, 0.001)
