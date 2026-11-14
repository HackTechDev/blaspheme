extends RoomTest
## Critère de fin de M2 : un combat complet contre un Pénitent, joué comme un
## joueur le ferait. Le héros attend que le Pénitent s'engage, roule à
## travers lui pendant l'éclat qui annonce son coup, puis frappe pendant son
## retour (ou quand il est à portée et ne prépare pas d'attaque).


func test_player_defeats_penitent() -> void:
	await make_room([], [], Vector3(-2.0, 0.0, 0.0))
	player.running = true
	player.armed = true
	var enemy := await add_penitent(Vector3(4.0, 0.0, 0.0), -1.0)
	var c := player.controls
	var rolls := 0
	# Tableau : une fonction anonyme capture les variables par valeur.
	var hits: Array[Node3D] = []
	player.hit_target.connect(func(t: Node3D) -> void: hits.append(t))
	for i in 60 * 40:
		c.attack = false
		c.dodge = false
		c.move.x = 0.0
		if enemy.is_dead() or player.is_dead():
			break
		var dx := enemy.global_position.x - player.global_position.x
		var dir := signf(dx) if dx != 0.0 else 1.0
		var threat := enemy.state == Penitent.State.WINDUP or enemy.state == Penitent.State.STRIKE
		if threat:
			if enemy.model.telegraph > 0.6 and absf(dx) < 2.6 and player.state != Player.State.ROLL and i % 2 == 0:
				# Roulade à travers lui au moment de l'éclat.
				c.move.x = dir
				c.dodge = true
				rolls += 1
		elif absf(dx) > 1.3:
			c.move.x = dir
		elif i % 2 == 0:
			# Frappe, tourné vers lui.
			c.move.x = dir
			c.attack = true
		await frames(1)
	c.release_all()
	assert_true(enemy.is_dead(), "Pénitent vaincu")
	assert_false(player.is_dead(), "le héros survit")
	assert_gt(rolls, 0, "au moins une esquive")
	assert_gte(hits.size(), 4, "un enchaînement complet et un coup de plus (50 points de vie)")
	gut.p("Combat : %d coups portés, %d roulades, vie restante %d" % [hits.size(), rolls, int(player.health.health)])
