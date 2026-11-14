class_name RoomTest
extends GutTest
## Base des tests de déplacement : salle construite à la demande (blocs et
## plateformes), héros piloté par ses `controls`, attente en images de physique.

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const PENITENT_SCENE := preload("res://scenes/enemies/penitent.tscn")
const DESSERVANT_SCENE := preload("res://scenes/enemies/desservant.tscn")
const HIEROPHANT_SCENE := preload("res://scenes/enemies/hierophant.tscn")

var room: Room
var player: Player


func before_each() -> void:
	seed(1234)


func after_each() -> void:
	if is_instance_valid(room):
		get_tree().root.remove_child(room)
		room.free()
	room = null
	player = null


## Crée une salle avec un sol (dessus à y = 0, de x = -20 à 40), les blocs et
## plateformes donnés, et le héros posé à `spawn`.
func make_room(blocks: Array[Rect2] = [], platforms: Array[Rect2] = [], spawn: Vector3 = Vector3.ZERO, floor_rect: Rect2 = Rect2(-20.0, -2.0, 60.0, 2.0)) -> Player:
	room = Room.new()
	room.name = "TestRoom"
	get_tree().root.add_child(room)
	if floor_rect.size != Vector2.ZERO:
		room.add_block(floor_rect)
	for rect in blocks:
		room.add_block(rect)
	for rect in platforms:
		room.add_platform(rect)
	player = PLAYER_SCENE.instantiate() as Player
	player.controls.scripted = true
	room.add_child(player)
	# Les tests de déplacement partent en course, le Croc sur le côté (mains
	# libres pour enjamber et escalader) ; `test_walk_and_weapon.gd` vérifie
	# l'allure et l'arme par défaut.
	player.running = true
	player.armed = false
	player.teleport(spawn)
	room.register_player(player)
	await frames(2)
	return player


## Place un Pénitent dans la salle (pieds à `at`), tourné vers `facing`.
func add_penitent(at: Vector3, facing: float = -1.0) -> Penitent:
	var enemy := room.add_enemy(PENITENT_SCENE, at, facing) as Penitent
	await frames(1)
	return enemy


func add_desservant(at: Vector3, facing: float = -1.0) -> Desservant:
	var enemy := room.add_enemy(DESSERVANT_SCENE, at, facing) as Desservant
	await frames(1)
	return enemy


func add_hierophant(at: Vector3, facing: float = -1.0) -> Hierophant:
	var enemy := room.add_enemy(HIEROPHANT_SCENE, at, facing) as Hierophant
	await frames(1)
	return enemy


## Rend un ennemi passif (il ne voit plus le héros) : tests des attaques du
## héros sans riposte.
func make_passive(enemy: Enemy) -> Enemy:
	enemy.stats = enemy.stats.duplicate() as EnemyStats
	enemy.stats.sight_range = 0.0
	return enemy


## Appuie sur attaque pendant une image, puis relâche.
func press_attack() -> void:
	player.controls.attack = true
	await frames(1)
	player.controls.attack = false


## Laisse le héros se poser au sol.
func settle(max_frames: int = 120) -> void:
	await frames_until(func() -> bool: return player.is_grounded(), max_frames)


func frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


## Attend que `condition` soit vraie, au plus `max_frames` images de physique.
## Renvoie le nombre d'images écoulées, ou -1 si elle ne l'est jamais devenue.
func frames_until(condition: Callable, max_frames: int) -> int:
	for i in max_frames:
		await get_tree().physics_frame
		if condition.call():
			return i
	return -1


## Appuie sur saut pendant `held` images, puis relâche.
func press_jump(held: int = 1) -> void:
	player.controls.jump = true
	await frames(held)
	player.controls.jump = false


## Appuie sur parade pendant une image, puis relâche.
func press_parry() -> void:
	player.controls.parry = true
	await frames(1)
	player.controls.parry = false


func press_psalm() -> void:
	player.controls.psalm = true
	await frames(1)
	player.controls.psalm = false


func press_dodge() -> void:
	player.controls.dodge = true
	await frames(1)
	player.controls.dodge = false


## Appuie sur une bascule de `controls` (« run_toggle », « weapon_toggle »)
## pendant une image.
func press_toggle(field: StringName) -> void:
	player.controls.set(field, true)
	await frames(1)
	player.controls.set(field, false)
	await frames(1)
