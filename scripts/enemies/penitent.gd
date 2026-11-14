class_name Penitent
extends CharacterBody3D
## Pénitent enchaîné : fidèle lent qui traîne un fléau à chaîne et frappe en
## balayant au ras du sol.
##
## Machine à états : patrouille autour de son point de départ, repérage du
## héros (court temps de réaction), poursuite, préparation annoncée (pose,
## puis éclat lumineux de la boule de fer), coup balayé, retour (moment de
## punir), recul quand il est frappé hors de ses attaques. Un coup lourd
## interrompt aussi sa préparation. Le héros le traverse (pas de collision
## entre eux) : on passe derrière lui en roulant.

signal state_changed(state: State)
signal died

enum State { PATROL, ALERT, CHASE, WINDUP, STRIKE, RECOVER, HURT, DEAD }

const MASK_WORLD := 1
const MASK_PLAYER := 4
const LAYER_ENEMIES := 8
const GRAVITY := 30.0
const MAX_FALL := 20.0
## Hauteur des yeux et du torse visé (repérage).
const EYE_HEIGHT := 1.4

@export var stats: EnemyStats
## 1 vers la droite (+X), -1 vers la gauche.
@export var facing: float = -1.0

var state: State = State.PATROL
var target: Player
## Point de départ (patrouille, réapparition).
var home := Vector3.ZERO
var home_facing := -1.0

var _state_t := 0.0
var _cooldown := 0.0
var _pause_t := 0.0
var _lost_t := 0.0
var _hit_done := false
var _telegraphed := false
var _step_t := 0.0
## Orientation affichée (-1 à 1, 0 face caméra), qui suit `facing`.
var _turn := -1.0

@onready var health: HealthComponent = $Health
@onready var model: PenitentModel = $Visual/Model
@onready var _visual: Node3D = $Visual


func _ready() -> void:
	add_to_group(&"enemies")
	if stats == null:
		stats = load("res://data/enemies/penitent.tres") as EnemyStats
	health.reset(stats.max_health)
	home = global_position
	home_facing = facing
	_turn = facing
	_update_visual(0.0)


## Remet l'ennemi à son point de départ, en pleine santé (réapparition du
## héros).
func reset() -> void:
	health.reset(stats.max_health)
	global_position = home
	velocity = Vector3.ZERO
	facing = home_facing
	_turn = facing
	collision_layer = LAYER_ENEMIES
	_cooldown = 0.0
	_lost_t = 0.0
	_set_state(State.PATROL)
	model.reset_pose()
	reset_physics_interpolation()


func is_dead() -> bool:
	return state == State.DEAD


func _physics_process(delta: float) -> void:
	_state_t += delta
	_cooldown = maxf(_cooldown - delta, 0.0)
	if target == null or not is_instance_valid(target):
		target = get_tree().get_first_node_in_group(&"player") as Player
	match state:
		State.PATROL:
			_update_patrol(delta)
		State.ALERT:
			_brake(delta)
			_face_target()
			if _state_t >= stats.alert_time:
				_set_state(State.CHASE)
		State.CHASE:
			_update_chase(delta)
		State.WINDUP:
			_brake(delta)
			if not _telegraphed and _state_t >= stats.windup - stats.telegraph_time:
				_telegraphed = true
				Sfx.play_at(&"telegraph", global_position + Vector3.UP * 1.2, -6.0, 0.0)
			if _state_t >= stats.windup:
				_set_state(State.STRIKE)
				Sfx.play_at(&"chain_swing", global_position + Vector3.UP, -3.0)
		State.STRIKE:
			velocity.x = facing * stats.lunge * (1.0 - _state_t / stats.active)
			_strike()
			if _state_t >= stats.active:
				_set_state(State.RECOVER)
		State.RECOVER:
			_brake(delta)
			if _state_t >= stats.recovery:
				_cooldown = stats.cooldown
				_set_state(State.CHASE)
		State.HURT:
			velocity.x = move_toward(velocity.x, 0.0, 10.0 * delta)
			if _state_t >= stats.hurt_time:
				_set_state(State.CHASE)
		State.DEAD:
			velocity.x = move_toward(velocity.x, 0.0, 10.0 * delta)
	velocity.y = maxf(velocity.y - GRAVITY * delta, -MAX_FALL)
	velocity.z = 0.0
	move_and_slide()
	if absf(position.z) > 0.0001:
		position.z = 0.0
	_update_visual(delta)


func _set_state(next: State) -> void:
	state = next
	_state_t = 0.0
	_hit_done = false
	_telegraphed = false
	state_changed.emit(next)


# --- Déplacements -----------------------------------------------------------

func _update_patrol(delta: float) -> void:
	if _can_see_target():
		_face_target()
		_set_state(State.ALERT)
		Sfx.play_at(&"alert", global_position + Vector3.UP * 1.4, -6.0)
		return
	if _pause_t > 0.0:
		_pause_t -= delta
		_brake(delta)
		if _pause_t <= 0.0:
			facing = -facing
		return
	var out := (global_position.x - home.x) * facing > stats.patrol_range
	if out or not _can_walk(facing):
		_pause_t = stats.patrol_pause
		_brake(delta)
		return
	_walk(facing * stats.walk_speed, delta)


func _update_chase(delta: float) -> void:
	if target == null or target.is_dead():
		_set_state(State.PATROL)
		return
	if _can_see_target(true):
		_lost_t = 0.0
	else:
		_lost_t += delta
		if _lost_t >= stats.lose_time:
			_set_state(State.PATROL)
			return
	var dx := target.global_position.x - global_position.x
	var dy := target.global_position.y - global_position.y
	if absf(dx) > 0.25:
		facing = signf(dx)
	if absf(dx) <= stats.attack_range and absf(dy) < 1.2:
		_brake(delta)
		if _cooldown <= 0.0:
			_set_state(State.WINDUP)
		return
	if _can_walk(facing):
		_walk(facing * stats.chase_speed, delta)
	else:
		_brake(delta)


func _walk(speed: float, delta: float) -> void:
	velocity.x = move_toward(velocity.x, speed, stats.accel * delta)
	# Chaîne traînée à chaque pas.
	_step_t += delta * absf(velocity.x)
	if _step_t >= 0.7:
		_step_t = 0.0
		Sfx.play_at(&"chain_drag", global_position, -14.0, 0.15)


func _brake(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, stats.accel * 1.5 * delta)


func _face_target() -> void:
	if target != null:
		var dx := target.global_position.x - global_position.x
		if absf(dx) > 0.1:
			facing = signf(dx)


## Vrai s'il peut avancer dans le sens `dir` : pas de mur juste devant, du sol
## sous le pas suivant (il ne tombe pas des bords).
func _can_walk(dir: float) -> bool:
	var space := get_world_3d().direct_space_state
	var from := global_position + Vector3(0.0, 0.8, 0.0)
	var wall := PhysicsRayQueryParameters3D.create(from, from + Vector3(dir * 0.6, 0.0, 0.0), MASK_WORLD, [get_rid()])
	if not space.intersect_ray(wall).is_empty():
		return false
	var ahead := global_position + Vector3(dir * 0.55, 0.4, 0.0)
	var ground := PhysicsRayQueryParameters3D.create(ahead, ahead + Vector3.DOWN * 0.9, MASK_WORLD | 2, [get_rid()])
	return not space.intersect_ray(ground).is_empty()


## Vrai si le héros (vivant) est à portée de vue, sans mur entre eux. En
## poursuite (`chasing`), il le voit aussi derrière lui.
func _can_see_target(chasing: bool = false) -> bool:
	if target == null or target.is_dead():
		return false
	var dx := target.global_position.x - global_position.x
	var dy := target.global_position.y - global_position.y
	if absf(dy) > stats.sight_height or absf(dx) > stats.sight_range:
		return false
	if not chasing and dx * facing < -stats.sight_behind:
		return false
	var from := global_position + Vector3.UP * EYE_HEIGHT
	var to := target.global_position + Vector3.UP * 1.2
	var ray := PhysicsRayQueryParameters3D.create(from, to, MASK_WORLD, [get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


# --- Combat ----------------------------------------------------------------

## Coup balayé : touche le héros une fois dans la zone.
func _strike() -> void:
	if _hit_done:
		return
	var center := global_position + Vector3(facing * (stats.reach_min + stats.reach_max) * 0.5, (stats.low + stats.high) * 0.5, 0.0)
	var half := Vector3((stats.reach_max - stats.reach_min) * 0.5, (stats.high - stats.low) * 0.5, 0.6)
	for body in Hit.query_targets(get_world_3d().direct_space_state, center, half, MASK_PLAYER, [get_rid()]):
		var hit := Hit.make(stats.damage, facing, 0.0, self)
		if body.call(&"take_hit", hit):
			_hit_done = true
			EventBus.hit_landed.emit(body, hit)
			Sfx.play_at(&"hit", body.global_position + Vector3.UP, -2.0)


## Reçoit un coup ; renvoie faux s'il est déjà mort. Pendant sa préparation
## et son coup, il encaisse sans broncher, sauf coup lourd.
func take_hit(hit: Hit) -> bool:
	if state == State.DEAD:
		return false
	health.take_damage(hit.damage)
	model.flash()
	Sfx.play_at(&"hit", global_position + Vector3.UP, -4.0)
	if not health.is_alive():
		_die(hit)
		return true
	Sfx.play_at(&"enemy_hurt", global_position + Vector3.UP * 1.3, -8.0)
	var attacking := state == State.WINDUP or state == State.STRIKE
	if attacking and not hit.heavy:
		return true
	velocity.x = hit.direction * hit.knockback * stats.knockback_scale
	# Frappé dans le dos ou sans l'avoir vu : il se retourne.
	if hit.source != null:
		var dx := hit.source.global_position.x - global_position.x
		if absf(dx) > 0.1:
			facing = signf(dx)
	_set_state(State.HURT)
	return true


func _die(hit: Hit) -> void:
	_set_state(State.DEAD)
	velocity.x = hit.direction * hit.knockback * stats.knockback_scale
	# Plus de coups reçus ni de collision avec les autres corps.
	collision_layer = 0
	Sfx.play_at(&"enemy_death", global_position + Vector3.UP, -2.0)
	died.emit()
	EventBus.enemy_killed.emit(self)


# --- Affichage --------------------------------------------------------------

func _update_visual(delta: float) -> void:
	_turn = move_toward(_turn, facing, delta * 5.0) if delta > 0.0 else facing
	_visual.rotation.y = PI + _turn * PI / 2.0
	model.move_ratio = clampf(absf(velocity.x) / stats.chase_speed, 0.0, 1.0)
	model.alert = state != State.PATROL and state != State.DEAD
	match state:
		State.WINDUP:
			model.attack_phase = _state_t / stats.windup
			model.telegraph = clampf((_state_t - (stats.windup - stats.telegraph_time)) / stats.telegraph_time, 0.0, 1.0)
		State.STRIKE:
			model.attack_phase = 1.0 + _state_t / stats.active
			model.telegraph = 1.0 - _state_t / stats.active
		State.RECOVER:
			model.attack_phase = 2.0 + _state_t / stats.recovery
			model.telegraph = 0.0
		_:
			model.attack_phase = -1.0
			model.telegraph = 0.0
	model.hurt_progress = _state_t / stats.hurt_time if state == State.HURT else -1.0
	model.dead_progress = _state_t if state == State.DEAD else -1.0
