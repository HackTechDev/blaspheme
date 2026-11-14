extends SceneTree
## Écrit les réglages des ennemis (`data/enemies/*.tres`) à partir des
## valeurs ci-dessous : plus lisible et plus sûr que d'éditer à la main les
## listes d'attaques. Lancer avec :
## godot --headless --path . --script res://tools/make_enemy_data.gd


func _init() -> void:
	_save("penitent", _penitent())
	_save("desservant", _desservant())
	_save("hierophant", _hierophant())
	quit()


func _save(enemy: String, stats: EnemyStats) -> void:
	var path := "res://data/enemies/%s.tres" % enemy
	var err := ResourceSaver.save(stats, path)
	print("%s : %s" % [path, "écrit" if err == OK else error_string(err)])


## Pénitent enchaîné : valeurs par défaut d'`EnemyStats` (lent, lourd, un
## balayage parable).
func _penitent() -> EnemyStats:
	return EnemyStats.new()


## Desservant : rapide, fragile, sans résistance pendant ses attaques.
func _desservant() -> EnemyStats:
	var s := EnemyStats.new()
	s.max_health = 35.0
	s.hurt_time = 0.3
	s.knockback_scale = 1.0
	s.hyper_armor = false
	s.walk_speed = 1.3
	s.chase_speed = 3.0
	s.accel = 14.0
	s.patrol_range = 3.0
	s.patrol_pause = 0.5
	s.sight_range = 7.5
	s.alert_time = 0.35
	s.stagger_time = 1.1
	s.stun_time = 2.6
	# Taillade au scalpel (parable), puis ruée crochet en avant (imparable)
	# quand le héros est à distance moyenne.
	var slash := EnemyAttack.make(0.0, 1.3, 0.45, 0.25, 0.15, 0.45, 0.5, 12.0, 2.5).with_zone(0.0, 1.4, 0.5, 1.7)
	var rush := EnemyAttack.make(2.4, 4.0, 0.6, 0.35, 0.35, 0.8, 2.5, 18.0, 14.0, false).with_zone(0.0, 1.4, 0.3, 1.6)
	s.attacks = [slash, rush]
	return s


## Hiérophante : garde ses distances, chaînes sous le héros (imparable),
## revers de près (parable).
func _hierophant() -> EnemyStats:
	var s := EnemyStats.new()
	s.max_health = 45.0
	s.hurt_time = 0.4
	s.knockback_scale = 0.8
	s.hyper_armor = false
	s.walk_speed = 0.6
	s.chase_speed = 0.9
	s.accel = 6.0
	s.patrol_range = 1.5
	s.patrol_pause = 1.6
	s.keep_distance = 4.0
	s.sight_range = 10.0
	s.sight_behind = 2.0
	s.sight_height = 7.5
	s.alert_time = 0.5
	s.lose_time = 3.0
	var backhand := EnemyAttack.make(0.0, 1.6, 0.5, 0.25, 0.15, 0.6, 0.8, 10.0, 0.5).with_zone(0.0, 1.5, 0.4, 1.9)
	backhand.knockback = 7.0
	var chains := EnemyAttack.make(1.8, 9.0, 1.1, 0.55, 0.35, 1.0, 1.6, 18.0, 0.0, false).with_zone(-0.6, 0.6, 0.0, 2.4)
	chains.depth = 0.45
	chains.at_target = true
	s.attacks = [backhand, chains]
	return s
