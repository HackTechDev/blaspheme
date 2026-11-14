class_name SideCamera
extends Node3D
## Caméra de profil, en plongée, qui suit le héros sur le plan XY.
##
## Perspective à faible focale : le décor en profondeur défile moins vite que
## le plan de jeu (parallaxe naturelle). Le cadre anticipe la direction du
## regard, suit plus vite en chute, et reste dans les limites de la salle.
## Elle tremble brièvement quand un coup porte (plus fort sur le héros).

@export var target_path: NodePath
## Distance au plan de jeu (z = 0) et angle de champ vertical.
@export var distance: float = 13.0
@export var fov: float = 40.0
## Hauteur du point visé au-dessus des pieds du héros.
@export var height: float = 1.5
## Plongée : la caméra est plus haute que le point visé (3,5 m à 13 m de
## distance, environ 15°), pour lire la profondeur comme dans un beat'em
## all : plus le héros va au fond, plus il monte à l'écran. Plus haut, les
## plateformes (profondes de 4 m) cacheraient le héros qui passe dessous.
@export var elevation: float = 3.5
@export var look_ahead: float = 1.8
@export var follow_rate: float = 6.0
@export var vertical_rate: float = 3.5
@export var fall_rate: float = 9.0
## Limites de la salle (plan z = 0) ; une taille nulle les désactive.
@export var bounds: Rect2 = Rect2()

var _focus := Vector3.ZERO
var _ahead := 0.0
var _target: Node3D
## Amplitude du tremblement (m), qui s'amortit.
var _shake := 0.0
var _shake_t := 0.0

@onready var camera: Camera3D = $Camera3D


func _ready() -> void:
	camera.fov = fov
	_target = get_node_or_null(target_path) as Node3D
	EventBus.hit_landed.connect(_on_hit_landed)
	EventBus.parry_landed.connect(_on_parry_landed)
	snap()


## Tremblement d'amplitude `amount` (m).
func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


func _on_hit_landed(target: Node3D, hit: Hit) -> void:
	if target == _target:
		shake(0.12)
	else:
		shake(0.07 if hit.heavy else 0.035)


func _on_parry_landed(_player: Node3D, _enemy: Node3D) -> void:
	shake(0.06)


## Place la caméra sur sa cible sans transition.
func snap() -> void:
	if _target == null:
		return
	var facing := _target_facing()
	_ahead = facing * look_ahead
	_focus = _clamp(Vector3(_target.global_position.x + _ahead, _target.global_position.y + height, 0.0))
	_place()
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	if _target == null:
		return
	_ahead = lerpf(_ahead, _target_facing() * look_ahead, 1.0 - exp(-2.0 * delta))
	var goal := Vector3(_target.global_position.x + _ahead, _target.global_position.y + height, 0.0)
	_focus.x = lerpf(_focus.x, goal.x, 1.0 - exp(-follow_rate * delta))
	var rate := fall_rate if goal.y < _focus.y - 1.0 else vertical_rate
	_focus.y = lerpf(_focus.y, goal.y, 1.0 - exp(-rate * delta))
	_focus = _clamp(_focus)
	_shake = maxf(_shake - delta * 0.6, 0.0)
	_shake_t += delta
	_place()


func _place() -> void:
	global_position = _focus
	camera.position = Vector3(0.0, elevation, distance)
	camera.look_at(global_position, Vector3.UP)
	if _shake > 0.0:
		camera.position += Vector3(sin(_shake_t * 61.0), sin(_shake_t * 47.0 + 1.3), 0.0) * _shake


func _target_facing() -> float:
	var player := _target as Player
	return player.facing if player != null else 1.0


## Garde le cadre (sur le plan de jeu) dans `bounds`.
func _clamp(focus: Vector3) -> Vector3:
	if bounds.size == Vector2.ZERO:
		return focus
	var half_h := distance * tan(deg_to_rad(fov) * 0.5)
	var size := get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(16.0, 9.0)
	var half_w := half_h * size.x / maxf(size.y, 1.0)
	var out := focus
	out.x = bounds.get_center().x if bounds.size.x < 2.0 * half_w else clampf(focus.x, bounds.position.x + half_w, bounds.end.x - half_w)
	out.y = bounds.get_center().y if bounds.size.y < 2.0 * half_h else clampf(focus.y, bounds.position.y + half_h, bounds.end.y - half_h)
	return out
