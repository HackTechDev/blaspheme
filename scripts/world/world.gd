class_name World
extends Node3D
## Le monde : possède ce qui dure d'une salle à l'autre (héros, caméra, rendu,
## interfaces, lumière de mise au point, vitesse du jeu) et charge les salles
## une à une. Franchir une porte (`Passage`) : fondu au noir, changement de
## salle, retour de l'image à l'entrée correspondante.

## Salles du monde. Chemins et non scènes préchargées : une seule salle est en
## mémoire à la fois.
const ROOMS: Dictionary[StringName, String] = {
	&"chapel": "res://scenes/levels/test_chapel/test_chapel.tscn",
	&"cloister": "res://scenes/levels/cloister/cloister.tscn",
}
## Durée de chaque moitié du fondu entre deux salles (s).
const TRAVEL_FADE := 0.25

@export var start_room: StringName = &"chapel"
@export var start_passage: StringName = &"start"
## Éclairage au lancement (0 normal à 2 maximal, voir `Room.LIGHT_LEVEL_NAMES`).
@export var start_light_level: int = 0
## Vitesse du jeu (`Engine.time_scale`) tant que le monde est chargé :
## déplacements, combat et animations du héros et des ennemis ensemble, sans
## changer les distances (sauts, roulade, ruées). 1,3 : 30 % plus vif.
@export var game_speed: float = 1.3
## Bulles d'aide des salles qui en ont.
@export var show_hints: bool = true

var room: Room
## Niveau d'éclairage de mise au point, gardé d'une salle à l'autre.
var light_level := 0
var _travelling := false

@onready var player: Player = $Player
@onready var camera: SideCamera = $SideCamera
@onready var _pixel: PixelRenderer = $PixelRenderer
@onready var _hud: PlayerHud = $PlayerHud


func _ready() -> void:
	Engine.time_scale = game_speed
	light_level = start_light_level
	GameState.new_game()
	EventBus.player_respawned.connect(func(_p: Node3D) -> void: camera.snap())
	_load_room(start_room, start_passage)


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _physics_process(_delta: float) -> void:
	if _travelling or not _can_travel():
		return
	var door := room.door_at(player.global_position)
	if door != null:
		travel(door.target_room, door.target_passage)


## Pas de changement de salle au milieu d'un coup reçu, d'une attaque au sol
## ou de la mort : la porte attend que le héros reprenne la main.
func _can_travel() -> bool:
	return player.state == Player.State.GROUND or player.state == Player.State.AIR or player.state == Player.State.ROLL


func is_travelling() -> bool:
	return _travelling


## Passe dans la salle `room_id` par son passage `passage_id`. Héros et salle
## sont figés jusqu'au noir ; le héros est rendu au joueur dès que l'image
## revient.
func travel(room_id: StringName, passage_id: StringName) -> void:
	if _travelling:
		return
	_travelling = true
	player.process_mode = Node.PROCESS_MODE_DISABLED
	room.process_mode = Node.PROCESS_MODE_DISABLED
	await _hud.fade_to(1.0, TRAVEL_FADE).finished
	player.process_mode = Node.PROCESS_MODE_INHERIT
	_load_room(room_id, passage_id)
	_hud.fade_to(0.0, TRAVEL_FADE)
	_travelling = false


func _load_room(room_id: StringName, passage_id: StringName) -> void:
	if room != null:
		# Hors de l'arbre tout de suite : ses ennemis, sa lumière et ses murs
		# ne doivent pas côtoyer ceux de la nouvelle salle.
		remove_child(room)
		room.queue_free()
	room = (load(ROOMS[room_id]) as PackedScene).instantiate() as Room
	room.room_id = room_id
	room.show_hints = show_hints
	room.enemies_spawned.connect(_pixel.refresh_models)
	add_child(room)
	room.enter(player, camera, passage_id)
	room.set_light_level(light_level)
	camera.bounds = room.bounds
	camera.snap()


# --- Éclairage de mise au point --------------------------------------------

func cycle_light_level() -> int:
	set_light_level((light_level + 1) % Room.LIGHT_LEVEL_NAMES.size())
	return light_level


func set_light_level(level: int) -> void:
	room.set_light_level(level)
	light_level = room.light_level
