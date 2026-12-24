class_name Enemy
extends CharacterBody3D
## Base des ennemis : machine à états commune, perception, attaques
## annoncées, réactions aux coups, à la parade et à l'exécution.
##
## Patrouille autour du point de départ, repérage du héros (court temps de
## réaction), poursuite, préparation annoncée (pose, puis éclat orangé si
## l'attaque se pare, rouge sinon), coup, retour (moment de punir). Paré, il
## est déséquilibré ; un contre l'étourdit (à genoux) : le héros peut alors
## l'exécuter. Son corps et celui du héros se bloquent (sauf quand le héros
## roule : il passe à travers) ; les coups ignorent ces collisions.
##
## Profondeur : en poursuite, il se met sur la même ligne que le héros
## (écart de profondeur sous `LANE`) avant d'attaquer ; ses coups ne portent
## que sur cette ligne (se décaler en profondeur pendant son annonce esquive).
##
## Chaque ennemi règle ses attaques dans `EnemyStats.attacks` et peut ajouter
## ses effets (sons, chaînes invoquées) par les fonctions `_on_*`.

signal state_changed(state: State)
signal died
## Son attaque vient d'être parée.
signal parried
## Contré : étourdi, il peut être exécuté.
signal stunned

enum State { PATROL, ALERT, CHASE, WINDUP, STRIKE, RECOVER, HURT, STAGGER, STUNNED, EXECUTED, DEAD }

const MASK_WORLD := 1
const MASK_PLATFORMS := 2
const MASK_PLAYER := 4
const LAYER_ENEMIES := 8
const GRAVITY := 30.0
const MAX_FALL := 20.0
## Hauteur des yeux et du torse visé (repérage).
const EYE_HEIGHT := 1.4
## Sécurité : une exécution que le héros ne termine pas tue quand même.
const EXECUTION_TIMEOUT := 3.0
## Écart de profondeur (m) sous lequel il est sur la ligne du héros.
const LANE := 0.3
## En poursuite, plus près du héros que cela (après une roulade du héros à
## travers lui), il recule avant d'attaquer.
const MIN_GAP := 0.8
## Recul quand son attaque est parée (m/s, vers l'arrière).
const PARRIED_PUSH := 2.5
## Hauteur (au-dessus des pieds) d'où jaillit le sang d'un coup de lame.
const BLEED_HEIGHT := 1.15

@export var stats: EnemyStats
## 1 vers la droite (+X), -1 vers la gauche.
@export var facing: float = -1.0

var state: State = State.PATROL
var target: Player
## Point de départ (patrouille, réapparition).
var home := Vector3.ZERO
var home_facing := -1.0
## Attaque en cours (préparation, coup, retour), sinon null et -1.
var attack: EnemyAttack
var attack_index := -1
## Point visé (au sol) par une attaque `at_target`, fixé au début de l'annonce.
var target_point := Vector3.ZERO

var _state_t := 0.0
var _cooldowns: Array[float] = []
var _pause_t := 0.0
var _lost_t := 0.0
var _hit_done := false
var _telegraphed := false
## Temps passé à genoux (étourdi puis exécuté), pour la pose.
var _stun_t := 0.0
## Orientation affichée (-1 à 1, 0 face caméra), qui suit `facing`.
var _turn := -1.0
## Profondeur praticable (réglée par la salle).
var _depth_min := -2.5
var _depth_max := 1.2

@onready var health: HealthComponent = $Health
@onready var model: EnemyModel = $Visual/Model
@onready var _visual: Node3D = $Visual


func _ready() -> void:
	add_to_group(&"enemies")
	if stats == null:
		stats = load(_default_stats_path()) as EnemyStats
	health.reset(stats.max_health)
	home = global_position
	home_facing = facing
	_turn = facing
	var room := get_parent() as Room
	if room != null:
		_depth_min = room.depth_min
		_depth_max = room.depth_max
	_cooldowns.resize(stats.attacks.size())
	_cooldowns.fill(0.0)
	_update_visual(0.0)


## Remet l'ennemi à son point de départ, en pleine santé (réapparition du
## héros).
func reset() -> void:
	_cancel_attack()
	health.reset(stats.max_health)
	global_position = home
	velocity = Vector3.ZERO
	facing = home_facing
	_turn = facing
	collision_layer = LAYER_ENEMIES
	_cooldowns.resize(stats.attacks.size())
	_cooldowns.fill(0.0)
	_lost_t = 0.0
	_pause_t = 0.0
	_set_state(State.PATROL)
	model.reset_pose()
	reset_physics_interpolation()


func is_dead() -> bool:
	return state == State.DEAD


## Vrai s'il est étourdi : le héros peut l'exécuter.
func can_be_executed() -> bool:
	return state == State.STUNNED


## Le héros commence à l'exécuter : il reste à genoux, tourné vers lui, et
## ne reçoit plus que le coup d'exécution.
func begin_execution(by: Node3D) -> void:
	if by != null:
		var dx := by.global_position.x - global_position.x
		if absf(dx) > 0.05:
			facing = signf(dx)
	velocity.x = 0.0
	_set_state(State.EXECUTED)


func _physics_process(delta: float) -> void:
	_state_t += delta
	for i in _cooldowns.size():
		_cooldowns[i] = maxf(_cooldowns[i] - delta, 0.0)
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
			_update_windup(delta)
		State.STRIKE:
			velocity.x = facing * attack.lunge * (1.0 - _state_t / attack.active)
			_strike()
			if state == State.STRIKE and _state_t >= attack.active:
				_set_state(State.RECOVER)
		State.RECOVER:
			_brake(delta)
			if _state_t >= attack.recovery:
				_cooldowns[attack_index] = attack.cooldown
				_end_attack()
				_set_state(State.CHASE)
		State.HURT:
			velocity.x = move_toward(velocity.x, 0.0, 10.0 * delta)
			if _state_t >= stats.hurt_time:
				_set_state(State.CHASE)
		State.STAGGER:
			velocity.x = move_toward(velocity.x, 0.0, 8.0 * delta)
			if _state_t >= stats.stagger_time:
				_set_state(State.CHASE)
		State.STUNNED:
			_stun_t += delta
			velocity.x = move_toward(velocity.x, 0.0, 10.0 * delta)
			if _state_t >= stats.stun_time:
				_set_state(State.CHASE)
		State.EXECUTED:
			_stun_t += delta
			velocity.x = 0.0
			if _state_t >= EXECUTION_TIMEOUT:
				var hit := Hit.make(0.0, -facing, 0.0)
				hit.execution = true
				take_hit(hit)
		State.DEAD:
			velocity.x = move_toward(velocity.x, 0.0, 10.0 * delta)
	velocity.y = maxf(velocity.y - GRAVITY * delta, -MAX_FALL)
	if state != State.CHASE:
		# Ne suit plus en profondeur : s'arrête aussi sec qu'il a démarré
		# (sinon il glisse hors de la ligne pendant son annonce).
		velocity.z = move_toward(velocity.z, 0.0, _depth_accel() * delta)
	move_and_slide()
	position.z = clampf(position.z, _depth_min, _depth_max)
	_update_visual(delta)


func _set_state(next: State) -> void:
	if next != State.STUNNED and next != State.EXECUTED:
		_stun_t = 0.0
	state = next
	_state_t = 0.0
	_hit_done = false
	_telegraphed = false
	state_changed.emit(next)


# --- À compléter par chaque ennemi ------------------------------------------

## Réglages chargés si la scène n'en donne pas.
func _default_stats_path() -> String:
	return "res://data/enemies/penitent.tres"


## Un pas (chaîne traînée, frottement) ; `delta` en secondes.
func _on_walk(_delta: float) -> void:
	pass


## Début de l'éclat d'annonce de l'attaque en cours.
func _on_telegraph() -> void:
	pass


## Début du coup.
func _on_strike_start() -> void:
	pass


## L'attaque en cours est abandonnée (coup reçu, parade, mort).
func _on_attack_cancelled() -> void:
	pass


func _alert_sound() -> StringName:
	return &"alert"


# --- Déplacements -----------------------------------------------------------

func _update_patrol(delta: float) -> void:
	if _can_see_target():
		_face_target()
		_set_state(State.ALERT)
		Sfx.play_at(_alert_sound(), global_position + Vector3.UP * 1.4, -6.0)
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
	var dz := target.global_position.z - global_position.z
	if absf(dx) > 0.25:
		facing = signf(dx)
	_follow_depth(dz, delta)
	var dist := absf(dx)
	if dist < MIN_GAP and absf(dz) < LANE and absf(dy) < stats.attack_height and _can_walk(-facing):
		_walk(-facing * stats.chase_speed, delta)
		return
	var choice := choose_attack(dist, dy, dz)
	if choice >= 0:
		_start_attack(choice)
		return
	var keep := stats.keep_distance
	if keep > 0.0:
		# Garde ses distances : recule (toujours tourné vers le héros) s'il
		# est trop près, approche s'il est trop loin.
		if dist < keep and _can_walk(-facing):
			_walk(-facing * stats.walk_speed, delta)
		elif dist > keep + 1.5 and _can_walk(facing):
			_walk(facing * stats.chase_speed, delta)
		else:
			_brake(delta)
		return
	if dist <= _approach_distance():
		_brake(delta)
	elif _can_walk(facing):
		_walk(facing * stats.chase_speed, delta)
	else:
		_brake(delta)


## Se décale en profondeur vers la ligne du héros, aussi vite que lui.
func _follow_depth(dz: float, delta: float) -> void:
	# Aussi vite que le héros en profondeur (à son allure, avec son
	# accélération) : on ne sème pas un ennemi en se décalant ; seul le
	# décalage pendant son annonce, où il ne suit plus, esquive.
	var top := target.move_speed() if target != null else stats.chase_speed
	var speed := clampf(dz * 4.0, -1.0, 1.0) * top * stats.depth_speed_ratio
	velocity.z = move_toward(velocity.z, speed, _depth_accel() * delta)


## Accélération en profondeur : celle du héros au sol (ou la sienne si elle
## est plus forte, ou sans héros).
func _depth_accel() -> float:
	if target != null and is_instance_valid(target):
		return maxf(stats.accel, target.stats.ground_accel)
	return stats.accel


## Distance où il cesse d'avancer : portée de son attaque de près la plus
## courte.
func _approach_distance() -> float:
	var best := INF
	for a in stats.attacks:
		if not a.at_target:
			best = minf(best, a.range_max)
	return best if best != INF else 1.5


func _walk(speed: float, delta: float) -> void:
	velocity.x = move_toward(velocity.x, speed, stats.accel * delta)
	_on_walk(delta)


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
	var ground := PhysicsRayQueryParameters3D.create(ahead, ahead + Vector3.DOWN * 0.9, MASK_WORLD | MASK_PLATFORMS, [get_rid()])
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


# --- Attaques ---------------------------------------------------------------

## Indice de la première attaque possible à cette distance (et ces écarts de
## hauteur et de profondeur) qui n'attend pas son délai, -1 sinon. Les
## attaques placées sur le héros (`at_target`) portent à toute profondeur.
func choose_attack(dist: float, dy: float, dz: float = 0.0) -> int:
	for i in stats.attacks.size():
		var a := stats.attacks[i]
		if _cooldowns[i] > 0.0 or dist < a.range_min or dist > a.range_max:
			continue
		if not a.at_target and (absf(dy) >= stats.attack_height or absf(dz) >= LANE):
			continue
		return i
	return -1


func _start_attack(index: int) -> void:
	attack_index = index
	attack = stats.attacks[index]
	_set_state(State.WINDUP)


func _end_attack() -> void:
	attack = null
	attack_index = -1


func _cancel_attack() -> void:
	if attack != null:
		_on_attack_cancelled()
	_end_attack()


func _update_windup(delta: float) -> void:
	_brake(delta)
	if not attack.at_target:
		_face_target()
	if not _telegraphed and _state_t >= attack.windup - attack.telegraph_time:
		_telegraphed = true
		if attack.at_target:
			target_point = _ground_below(target.global_position) if target != null else global_position
		var sound := &"telegraph" if attack.parryable else &"telegraph_red"
		Sfx.play_at(sound, global_position + Vector3.UP * 1.2, -6.0, 0.0)
		_on_telegraph()
	if _state_t >= attack.windup:
		_set_state(State.STRIKE)
		_on_strike_start()


## Point du sol sous `at` (jusqu'à 8 m plus bas), sinon `at`.
func _ground_below(at: Vector3) -> Vector3:
	var from := at + Vector3.UP * 0.5
	var ray := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 8.0, MASK_WORLD | MASK_PLATFORMS, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	return Vector3(at.x, (hit["position"] as Vector3).y, at.z) if not hit.is_empty() else at


## Zone touchée par l'attaque en cours (centre, demi-tailles), repère du monde.
func attack_box() -> AABB:
	var a := attack
	var half := Vector3(absf(a.reach_max - a.reach_min) * 0.5, (a.high - a.low) * 0.5, a.depth)
	var center: Vector3
	if a.at_target:
		center = target_point + Vector3((a.reach_min + a.reach_max) * 0.5, (a.low + a.high) * 0.5, 0.0)
	else:
		center = global_position + Vector3(facing * (a.reach_min + a.reach_max) * 0.5, (a.low + a.high) * 0.5, 0.0)
	return AABB(center - half, half * 2.0)


## Pendant le coup : touche le héros une fois dans la zone. Paré : il est
## déséquilibré.
func _strike() -> void:
	if _hit_done:
		return
	var a := attack
	var box := attack_box()
	for body in Hit.query_targets(get_world_3d().direct_space_state, box.get_center(), box.size * 0.5, MASK_PLAYER, [get_rid()]):
		# Un mur arrête le coup (celui des chaînes part du point visé).
		if not Hit.reaches(get_world_3d().direct_space_state, target_point if a.at_target else global_position, body):
			continue
		var dir := facing
		if a.at_target:
			dir = signf(body.global_position.x - target_point.x)
		var hit := Hit.make(a.damage, dir, a.knockback, self)
		hit.parryable = a.parryable
		if body.call(&"take_hit", hit):
			_hit_done = true
			EventBus.hit_landed.emit(body, hit)
			Sfx.play_at(&"hit", body.global_position + Vector3.UP, -2.0)
		elif hit.parried:
			_hit_done = true
			_on_parried()
			return


## Son attaque est parée : recul et déséquilibre (ouvert au contre).
func _on_parried() -> void:
	_cancel_attack()
	_set_state(State.STAGGER)
	velocity.x = -facing * PARRIED_PUSH
	parried.emit()


# --- Coups reçus -------------------------------------------------------------

## Reçoit un coup ; renvoie faux s'il ne porte pas (mort, déjà en cours
## d'exécution). Résistance aux coups légers pendant ses attaques
## (`hyper_armor`) ; un contre l'étourdit ; étourdi, il ne recule plus.
func take_hit(hit: Hit) -> bool:
	var landed := _receive_hit(hit)
	if landed and hit.blade:
		_bleed(hit)
	return landed


## Gerbe de sang d'un coup de lame, depuis la poitrine (le bas du corps pour
## une exécution, l'ennemi est à genoux), plus forte pour un coup lourd, un
## coup fatal ou une exécution.
func _bleed(hit: Hit) -> void:
	var power := 1.0
	if hit.execution:
		power = 2.2
	elif is_dead():
		power = 1.7
	elif hit.heavy or hit.counter:
		power = 1.4
	var height := BLEED_HEIGHT * (0.6 if hit.execution else 1.0)
	var at := global_position + Vector3(-hit.direction * 0.15, height, 0.0)
	BloodSpray.spawn(get_parent(), at, hit.direction, power)


func _receive_hit(hit: Hit) -> bool:
	if state == State.DEAD:
		return false
	if state == State.EXECUTED and not hit.execution:
		return false
	model.flash()
	if hit.execution:
		health.take_damage(health.health)
		_die(hit)
		return true
	health.take_damage(hit.damage)
	Sfx.play_at(&"hit", global_position + Vector3.UP, -4.0)
	if not health.is_alive():
		_die(hit)
		return true
	Sfx.play_at(&"enemy_hurt", global_position + Vector3.UP * 1.3, -8.0)
	if state == State.STUNNED:
		return true
	if hit.counter:
		_cancel_attack()
		_face_source(hit)
		velocity.x = hit.direction * hit.knockback * stats.knockback_scale * 0.5
		_set_state(State.STUNNED)
		stunned.emit()
		Sfx.play_at(&"stun", global_position + Vector3.UP * 1.3, -4.0)
		return true
	var attacking := state == State.WINDUP or state == State.STRIKE
	if (attacking and stats.hyper_armor or state == State.STAGGER) and not hit.heavy:
		return true
	_cancel_attack()
	velocity.x = hit.direction * hit.knockback * stats.knockback_scale
	_face_source(hit)
	_set_state(State.HURT)
	return true


## Frappé dans le dos ou sans l'avoir vu : il se retourne.
func _face_source(hit: Hit) -> void:
	if hit.source != null:
		var dx := hit.source.global_position.x - global_position.x
		if absf(dx) > 0.1:
			facing = signf(dx)


func _die(hit: Hit) -> void:
	_cancel_attack()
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
	model.attack_index = attack_index
	model.telegraph_color = EnemyModel.PARRYABLE_COLOR if attack == null or attack.parryable else EnemyModel.UNPARRYABLE_COLOR
	match state:
		State.WINDUP:
			model.attack_phase = _state_t / attack.windup
			model.telegraph = clampf((_state_t - (attack.windup - attack.telegraph_time)) / attack.telegraph_time, 0.0, 1.0)
		State.STRIKE:
			model.attack_phase = 1.0 + _state_t / attack.active
			model.telegraph = 1.0 - _state_t / attack.active
		State.RECOVER:
			model.attack_phase = 2.0 + _state_t / attack.recovery
			model.telegraph = 0.0
		_:
			model.attack_phase = -1.0
			model.telegraph = 0.0
	model.hurt_progress = _state_t / stats.hurt_time if state == State.HURT else -1.0
	model.stagger_progress = _state_t / stats.stagger_time if state == State.STAGGER else -1.0
	model.stun_time = _stun_t if state == State.STUNNED or state == State.EXECUTED else -1.0
	model.dead_progress = _state_t if state == State.DEAD else -1.0
