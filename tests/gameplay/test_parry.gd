extends RoomTest
## Parade, contre, exécution, Extase et Psaume du Glas.


func _ready_to_fight() -> void:
	player.running = false
	player.armed = true
	await settle()


## Pénitent devant le héros, prêt à frapper ; attend la fin de son annonce
## (`telegraph` atteint `level`).
func _penitent_about_to_strike(level: float = 0.85) -> Penitent:
	var enemy := await add_penitent(Vector3(1.6, 0.0, 0.0), -1.0)
	await frames_until(func() -> bool: return enemy.model.telegraph >= level, 150)
	return enemy


func test_parry_blocks_sweep_and_staggers_enemy() -> void:
	await make_room()
	await _ready_to_fight()
	var enemy := await _penitent_about_to_strike()
	watch_signals(player)
	watch_signals(enemy)
	await press_parry()
	assert_eq(player.state, Player.State.PARRY)
	assert_gt(await frames_until(func() -> bool: return enemy.state == Enemy.State.STAGGER, 30), -1, "paré : déséquilibré")
	assert_almost_eq(player.health.health, player.stats.max_health, 0.01, "pas de dégâts")
	assert_signal_emitted(player, "parried")
	assert_signal_emitted(enemy, "parried")
	assert_almost_eq(player.extase, player.stats.extase_per_parry, 0.01)


func test_parry_too_early_fails() -> void:
	await make_room()
	await _ready_to_fight()
	var enemy := await add_penitent(Vector3(1.6, 0.0, 0.0), -1.0)
	await frames_until(func() -> bool: return enemy.state == Enemy.State.WINDUP, 90)
	await press_parry()
	await frames_until(func() -> bool: return enemy.state == Enemy.State.RECOVER, 90)
	assert_almost_eq(player.health.health, player.stats.max_health - enemy.stats.attacks[0].damage, 0.01, "fenêtre passée")
	assert_eq(player.extase, 0.0)


func test_unparryable_and_back_hits_go_through() -> void:
	await make_room()
	await _ready_to_fight()
	var source := Node3D.new()
	room.add_child(source)
	source.global_position = Vector3(1.5, 0.0, 0.0)
	await press_parry()
	var red := Hit.make(10.0, -1.0, 0.0, source)
	red.parryable = false
	assert_true(player.take_hit(red), "imparable")
	assert_false(red.parried)
	await frames(80)
	await press_parry()
	source.global_position = Vector3(-1.5, 0.0, 0.0)
	var behind := Hit.make(10.0, 1.0, 0.0, source)
	assert_true(player.take_hit(behind), "dans le dos")


func test_counter_stuns_then_execution_kills() -> void:
	await make_room()
	await _ready_to_fight()
	var enemy := await _penitent_about_to_strike()
	await press_parry()
	await frames_until(func() -> bool: return enemy.state == Enemy.State.STAGGER, 30)
	await frames(2)
	await press_attack()
	assert_eq(player.attack_kind(), Player.ATTACK_COUNTER, "contre")
	assert_gt(await frames_until(func() -> bool: return enemy.state == Enemy.State.STUNNED, 30), -1, "contré : étourdi")
	assert_almost_eq(enemy.health.health, enemy.stats.max_health - player.stats.counter_attack.damage, 0.01)
	await frames_until(func() -> bool: return player.state == Player.State.GROUND, 60)
	assert_true(enemy.can_be_executed())
	watch_signals(player)
	await press_attack()
	assert_eq(player.attack_kind(), Player.ATTACK_EXECUTION, "exécution")
	assert_eq(enemy.state, Enemy.State.EXECUTED)
	assert_true(player.is_invulnerable(), "pas interrompu")
	assert_false(enemy.take_hit(Hit.make(5.0, 1.0, 0.0)), "seul le coup d'exécution porte")
	assert_gt(await frames_until(func() -> bool: return enemy.is_dead(), 60), -1)
	assert_signal_emitted(player, "executed")
	var s := player.stats
	assert_almost_eq(player.extase, s.extase_per_parry + s.extase_per_hit + s.extase_per_execution, 0.01)


func test_stun_wears_off() -> void:
	await make_room([], [], Vector3(-15.0, 0.0, 0.0))
	var enemy := make_passive(await add_penitent(Vector3(6.0, 0.0, 0.0)))
	var counter := Hit.make(5.0, 1.0, 0.0, player)
	counter.counter = true
	enemy.take_hit(counter)
	assert_eq(enemy.state, Enemy.State.STUNNED)
	enemy.take_hit(Hit.make(5.0, 1.0, 3.0, player, true))
	assert_eq(enemy.state, Enemy.State.STUNNED, "étourdi, il ne recule plus")
	await frames(ceili(enemy.stats.stun_time * 60.0) + 2)
	assert_ne(enemy.state, Enemy.State.STUNNED)


func test_parry_cancels_attack_recovery() -> void:
	await make_room()
	await _ready_to_fight()
	await press_attack()
	var a := player.stats.combo[0]
	await frames(ceili((a.startup + a.active) * 60.0) + 2)
	assert_eq(player.state, Player.State.ATTACK)
	await press_parry()
	assert_eq(player.state, Player.State.PARRY)


func test_parry_draws_the_weapon() -> void:
	await make_room()
	player.running = false
	await settle()
	assert_false(player.armed)
	await press_parry()
	assert_true(player.armed)
	assert_eq(player.state, Player.State.PARRY)
	await frames(ceili(player.stats.parry_time * 60.0) + 2)
	assert_eq(player.state, Player.State.GROUND, "parade manquée : retour en garde")


func test_hits_fill_extase() -> void:
	await make_room()
	await _ready_to_fight()
	var enemy := make_passive(await add_penitent(Vector3(1.3, 0.0, 0.0)))
	watch_signals(player)
	await press_attack()
	await frames_until(func() -> bool: return player.attack_kind() == -1, 60)
	assert_lt(enemy.health.health, enemy.health.max_health)
	assert_almost_eq(player.extase, player.stats.extase_per_hit, 0.01)
	assert_signal_emitted(player, "extase_changed")
	player.add_extase(1000.0)
	assert_almost_eq(player.extase, player.stats.max_extase, 0.01, "jauge pleine")


func test_psalm_needs_extase() -> void:
	await make_room()
	await _ready_to_fight()
	await press_psalm()
	assert_eq(player.state, Player.State.GROUND, "pas assez d'Extase")
	player.add_extase(player.stats.psalm_cost - 1.0)
	await press_psalm()
	assert_eq(player.state, Player.State.GROUND)


func test_psalm_strikes_all_around() -> void:
	await make_room()
	await _ready_to_fight()
	var front := make_passive(await add_penitent(Vector3(2.5, 0.0, 0.0)))
	var back := make_passive(await add_penitent(Vector3(-2.5, 0.0, 0.0), 1.0))
	var far := make_passive(await add_penitent(Vector3(6.0, 0.0, 0.0)))
	player.add_extase(60.0)
	watch_signals(player)
	await press_psalm()
	assert_eq(player.attack_kind(), Player.ATTACK_PSALM)
	assert_signal_emitted(player, "psalm_cast")
	assert_almost_eq(player.extase, 60.0 - player.stats.psalm_cost, 0.01)
	assert_true(player.is_invulnerable(), "pendant la prière")
	await frames_until(func() -> bool: return player.attack_kind() == -1, 90)
	var dmg := player.stats.psalm.damage
	assert_almost_eq(front.health.health, front.stats.max_health - dmg, 0.01, "devant")
	assert_almost_eq(back.health.health, back.stats.max_health - dmg, 0.01, "derrière")
	assert_almost_eq(far.health.health, far.stats.max_health, 0.01, "hors de portée")
	assert_lt(back.global_position.x, -2.5, "repoussé")
