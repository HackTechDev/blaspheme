extends Node
## Captures d'écran de la salle d'essai pour vérifier le rendu.
## godot --path . tools/screenshots.tscn -- <dossier de sortie> [turn]
## Avec « turn » : suite d'images d'un demi-tour en pleine course ; avec
## « descend » : descente du haut d'un mur jusqu'à pendre au rebord ; avec
## « climb » : enjambement du sarcophage puis escalade du grand mur ; avec
## « light » : les trois niveaux du bouton « Lumière » ; avec « walk » :
## marche, Croc rangé sur le côté puis sorti ; avec « pixel » : rendu normal,
## pixel 270 et pixel 180 (vue large, devant le grand mur, course) ; avec
## « combat » : enchaînement, attaques en l'air et vers le bas, Pénitent
## (repérage, préparation, coup), coup reçu et mort du héros ; avec « m3 » :
## parade, contre et exécution d'un Pénitent, Psaume, Desservant (taillade,
## ruée) et Hiérophante (chaînes, revers), puis les trois ennemis de près ;
## avec « depth » : le héros au fond, au milieu et devant ; avec « hints » :
## les bulles d'aide devant chaque obstacle du parcours et en combat ; avec
## « roll » : demi-tour en roulade sous le passage bas ; avec « rooms » : porte de la chapelle, fondu
## et cloître.

var level: World
var out_dir := "user://screenshots"
var frame := 0
var turn_mode := false
var descend_mode := false
var mode := ""


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		out_dir = args[0]
	turn_mode = args.size() > 1 and args[1] == "turn"
	descend_mode = args.size() > 1 and args[1] == "descend"
	mode = args[1] if args.size() > 1 else ""
	DirAccess.make_dir_recursive_absolute(out_dir)
	# Une image de physique par image rendue : sinon, quand le rendu est lent,
	# plusieurs images de physique passent entre deux captures (les actions
	# rapides, comme les attaques, sautent des étapes).
	Engine.max_physics_steps_per_frame = 1
	level = load("res://scenes/world/world.tscn").instantiate() as World
	add_child(level)
	level.player.controls.scripted = true


## Pas fixe : les images sont comptées en images de physique (60 par seconde).
func _physics_process(_delta: float) -> void:
	frame += 1
	if turn_mode:
		_turn_sequence()
		return
	if descend_mode:
		_descend_sequence()
		return
	if mode == "climb":
		_climb_sequence()
		return
	if mode == "walk":
		_walk_sequence()
		return
	if mode == "light":
		_light_sequence()
		return
	if mode == "pixel":
		_pixel_sequence()
		return
	if mode == "hints":
		_hints_sequence()
		return
	if mode == "rooms":
		_rooms_sequence()
		return
	if mode == "roll":
		_roll_sequence()
		return
	if mode == "depth":
		_depth_sequence()
		return
	if mode == "m3":
		_m3_sequence()
		return
	if mode == "combat":
		_combat_sequence()
		return
	var p := level.player
	var c := p.controls
	match frame:
		60:
			_shot("01_idle_wide")
		61:
			level.camera.distance = 4.0
			level.camera.elevation = 0.3
			level.camera.height = 1.1
			level.camera.look_ahead = 0.0
			level.camera.snap()
		75:
			_shot("02_idle_close")
		76:
			c.move.x = 1.0
		110:
			_shot("03_run_close")
		111:
			c.jump = true
		121:
			_shot("04_jump_close")
		150:
			c.jump = false
			c.move.x = 0.0
			p.teleport(Vector3(14.5, 0.0, 0.0))
			level.camera.snap()
		170:
			c.move.y = 1.0
		205:
			_shot("05_wall_close")
		255:
			_shot("06_wall_high_close")
		260:
			c.move.y = 0.0
			p.teleport(Vector3(20.0, 0.0, 0.0))
			level.camera.snap()
		280:
			c.dodge = true
		281:
			c.dodge = false
		290:
			_shot("07_roll_close")
		320:
			level.camera.distance = 13.0
			level.camera.elevation = 1.0
			level.camera.height = 1.5
			level.camera.look_ahead = 1.8
			p.teleport(Vector3(30.5, 0.0, 0.0))
			level.camera.snap()
		350:
			_shot("08_pit_wide")
		351:
			p.teleport(Vector3(55.0, 2.0, 0.0))
			level.camera.snap()
		380:
			_shot("09_altar_wide")
		381:
			p.teleport(Vector3(14.0, 0.0, 0.0))
			level.camera.snap()
		410:
			_shot("10_ledge_wide")
		420:
			get_tree().quit()


func _shot(shot_name: String) -> void:
	var image := get_viewport().get_texture().get_image()
	image.save_png(out_dir.path_join(shot_name + ".png"))
	# Rendu pixel-art : aussi le masque du contour (blanc = héros visible).
	var mask := level.get_node_or_null("PixelRenderer/OutlineMask") as SubViewport
	if mask != null and mask.render_target_update_mode != SubViewport.UPDATE_DISABLED:
		mask.get_texture().get_image().save_png(out_dir.path_join(shot_name + "_mask.png"))


## Gros plan : course vers la droite, demi-tour à l'image 80, une capture
## toutes les 2 images pendant le dérapage et la rotation.
func _turn_sequence() -> void:
	var c := level.player.controls
	if frame == 2:
		level.camera.distance = 5.0
		level.camera.elevation = 0.4
		level.camera.height = 1.0
		level.camera.look_ahead = 0.0
		level.camera.follow_rate = 30.0
	if frame == 30:
		c.move.x = 1.0
	if frame == 80:
		c.move.x = -1.0
	if frame >= 78 and frame <= 106 and frame % 2 == 0:
		_shot("turn_%03d" % frame)
	if frame == 110:
		get_tree().quit()


## Vue large : le héros sort par la porte du chœur (image 60), puis le cloître
## par endroits.
func _rooms_sequence() -> void:
	var p := level.player
	if frame == 2:
		p.running = true
		p.teleport(Vector3(59.0, 2.05, 0.0), 1.0)
		level.camera.snap()
	if frame == 50:
		_shot("rooms_1_porte")
		p.controls.move.x = 1.0
	if frame > 50 and frame <= 110 and frame % 6 == 0:
		_shot("rooms_2_passage_%03d" % frame)
	if frame == 112:
		p.controls.move.x = 0.0
		for e in get_tree().get_nodes_in_group(&"enemies"):
			(e as Enemy).set_physics_process(false)
	var spots: Array[Vector3] = [Vector3(1.5, 0.05, 0.0), Vector3(12.0, 1.05, 0.0), Vector3(24.0, 0.05, 0.0), Vector3(32.0, 1.25, 0.0)]
	for i in spots.size():
		if frame == 120 + i * 30:
			p.teleport(spots[i], 1.0)
			level.camera.snap()
		if frame == 145 + i * 30:
			_shot("rooms_3_cloitre_%d" % i)
	if frame == 240:
		get_tree().quit()


## Gros plan : roulade sous le passage bas, demi-tour à l'image 62.
func _roll_sequence() -> void:
	var p := level.player
	var c := p.controls
	if frame == 2:
		level.camera.distance = 5.0
		level.camera.elevation = 0.4
		level.camera.height = 0.7
		level.camera.look_ahead = 0.0
		level.camera.follow_rate = 30.0
		level.set_light_level(2)
		p.teleport(Vector3(22.8, 0.05, 0.0), 1.0)
		level.camera.snap()
	if frame == 30:
		c.move.x = 1.0
		c.dodge = true
	if frame == 31:
		c.dodge = false
	if frame == 62:
		c.move.x = -1.0
	if frame >= 58 and frame <= 88 and frame % 2 == 0:
		_shot("roll_%03d" % frame)
	if frame == 90:
		get_tree().quit()


## Gros plan : debout au bord du haut rebord, dos au vide ; bas à l'image
## 40, une capture toutes les 4 images.
func _descend_sequence() -> void:
	var p := level.player
	if frame == 2:
		level.camera.distance = 5.0
		level.camera.elevation = 0.4
		level.camera.height = 0.2
		level.camera.look_ahead = 0.0
		p.teleport(Vector3(15.45, 4.5, 0.0), 1.0)
		level.camera.snap()
	if frame == 40:
		p.controls.move.y = -1.0
	if frame == 42:
		p.controls.move.y = 0.0
	if frame >= 38 and frame <= 94 and frame % 4 == 2:
		_shot("descend_%03d" % frame)
	if frame == 96:
		get_tree().quit()


## Gros plan : enjambement du sarcophage (haut à l'image 30), puis escalade
## du grand mur (haut à l'image 120) ; une capture toutes les 6 images.
func _climb_sequence() -> void:
	var p := level.player
	var c := p.controls
	if frame == 2:
		level.camera.distance = 5.0
		level.camera.elevation = 0.4
		level.camera.height = 0.9
		level.camera.look_ahead = 0.0
		p.teleport(Vector3(11.5, 0.0, 0.0), 1.0)
		level.camera.snap()
		level.set_light_level(2)
		p.armed = false
	if frame == 30:
		c.move.y = 1.0
	if frame == 32:
		c.move.y = 0.0
	if frame == 90:
		p.teleport(Vector3(14.5, 0.0, 0.0), 1.0)
	if frame == 120:
		c.move.y = 1.0
	if frame >= 28 and frame <= 86 and frame % 6 == 4:
		_shot("vault_%03d" % frame)
	if frame >= 120 and frame <= 420 and frame % 20 == 0:
		_shot("wall_%03d" % frame)
	if frame == 422:
		get_tree().quit()


## Vue large : niveaux « normale », « forte », « maximale ».
func _light_sequence() -> void:
	if frame == 2:
		level.player.teleport(Vector3(17.0, 4.5, 0.0))
		level.camera.snap()
	for i in 3:
		if frame == 40 + i * 20:
			_shot("light_%d" % i)
			level.cycle_light_level()
			(level.get_node("Hud") as DebugHud)._refresh_light()
	if frame == 100:
		get_tree().quit()


## Gros plan : marche (Croc en main), arrêt, Croc rangé sur le côté, marche,
## course.
func _walk_sequence() -> void:
	var p := level.player
	var c := p.controls
	if frame == 2:
		level.camera.distance = 4.5
		level.camera.elevation = 0.3
		level.camera.height = 1.0
		level.camera.look_ahead = 0.0
		level.camera.follow_rate = 30.0
		level.set_light_level(2)
	if frame == 20:
		c.move.x = 1.0
	if frame >= 40 and frame <= 70 and frame % 6 == 4:
		_shot("walk_%03d" % frame)
	if frame == 72:
		c.move.x = 0.0
	if frame == 90:
		c.weapon_toggle = true
	if frame == 91:
		c.weapon_toggle = false
	if frame == 115:
		_shot("sheathed_115")
	if frame == 116:
		c.move.x = 1.0
	if frame >= 130 and frame <= 160 and frame % 6 == 4:
		_shot("walk_side_%03d" % frame)
	if frame == 170:
		c.run_toggle = true
	if frame == 171:
		c.run_toggle = false
	if frame >= 190 and frame <= 205 and frame % 5 == 0:
		_shot("run_%03d" % frame)
	if frame == 206:
		get_tree().quit()


## Pour chaque mode du bouton « Rendu » : vue large au départ, devant le
## grand mur (lumière forte), puis course (une image sur 4).
func _pixel_sequence() -> void:
	var p := level.player
	var c := p.controls
	var pixel := level.get_node("PixelRenderer") as PixelRenderer
	var step := frame % 200
	var m := frame / 200
	if m >= PixelRenderer.MODE_HEIGHTS.size():
		get_tree().quit()
		return
	var tag := PixelRenderer.MODE_NAMES[m].replace(" ", "_")
	match step:
		2:
			pixel.set_mode(m)
			level.set_light_level(0)
			c.move.x = 0.0
			p.teleport(Vector3(-2.0, 0.05, 0.0), 1.0)
			level.camera.snap()
		40:
			_shot("pixel_%s_1_wide" % tag)
		42:
			level.set_light_level(1)
			p.teleport(Vector3(13.8, 0.05, 0.0), 1.0)
			level.camera.snap()
		80:
			_shot("pixel_%s_2_wall" % tag)
		82:
			level.set_light_level(0)
			p.teleport(Vector3(46.0, 1.05, 0.0), -1.0)
			level.camera.snap()
		120:
			_shot("pixel_%s_3_choir" % tag)
		122:
			p.teleport(Vector3(-1.0, 0.05, 0.0), 1.0)
			level.camera.snap()
			p.running = true
			c.move.x = 1.0
		150, 154, 158, 162:
			_shot("pixel_%s_4_run_%d" % [tag, step])
		170:
			c.move.x = 0.0
			p.running = false


func _combat_sequence() -> void:
	var p := level.player
	var c := p.controls
	var cam := level.camera
	if frame == 2:
		cam.distance = 5.0
		cam.elevation = 0.4
		cam.height = 1.0
		cam.look_ahead = 0.0
		cam.follow_rate = 30.0
		level.set_light_level(1)
		p.teleport(Vector3(0.0, 0.05, 0.0), 1.0)
		cam.snap()
		# Pénitents figés pendant les attaques du héros.
		for enemy in get_tree().get_nodes_in_group(&"enemies"):
			enemy.process_mode = Node.PROCESS_MODE_DISABLED
	if frame == 199:
		for enemy in get_tree().get_nodes_in_group(&"enemies"):
			enemy.process_mode = Node.PROCESS_MODE_INHERIT
	# Enchaînement de trois coups (appuis mémorisés).
	if frame in [20, 30, 44]:
		c.attack = true
	if frame in [21, 31, 45]:
		c.attack = false
	if frame >= 20 and frame <= 86 and frame % 2 == 0:
		_shot("combo_%03d" % frame)
	# Attaque en l'air, puis vers le bas.
	if frame == 100:
		c.jump = true
	if frame == 112:
		c.jump = false
		c.attack = true
	if frame == 113:
		c.attack = false
	if frame >= 112 and frame <= 128 and frame % 3 == 1:
		_shot("air_%03d" % frame)
	if frame == 150:
		c.jump = true
	if frame == 160:
		c.jump = false
		c.move.y = -1.0
		c.attack = true
	if frame == 161:
		c.attack = false
	if frame >= 160 and frame <= 176 and frame % 3 == 1:
		_shot("down_%03d" % frame)
	if frame == 178:
		c.move.y = 0.0
	# Le Pénitent repère le héros, approche et frappe.
	if frame == 200:
		p.teleport(Vector3(2.6, 0.05, 0.0), 1.0)
		cam.distance = 6.5
		cam.snap()
	if frame >= 206 and frame <= 340 and frame % 6 == 0:
		_shot("penitent_%03d" % frame)
	# Coup fatal : effondrement puis fondu.
	if frame == 342:
		p.health.health = 1.0
	if frame >= 344 and frame <= 520 and frame % 8 == 0:
		_shot("death_%03d" % frame)
	if frame == 524:
		get_tree().quit()


var _m3_t := 0
var _m3_step := 0


## Parade, contre, exécution, Psaume, puis les deux nouveaux ennemis en
## action, puis portraits.
func _m3_sequence() -> void:
	var p := level.player
	var c := p.controls
	var cam := level.camera
	_m3_t += 1
	if frame == 2:
		cam.distance = 5.5
		cam.elevation = 0.4
		cam.height = 1.0
		cam.look_ahead = 0.0
		cam.follow_rate = 30.0
		level.set_light_level(1)
		p.armed = true
		p.running = false
		p.teleport(Vector3(3.8, 0.05, 0.0), 1.0)
		cam.snap()
	var enemies := get_tree().get_nodes_in_group(&"enemies")
	var penitent := enemies[0] as Enemy
	c.attack = false
	c.parry = false
	c.psalm = false
	match _m3_step:
		0:
			# Parade au dernier moment de l'annonce.
			if penitent.state == Enemy.State.WINDUP and penitent.model.telegraph >= 0.85:
				c.parry = true
				_next()
		1:
			if _m3_t % 2 == 0:
				_shot("parry_%03d" % frame)
			if penitent.state == Enemy.State.STAGGER and _m3_t > 6:
				c.attack = true
				_next()
		2:
			if _m3_t % 2 == 0:
				_shot("counter_%03d" % frame)
			if penitent.state == Enemy.State.STUNNED and p.state == Player.State.GROUND and _m3_t > 30:
				c.attack = true
				_next()
		3:
			if _m3_t % 3 == 0:
				_shot("execution_%03d" % frame)
			if _m3_t > 110:
				p.add_extase(100.0)
				c.psalm = true
				_next()
		4:
			if _m3_t % 3 == 0:
				_shot("psalm_%03d" % frame)
			if _m3_t > 75:
				p.teleport((enemies[1] as Enemy).global_position + Vector3(-3.0, 0.05, 0.0), 1.0)
				(enemies[1] as Enemy).facing = -1.0
				p.health.reset(1000.0)
				cam.distance = 6.0
				cam.snap()
				_next()
		5:
			# Desservant : approche, taillade, ruée.
			if _m3_t % 4 == 0:
				_shot("desservant_%03d" % frame)
			if _m3_t > 240:
				p.teleport((enemies[3] as Enemy).global_position + Vector3(-4.0, 0.05, 0.0), 1.0)
				cam.distance = 8.0
				cam.snap()
				_next()
		6:
			if _m3_t % 4 == 0:
				_shot("hierophant_%03d" % frame)
			if _m3_t > 300:
				for enemy in enemies:
					enemy.process_mode = Node.PROCESS_MODE_DISABLED
				_next()
		7:
			# Portraits : chaque ennemi de près, de profil.
			var who: Array[int] = [0, 1, 3]
			var k := _m3_t / 20
			if k >= who.size():
				get_tree().quit()
				return
			if _m3_t % 20 == 1:
				var e := enemies[who[k]] as Enemy
				p.teleport(e.global_position + Vector3(-1.0, 0.05, 0.0), 1.0)
				cam.distance = 4.5
				cam.height = 1.0
				cam.snap()
			if _m3_t % 20 == 12:
				_shot("portrait_%d" % k)


func _next() -> void:
	_m3_step += 1
	_m3_t = 0


## Profondeur : le héros va au fond, revient au milieu puis va devant.
func _depth_sequence() -> void:
	var p := level.player
	var c := p.controls
	if frame == 2:
		level.set_light_level(1)
		p.teleport(Vector3(3.0, 0.05, 0.0), 1.0)
		level.camera.snap()
	if frame == 30:
		c.depth = -1.0
	if frame == 130:
		_shot("depth_back")
		c.depth = 1.0
	if frame == 168:
		c.depth = 0.0
		_shot("depth_middle")
		c.depth = 1.0
	if frame == 230:
		_shot("depth_front")
		get_tree().quit()


## Bulles d'aide : le héros posé devant chaque obstacle (Croc rangé, sauf
## devant la marche), puis face au premier Pénitent.
func _hints_sequence() -> void:
	var p := level.player
	var spots: Array = [
		["start", Vector3(-2.0, 0.05, 0.0), false],
		["marche", Vector3(5.6, 0.05, 0.0), true],
		["sarcophage", Vector3(11.2, 0.05, 0.0), false],
		["mur", Vector3(14.2, 0.05, 0.0), false],
		["haut_du_mur", Vector3(19.6, 4.55, 0.0), false],
		["passage", Vector3(22.6, 0.05, 0.0), false],
		["bord_fosse", Vector3(29.3, 0.05, 0.0), false],
		["plateforme", Vector3(32.4, -4.95, 0.0), false],
		["choeur", Vector3(46.8, 1.05, 0.0), false],
	]
	var i := frame / 50
	var step := frame % 50
	if i >= spots.size():
		if frame == spots.size() * 50 + 2:
			for e in get_tree().get_nodes_in_group(&"enemies"):
				if e is Enemy and (e as Enemy).home.x > 5.0 and (e as Enemy).home.x < 6.0:
					p.teleport(Vector3(3.0, 0.05, 0.0), 1.0)
					level.camera.snap()
		if frame == spots.size() * 50 + 60:
			_shot("hints_combat")
			get_tree().quit()
		return
	if step == 2:
		for e in get_tree().get_nodes_in_group(&"enemies"):
			if e is Enemy and absf((e as Enemy).home.x - 5.5) > 0.1:
				(e as Enemy).set_physics_process(false)
		p.armed = spots[i][2]
		p.teleport(spots[i][1], 1.0)
		level.camera.snap()
	if step == 45:
		_shot("hints_%d_%s" % [i, spots[i][0]])
