extends RoomTest
## Attaques du héros : enchaînement de trois coups, Croc sorti en attaquant,
## attaques en l'air et vers le bas, dégâts portés.


## Héros au sol, Croc en main, en marche (état par défaut d'un héros neuf).
func _ready_to_fight() -> void:
	player.running = false
	player.armed = true
	await settle()


## Attend que l'attaque en cours soit du type `kind` (au plus `max_frames`).
func _wait_kind(kind: int, max_frames: int = 60) -> int:
	return await frames_until(func() -> bool: return player.attack_kind() == kind, max_frames)


func test_three_hit_combo() -> void:
	await make_room()
	await _ready_to_fight()
	watch_signals(player)
	await press_attack()
	assert_eq(player.attack_kind(), 0)
	assert_eq(player.state, Player.State.ATTACK)
	# Appui pendant le coup : le suivant part à la fin du coup.
	await frames(4)
	await press_attack()
	assert_gt(await _wait_kind(1), -1, "deuxième coup")
	await press_attack()
	assert_gt(await _wait_kind(2), -1, "troisième coup")
	assert_signal_emit_count(player, "attacked", 3)
	assert_eq(get_signal_parameters(player, "attacked", 2), [2])
	assert_true(player.stats.combo[2].heavy, "le dernier coup est lourd")
	# Fin de l'enchaînement : retour au sol.
	assert_gt(await frames_until(func() -> bool: return player.state == Player.State.GROUND, 90), -1)


func test_slow_presses_restart_the_combo() -> void:
	await make_room()
	await _ready_to_fight()
	await press_attack()
	await frames_until(func() -> bool: return player.attack_kind() == -1, 60)
	# Dans le délai : deuxième coup.
	await press_attack()
	assert_eq(player.attack_kind(), 1)
	await frames_until(func() -> bool: return player.attack_kind() == -1, 60)
	await frames(ceili(player.stats.combo_window * 60.0) + 6)
	await press_attack()
	assert_eq(player.attack_kind(), 0, "trop tard : l'enchaînement recommence")


func test_attack_draws_the_weapon() -> void:
	await make_room()
	player.running = false
	await settle()
	assert_false(player.armed)
	watch_signals(player)
	await press_attack()
	assert_true(player.armed, "le Croc sort tout seul")
	assert_signal_emitted_with_parameters(player, "weapon_toggled", [true])
	assert_eq(player.attack_kind(), 0)


func test_attack_blocked_when_weapon_cannot_be_drawn() -> void:
	await make_room([Rect2(0.7, 0.0, 1.0, 3.0)])
	player.running = false
	await settle()
	watch_signals(player)
	await press_attack()
	assert_false(player.armed)
	assert_signal_emitted(player, "weapon_blocked")
	assert_eq(player.attack_kind(), -1)
	assert_eq(player.state, Player.State.GROUND)


func test_hit_damages_enemy_once_per_swing() -> void:
	await make_room()
	await _ready_to_fight()
	var enemy := make_passive(await add_penitent(Vector3(1.3, 0.0, 0.0)))
	var full := enemy.health.health
	await press_attack()
	await frames_until(func() -> bool: return player.attack_kind() == -1, 60)
	assert_almost_eq(enemy.health.health, full - player.stats.combo[0].damage, 0.01, "un seul coup porté")


func test_combo_kills_penitent() -> void:
	await make_room()
	await _ready_to_fight()
	var enemy := make_passive(await add_penitent(Vector3(1.3, 0.0, 0.0)))
	watch_signals(enemy)
	for i in 12:
		if enemy.is_dead():
			break
		await press_attack()
		await frames(8)
	assert_true(enemy.is_dead())
	assert_signal_emitted(enemy, "died")
	assert_eq(enemy.collision_layer, 0, "plus de coups reçus")
	assert_false(enemy.take_hit(Hit.make(10.0, 1.0, 0.0)))


func test_one_air_attack_per_jump() -> void:
	await make_room()
	await _ready_to_fight()
	watch_signals(player)
	await press_jump(10)
	await press_attack()
	assert_eq(player.attack_kind(), Player.ATTACK_AIR)
	await frames(3)
	await press_attack()
	assert_signal_emit_count(player, "attacked", 1)
	await settle()
	assert_eq(player.attack_kind(), -1, "l'attaque s'arrête à la réception")
	await press_jump(10)
	await press_attack()
	assert_signal_emit_count(player, "attacked", 2, "nouveau saut, nouvelle attaque")


func test_down_attack_bounces_on_enemy() -> void:
	await make_room([], [], Vector3(0.0, 3.2, 0.0))
	player.armed = true
	var enemy := make_passive(await add_penitent(Vector3(0.0, 0.0, 0.0)))
	var full := enemy.health.health
	player.controls.move.y = -1.0
	await press_attack()
	assert_eq(player.attack_kind(), Player.ATTACK_DOWN)
	var bounced := await frames_until(func() -> bool: return player.velocity.y > 3.0, 40)
	player.controls.move.y = 0.0
	assert_gt(bounced, -1, "rebond sur l'ennemi")
	assert_lt(enemy.health.health, full)


func test_roll_cancels_attack_recovery() -> void:
	await make_room()
	await _ready_to_fight()
	await press_attack()
	var a := player.stats.combo[0]
	await frames(ceili((a.startup + a.active) * 60.0) + 2)
	assert_eq(player.state, Player.State.ATTACK)
	await press_dodge()
	assert_eq(player.state, Player.State.ROLL)


## Les corps se bloquent : le héros ne traverse un ennemi qu'en roulant ; à
## une autre profondeur, il passe à côté.
func test_bodies_block_except_when_rolling() -> void:
	await make_room()
	player.running = true
	var enemy := make_passive(await add_penitent(Vector3(2.0, 0.0, 0.0), 1.0))
	await settle()
	player.controls.move.x = 1.0
	await frames(70)
	assert_lt(player.global_position.x, enemy.global_position.x - 0.5, "arrêté par l'ennemi")
	await press_dodge()
	await frames(40)
	assert_gt(player.global_position.x, enemy.global_position.x + 0.5, "passé en roulant")
	player.controls.move.x = 0.0


func test_bodies_pass_at_other_depth() -> void:
	await make_room()
	player.running = true
	make_passive(await add_penitent(Vector3(2.0, 0.0, -1.0), 1.0))
	await settle()
	player.controls.move.x = 1.0
	await frames(70)
	assert_gt(player.global_position.x, 3.0, "décalé en profondeur : il passe à côté")


## Retombé sur un ennemi, le héros glisse à côté de lui.
func test_does_not_stand_on_enemy() -> void:
	await make_room([], [], Vector3(2.0, 3.0, 0.0))
	var enemy := make_passive(await add_penitent(Vector3(2.05, 0.0, 0.0), 1.0))
	await frames(90)
	assert_true(player.is_grounded())
	assert_lt(player.global_position.y, 0.1, "au sol, pas sur sa tête")
	assert_gt(absf(player.global_position.x - enemy.global_position.x), 0.5)


## Roulade terminée dans un ennemi : le héros reste traversant jusqu'à en
## sortir.
func test_roll_ending_inside_enemy_stays_passable() -> void:
	await make_room()
	make_passive(await add_penitent(Vector3(0.6, 0.0, 0.0), 1.0))
	await settle()
	player.teleport(Vector3(0.6, 0.05, 0.0))
	await press_dodge()
	player.controls.move.x = 0.0
	await frames(2)
	assert_false(player.get_collision_layer_value(Player.LAYER_BODY))
	await frames(60)
	assert_true(player.get_collision_layer_value(Player.LAYER_BODY), "solide une fois sorti")


## Chaque coup de Croc qui porte fait jaillir une gerbe de sang de l'ennemi,
## qui disparaît une fois retombée.
func test_croc_hit_sprays_blood() -> void:
	await make_room([], [], Vector3(0.0, 0.0, 0.0))
	var enemy := make_passive(await add_penitent(Vector3(1.2, 0.0, 0.0)))
	await settle()
	assert_eq(get_tree().get_nodes_in_group(BloodSpray.GROUP).size(), 0)
	press_attack()
	assert_gt(await frames_until(func() -> bool: return get_tree().get_nodes_in_group(BloodSpray.GROUP).size() > 0, 40), -1, "gerbe au coup")
	var spray := get_tree().get_nodes_in_group(BloodSpray.GROUP)[0] as BloodSpray
	assert_eq(spray.direction, 1.0, "dans le sens du coup")
	assert_gt(spray.global_position.y, enemy.global_position.y + 0.8, "à hauteur de poitrine")
	await frames(90)
	assert_eq(get_tree().get_nodes_in_group(BloodSpray.GROUP).size(), 0, "disparue une fois retombée")


## La gerbe est déjà à sa place quand elle entre dans la scène : sinon des
## gouttes partent aussi de l'origine de la salle.
func test_blood_starts_at_the_wound() -> void:
	await make_room()
	room.position = Vector3(3.0, 0.0, 0.0)
	var at := Vector3(10.0, 1.2, 0.5)
	var entered: Array[Vector3] = []
	room.child_entered_tree.connect(func(node: Node) -> void: entered.append((node as Node3D).global_position))
	BloodSpray.spawn(room, at, 1.0)
	assert_eq(entered.size(), 1)
	assert_almost_eq(entered[0], at, Vector3.ONE * 0.001)


## L'onde du Psaume n'est pas une lame : pas de sang.
func test_psalm_does_not_spray_blood() -> void:
	await make_room([], [], Vector3(0.0, 0.0, 0.0))
	var enemy := make_passive(await add_penitent(Vector3(2.0, 0.0, 0.0)))
	await settle()
	player.add_extase(100.0)
	press_psalm()
	await frames(60)
	assert_lt(enemy.health.health, enemy.stats.max_health, "l'onde a frappé")
	assert_eq(get_tree().get_nodes_in_group(BloodSpray.GROUP).size(), 0)
