class_name Player
extends CharacterBody3D
## Le Captif : contrôleur de plateforme en 2.5D.
##
## Le héros se déplace sur le plan XY (z = 0) ; son modèle 3D pivote pour
## faire face à sa direction. Les intentions viennent de `controls` (joueur ou
## tests), les réglages de `stats`. Origine aux pieds.

signal jumped
signal landed(heavy: bool)
signal ledge_grabbed
signal ledge_climbed
## Le héros s'est laissé descendre du haut d'un mur jusqu'à y pendre.
signal ledge_descended
## Le héros a enjambé un obstacle à mi-hauteur.
signal vaulted
## Le héros commence à escalader un mur.
signal wall_climb_started
signal rolled
## Le Croc passe en main (`armed`) ou sur le côté.
signal weapon_toggled(armed: bool)
## Le Croc ne peut pas être sorti : un mur est trop proche.
signal weapon_blocked
## Allure basculée (marche / course).
signal run_toggled(running: bool)

enum State { GROUND, AIR, HANG, CLIMB, ROLL, RECOVER, VAULT, WALL }

const MASK_WORLD := 1
const MASK_PLATFORMS := 2
const RADIUS := 0.3
const STAND_HEIGHT := 1.8
const LOW_HEIGHT := 0.9
## Hauteur du rebord au-dessus des pieds quand le héros y est suspendu.
const HANG_HEIGHT := 1.95
## Plage de hauteur (au-dessus des pieds) où un rebord peut être saisi.
const LEDGE_MIN := 1.55
const LEDGE_MAX := 2.3
## Demi-tour en deux quarts de tour adoucis : de profil à face caméra
## (`HALF_TURN_TIME`), pause face caméra (`FRONT_HOLD`), puis de face au
## nouveau profil. On voit nettement le visage du héros.
const HALF_TURN_TIME := 0.14
const FRONT_HOLD := 0.07
## Lissage du signal d'accélération transmis au modèle (1/s).
const ACCEL_SMOOTHING := 10.0
## Avancée et élévation du corps pendant l'enjambement, par paires (instant,
## fraction du trajet), reprises de *Commando* (escalade d'une caisse) et
## calées sur les images clés de `CaptiveModel.VAULT_*`.
const VAULT_FORWARD: Array[float] = [0, 0, 0.12, 0.069, 0.26, 0.194, 0.45, 0.312, 0.54, 0.3, 0.62, 0.344, 0.72, 0.5, 0.84, 0.75, 1, 1]
const VAULT_HEIGHT: Array[float] = [0, 0, 0.12, 0, 0.26, 0.06, 0.45, 0.438, 0.54, 0.709, 0.62, 0.674, 0.72, 0.938, 0.84, 1, 1, 1]
## Hauteur de référence des images clés de l'enjambement (caisse de *Commando*).
const VAULT_REFERENCE := 1.2
## Distance maximale (depuis le corps) d'un obstacle ou d'un mur à gravir.
const OBSTACLE_REACH := 0.6
## Distance maximale au bord (depuis le centre des pieds) pour se laisser
## pendre en appuyant sur bas.
const EDGE_REACH := 0.7
## Place devant le héros (depuis son centre) qu'il faut pour sortir le Croc
## (bras tendu et lame de 0,9 m).
const WEAPON_CLEARANCE := 1.2
## Hauteurs (au-dessus des pieds) où cette place est vérifiée.
const WEAPON_HEIGHTS: Array[float] = [0.5, 1.0, 1.5]
## Seuil du stick pour une direction franche.
const DEADZONE := 0.2

@export var stats: PlayerStats

var controls := PlayerControls.new()
var state: State = State.AIR
## 1 vers la droite (+X), -1 vers la gauche.
var facing: float = 1.0
## Allure : marche par défaut, course basculée par C.
var running: bool = false
## Le Croc en main (par défaut) ; porté sur le côté, les mains sont libres
## pour enjamber et escalader.
var armed: bool = true

var _jump_held := false
var _dodge_held := false
var _run_held := false
var _weapon_held := false
var _up_held := false
var _down_held := false
var _jump_buffer := 0.0
var _coyote := 0.0
## Vrai pendant un saut dont on peut encore couper la montée.
var _jumping := false
var _drop_timer := 0.0
var _regrab_timer := 0.0
var _roll_cooldown := 0.0
var _roll_t := 0.0
var _roll_dir := 1.0
var _recover_t := 0.0
var _climb_t := 0.0
## Escalade : position suspendue et position debout sur le dessus. En
## descente (`_climb_down`), le trajet est parcouru à l'envers.
var _climb_from := Vector3.ZERO
var _climb_stand := Vector3.ZERO
var _climb_down := false
var _vault_t := 0.0
var _vault_time := 1.0
var _vault_from := Vector3.ZERO
var _vault_to := Vector3.ZERO
## Distance parcourue sur le mur (cadence des mains et des pieds).
var _wall_travel := 0.0
var _ledge_top := 0.0
var _ledge_wall := 0.0
var _platforms_solid := true
## Orientation affichée du modèle, de -1 (profil gauche) à 1 (profil
## droit), 0 = face caméra ; et sa vitesse (par seconde).
var _turn := 1.0
var _turn_vel := 0.0
## Demi-tour en cours : orientation de départ, cible, temps écoulé (négatif
## hors demi-tour).
var _turn_start := 1.0
var _turn_target := 1.0
var _turn_time := -1.0
## Accélération horizontale lissée (m/s²), et vitesse de l'image précédente.
var _accel_x := 0.0
var _prev_vx := 0.0
var _stand_query: CapsuleShape3D
var _low_query: CapsuleShape3D

@onready var _visual: Node3D = $Visual
@onready var _model: CaptiveModel = $Visual/Model
@onready var _stand_shape: CollisionShape3D = $StandShape
@onready var _low_shape: CollisionShape3D = $LowShape


func _ready() -> void:
	if stats == null:
		stats = load("res://data/player/captive.tres") as PlayerStats
	# Formes de requête un peu plus petites que les collisions : un contact
	# (sol sous les pieds, mur à côté) ne compte pas comme un chevauchement.
	_stand_query = CapsuleShape3D.new()
	_stand_query.radius = RADIUS - 0.03
	_stand_query.height = STAND_HEIGHT - 0.06
	_low_query = CapsuleShape3D.new()
	_low_query.radius = RADIUS - 0.03
	_low_query.height = LOW_HEIGHT - 0.06
	_set_low(false)
	_snap_turn()
	_update_model(0.0)


func _physics_process(delta: float) -> void:
	controls.read_input()
	var jump_pressed := controls.jump and not _jump_held
	var dodge_pressed := controls.dodge and not _dodge_held
	var up := controls.move.y > 0.5
	var down := controls.move.y < -0.5
	var up_pressed := up and not _up_held
	var down_pressed := down and not _down_held
	var run_pressed := controls.run_toggle and not _run_held
	var weapon_pressed := controls.weapon_toggle and not _weapon_held
	_jump_held = controls.jump
	_dodge_held = controls.dodge
	_run_held = controls.run_toggle
	_weapon_held = controls.weapon_toggle
	if run_pressed:
		running = not running
		run_toggled.emit(running)
	if weapon_pressed:
		toggle_weapon()
	_up_held = up
	_down_held = down

	if jump_pressed:
		_jump_buffer = stats.jump_buffer
	else:
		_jump_buffer = maxf(_jump_buffer - delta, 0.0)
	_coyote = maxf(_coyote - delta, 0.0)
	_drop_timer = maxf(_drop_timer - delta, 0.0)
	_regrab_timer = maxf(_regrab_timer - delta, 0.0)
	_roll_cooldown = maxf(_roll_cooldown - delta, 0.0)

	match state:
		State.GROUND, State.AIR:
			_update_move(delta, dodge_pressed, down_pressed)
		State.HANG:
			_update_hang(up_pressed or jump_pressed, down_pressed or (down and _wall_below()))
		State.VAULT:
			_update_vault(delta)
		State.WALL:
			_update_wall(delta, jump_pressed)
		State.CLIMB:
			_update_climb(delta)
		State.ROLL:
			_update_roll(delta)
		State.RECOVER:
			_update_recover(delta)
	velocity.z = 0.0
	if absf(position.z) > 0.0001:
		position.z = 0.0
	_update_model(delta)


## Range le Croc sur le côté ou le sort. Pas pendant une escalade (mains
## prises) ; pas de sortie si un mur est trop proche (la lame le heurterait).
func toggle_weapon() -> void:
	if state != State.GROUND and state != State.AIR:
		Sfx.play_at(&"denied", global_position, -12.0)
		return
	if not armed and not can_draw_weapon():
		weapon_blocked.emit()
		Sfx.play_at(&"denied", global_position, -12.0)
		return
	armed = not armed
	weapon_toggled.emit(armed)
	Sfx.play_at(&"select", global_position + Vector3.UP, -12.0)


## Vrai s'il y a la place de sortir le Croc : rien de solide devant le héros
## sur `WEAPON_CLEARANCE`, aux hauteurs `WEAPON_HEIGHTS`.
func can_draw_weapon() -> bool:
	var space := get_world_3d().direct_space_state
	for h in WEAPON_HEIGHTS:
		var from := global_position + Vector3(0.0, h, 0.0)
		var query := PhysicsRayQueryParameters3D.create(from, from + Vector3(facing * WEAPON_CLEARANCE, 0.0, 0.0), MASK_WORLD, [get_rid()])
		if not space.intersect_ray(query).is_empty():
			return false
	return true


## Vitesse au sol de l'allure choisie.
func move_speed() -> float:
	return stats.run_speed if running else stats.walk_speed


## Vrai pendant la fenêtre d'invulnérabilité de la roulade.
func is_invulnerable() -> bool:
	return state == State.ROLL and _roll_t >= stats.roll_iframes_start and _roll_t <= stats.roll_iframes_end


## Vrai si le héros est debout ou en marche au sol.
func is_grounded() -> bool:
	return state == State.GROUND


## Place le héros (réapparition, tests) en remettant son état à zéro.
func teleport(at: Vector3, face: float = 1.0) -> void:
	global_position = Vector3(at.x, at.y, 0.0)
	velocity = Vector3.ZERO
	facing = signf(face) if face != 0.0 else 1.0
	_snap_turn()
	state = State.AIR
	_set_low(false)
	_jumping = false
	reset_physics_interpolation()


# --- Course et saut --------------------------------------------------------

func _update_move(delta: float, dodge_pressed: bool, down_pressed: bool) -> void:
	var on_floor := is_on_floor()
	var input_x := controls.move.x if absf(controls.move.x) > DEADZONE else 0.0
	if input_x != 0.0:
		facing = signf(input_x)
	var target := input_x * move_speed()
	var accel: float
	if on_floor:
		accel = stats.ground_accel if target != 0.0 else stats.ground_decel
		if target * velocity.x < 0.0:
			# Demi-tour en pleine course : dérapage avant de repartir.
			accel = stats.turn_decel
	else:
		accel = stats.air_accel if target != 0.0 else stats.air_decel
	velocity.x = move_toward(velocity.x, target, accel * delta)

	# Haut devant un obstacle : l'enjamber s'il arrive à mi-hauteur, sinon
	# escalader le mur (aussi en l'air, en sautant contre le mur). Il faut les
	# mains libres : le Croc porté sur le côté.
	if not armed and controls.move.y > 0.5 and controls.move.x * facing >= -DEADZONE:
		if on_floor:
			var obstacle := find_obstacle(facing)
			if not obstacle.is_empty():
				_start_vault(obstacle)
				return
		var wall := find_wall(facing)
		if not wall.is_empty():
			_start_wall(wall)
			return

	# Bas au bord d'un mur : s'accroupir et se laisser pendre au rebord. Bas
	# avec saut reste « traverser la plateforme ».
	if on_floor and down_pressed and not controls.jump and not armed:
		var below := find_ledge_below()
		if not below.is_empty():
			_start_climb_down(below)
			return

	if on_floor and dodge_pressed and _roll_cooldown <= 0.0:
		_start_roll(input_x)
		return

	if _jump_buffer > 0.0 and on_floor and controls.move.y < -0.5 and _standing_on_platform():
		# Bas + saut sur une plateforme traversante : on se laisse tomber.
		_jump_buffer = 0.0
		_drop_timer = stats.drop_through_time
		_coyote = 0.0
	elif _jump_buffer > 0.0 and (on_floor or _coyote > 0.0):
		velocity.y = stats.jump_velocity()
		_jump_buffer = 0.0
		_coyote = 0.0
		_jumping = true
		state = State.AIR
		jumped.emit()
		Sfx.play_at(&"jump", global_position, -10.0)

	if _jumping and not controls.jump and velocity.y > stats.jump_cut_speed:
		velocity.y = stats.jump_cut_speed
	if velocity.y <= 0.0:
		_jumping = false
	var gravity := stats.gravity if velocity.y > 0.0 else stats.fall_gravity
	velocity.y = maxf(velocity.y - gravity * delta, -stats.max_fall_speed)

	_update_platform_mask()
	var fall_speed := -velocity.y
	move_and_slide()
	if is_on_floor():
		var was_airborne := state == State.AIR
		state = State.GROUND
		_coyote = stats.coyote_time
		_jumping = false
		if was_airborne:
			_land(fall_speed)
	else:
		state = State.AIR
		_try_grab_ledge()


func _land(speed: float) -> void:
	var heavy := speed >= stats.hard_landing_speed
	if heavy:
		state = State.RECOVER
		_recover_t = 0.0
		velocity.x = 0.0
		Sfx.play_at(&"land_heavy", global_position, -2.0)
	elif speed > 3.0:
		Sfx.play_at(&"land", global_position, -12.0 + 8.0 * speed / stats.hard_landing_speed)
	_model.land_impact(clampf(speed / stats.hard_landing_speed, 0.0, 1.0))
	landed.emit(heavy)
	EventBus.player_landed.emit(self, heavy)


func _update_recover(delta: float) -> void:
	_recover_t += delta
	velocity.x = move_toward(velocity.x, 0.0, stats.ground_decel * delta)
	velocity.y = maxf(velocity.y - stats.fall_gravity * delta, -stats.max_fall_speed)
	move_and_slide()
	if _recover_t >= stats.recovery_time:
		state = State.GROUND if is_on_floor() else State.AIR


# --- Plateformes traversantes ----------------------------------------------

## Les plateformes ne retiennent le héros que s'il descend, n'a pas demandé à
## les traverser, et n'est pas déjà en train de passer au travers.
func _update_platform_mask() -> void:
	var want := velocity.y <= 0.0 and _drop_timer <= 0.0
	if want == _platforms_solid:
		return
	if want and _overlaps(MASK_PLATFORMS, global_position, state == State.ROLL):
		return
	_platforms_solid = want
	set_collision_mask_value(2, want)


func _standing_on_platform() -> bool:
	var feet := global_position
	var query := PhysicsRayQueryParameters3D.create(feet + Vector3.UP * 0.1, feet + Vector3.DOWN * 0.15, MASK_WORLD | MASK_PLATFORMS, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return false
	var body := hit.collider as CollisionObject3D
	return body != null and body.get_collision_layer_value(2) and not body.get_collision_layer_value(1)


# --- Rebords ---------------------------------------------------------------

func _try_grab_ledge() -> void:
	if velocity.y > stats.grab_max_rise or _regrab_timer > 0.0 or armed:
		return
	if controls.move.y < -0.5 or controls.move.x * facing < -DEADZONE:
		return
	var ledge := find_ledge(facing)
	if ledge.is_empty():
		return
	state = State.HANG
	_ledge_top = ledge.top
	_ledge_wall = ledge.wall_x
	velocity = Vector3.ZERO
	_jumping = false
	global_position = Vector3(_ledge_wall - facing * (RADIUS + 0.02), _ledge_top - HANG_HEIGHT, 0.0)
	_snap_turn()
	reset_physics_interpolation()
	ledge_grabbed.emit()
	Sfx.play_at(&"grab", global_position + Vector3.UP * HANG_HEIGHT, -8.0)


## Cherche un rebord saisissable devant le héros (`dir` : ±1). Renvoie
## `{top, wall_x}` (hauteur du dessus, abscisse de la face) ou un dictionnaire
## vide. Il faut un coin franc : une face verticale sous un dessus horizontal,
## de la place pour se tenir debout dessus et pour pendre dessous.
func find_ledge(dir: float) -> Dictionary:
	var space := get_world_3d().direct_space_state
	var feet := global_position
	var probe_x := feet.x + dir * (RADIUS + 0.25)
	var mask := MASK_WORLD | MASK_PLATFORMS
	var down := PhysicsRayQueryParameters3D.create(Vector3(probe_x, feet.y + LEDGE_MAX + 0.3, 0.0), Vector3(probe_x, feet.y + LEDGE_MIN, 0.0), mask, [get_rid()])
	var top_hit := space.intersect_ray(down)
	if top_hit.is_empty() or top_hit.normal.y < 0.9:
		return {}
	var top: float = top_hit.position.y
	if top > feet.y + LEDGE_MAX:
		return {}
	var side := PhysicsRayQueryParameters3D.create(Vector3(feet.x, top - 0.08, 0.0), Vector3(feet.x + dir * (RADIUS + 0.45), top - 0.08, 0.0), mask, [get_rid()])
	var wall_hit := space.intersect_ray(side)
	if wall_hit.is_empty() or absf(wall_hit.normal.x) < 0.9:
		return {}
	var wall_x: float = wall_hit.position.x
	if _overlaps(MASK_WORLD, Vector3(wall_x + dir * (RADIUS + 0.15), top + 0.03, 0.0)):
		return {}
	if _overlaps(MASK_WORLD, Vector3(wall_x - dir * (RADIUS + 0.02), top - HANG_HEIGHT, 0.0)):
		return {}
	return {"top": top, "wall_x": wall_x}


## Avancement de la pose d'escalade (0 = suspendu, 1 = debout sur le
## dessus) : croissant en montée, décroissant en descente.
func _climb_progress() -> float:
	var t := minf(_climb_t, 1.0)
	return 1.0 - t if _climb_down else t


## Cherche un bord de mur sous les pieds du héros, à moins de `EDGE_REACH`
## derrière lui puis devant lui (après s'être hissé, le vide est derrière).
## Renvoie `{top, wall_x, dir}` (`dir` : côté du vide) ou un dictionnaire
## vide. Il faut de la place pour pendre de l'autre côté du bord : une simple
## marche ne compte pas.
func find_ledge_below() -> Dictionary:
	var space := get_world_3d().direct_space_state
	var feet := global_position
	var mask := MASK_WORLD | MASK_PLATFORMS
	for dir: float in [-facing, facing]:
		var k := 0.0
		var top := NAN
		while k <= EDGE_REACH:
			var at := feet.x + dir * k
			var probe := PhysicsRayQueryParameters3D.create(Vector3(at, feet.y + 0.1, 0.0), Vector3(at, feet.y - 0.3, 0.0), mask, [get_rid()])
			var hit := space.intersect_ray(probe)
			if hit.is_empty():
				break
			top = hit.position.y
			k += 0.05
		if k > EDGE_REACH or is_nan(top):
			continue
		# Face verticale du bord, cherchée depuis le vide.
		var face := PhysicsRayQueryParameters3D.create(Vector3(feet.x + dir * (k + 0.4), top - 0.08, 0.0), Vector3(feet.x, top - 0.08, 0.0), mask, [get_rid()])
		var wall_hit := space.intersect_ray(face)
		if wall_hit.is_empty() or wall_hit.normal.x * dir < 0.9:
			continue
		var wall_x: float = wall_hit.position.x
		if _overlaps(MASK_WORLD, Vector3(wall_x + dir * (RADIUS + 0.02), top - HANG_HEIGHT, 0.0)):
			continue
		return {"top": top, "wall_x": wall_x, "dir": dir}
	return {}


## Descente vers le rebord : le héros se tourne vers le mur, s'accroupit au
## bord, puis se laisse glisser jusqu'à pendre (l'escalade à l'envers).
func _start_climb_down(ledge: Dictionary) -> void:
	var dir: float = ledge.dir
	state = State.CLIMB
	_climb_down = true
	_climb_t = 0.0
	_ledge_top = ledge.top
	_ledge_wall = ledge.wall_x
	facing = -dir
	_climb_stand = global_position
	_climb_from = Vector3(_ledge_wall + dir * (RADIUS + 0.02), _ledge_top - HANG_HEIGHT, 0.0)
	velocity = Vector3.ZERO
	_jumping = false
	Sfx.play_at(&"climb", global_position, -10.0)


## Suspendu : haut ou saut pour se hisser ; bas pour redescendre le long
## du mur (ou lâcher, s'il n'y a pas de mur dessous, comme sous une
## plateforme).
func _update_hang(climb_pressed: bool, down: bool) -> void:
	velocity = Vector3.ZERO
	if climb_pressed:
		_start_mantle()
	elif down and _wall_below():
		state = State.WALL
		_wall_travel = 0.0
	elif down:
		state = State.AIR
		_regrab_timer = stats.regrab_delay


## Se hisser sur le dessus du rebord depuis la position actuelle (suspendu,
## ou en haut d'une escalade de mur).
func _start_mantle() -> void:
	state = State.CLIMB
	_climb_t = 0.0
	_climb_down = false
	_climb_from = global_position
	_climb_stand = Vector3(_ledge_wall + facing * (RADIUS + 0.15), _ledge_top, 0.0)
	_jump_buffer = 0.0
	Sfx.play_at(&"climb", global_position + Vector3.UP * HANG_HEIGHT, -8.0)


# --- Enjambement et escalade de mur -------------------------------------------

## Cherche devant le héros (`dir` : ±1) un obstacle à mi-hauteur
## (`vault_min_height` à `vault_max_height` au-dessus des pieds), à moins de
## `OBSTACLE_REACH`, avec de la place pour se tenir dessus. Renvoie
## `{top, wall_x}` ou un dictionnaire vide.
func find_obstacle(dir: float) -> Dictionary:
	var space := get_world_3d().direct_space_state
	var feet := global_position
	var face := PhysicsRayQueryParameters3D.create(Vector3(feet.x, feet.y + 0.2, 0.0), Vector3(feet.x + dir * (RADIUS + OBSTACLE_REACH), feet.y + 0.2, 0.0), MASK_WORLD, [get_rid()])
	var face_hit := space.intersect_ray(face)
	if face_hit.is_empty() or face_hit.normal.x * dir > -0.9:
		return {}
	var wall_x: float = face_hit.position.x
	# Rayon vers le bas lancé au-dessus de la hauteur maximale : s'il part de
	# l'intérieur d'un obstacle plus haut, il ne touche rien.
	var probe_x := wall_x + dir * 0.12
	var down := PhysicsRayQueryParameters3D.create(Vector3(probe_x, feet.y + stats.vault_max_height + 0.05, 0.0), Vector3(probe_x, feet.y + 0.05, 0.0), MASK_WORLD | MASK_PLATFORMS, [get_rid()])
	var top_hit := space.intersect_ray(down)
	if top_hit.is_empty() or top_hit.normal.y < 0.9:
		return {}
	var top: float = top_hit.position.y
	if top - feet.y < stats.vault_min_height:
		return {}
	if _overlaps(MASK_WORLD, Vector3(wall_x + dir * (RADIUS + 0.15), top + 0.03, 0.0)):
		return {}
	return {"top": top, "wall_x": wall_x}


## Cherche devant le héros un mur à escalader : face verticale à moins de
## `OBSTACLE_REACH`, dessus plus haut qu'un obstacle à enjamber mais à moins
## de `wall_climb_max_height` des pieds, avec de la place pour se tenir
## dessus. Renvoie `{top, wall_x}` ou un dictionnaire vide.
func find_wall(dir: float) -> Dictionary:
	var space := get_world_3d().direct_space_state
	var feet := global_position
	var face := PhysicsRayQueryParameters3D.create(Vector3(feet.x, feet.y + 1.0, 0.0), Vector3(feet.x + dir * (RADIUS + OBSTACLE_REACH), feet.y + 1.0, 0.0), MASK_WORLD, [get_rid()])
	var face_hit := space.intersect_ray(face)
	if face_hit.is_empty() or face_hit.normal.x * dir > -0.9:
		return {}
	var wall_x: float = face_hit.position.x
	var probe_x := wall_x + dir * 0.15
	var down := PhysicsRayQueryParameters3D.create(Vector3(probe_x, feet.y + stats.wall_climb_max_height + 0.3, 0.0), Vector3(probe_x, feet.y + 1.0, 0.0), MASK_WORLD, [get_rid()])
	var top_hit := space.intersect_ray(down)
	if top_hit.is_empty() or top_hit.normal.y < 0.9:
		return {}
	var top: float = top_hit.position.y
	if top - feet.y > stats.wall_climb_max_height:
		return {}
	if _overlaps(MASK_WORLD, Vector3(wall_x + dir * (RADIUS + 0.15), top + 0.03, 0.0)):
		return {}
	return {"top": top, "wall_x": wall_x}


## Enjamber : mains sur le dessus, traction, un pied posé, l'autre jambe
## ramenée, redressement. Trajet scripté (sans collision) calé sur
## l'animation ; durée selon la hauteur.
func _start_vault(obstacle: Dictionary) -> void:
	state = State.VAULT
	_vault_t = 0.0
	_vault_from = global_position
	_vault_to = Vector3(obstacle.wall_x + facing * (RADIUS + 0.15), obstacle.top, 0.0)
	var height := _vault_to.y - _vault_from.y
	_vault_time = stats.vault_time * lerpf(0.6, 1.0, clampf(height / VAULT_REFERENCE, 0.0, 1.25))
	velocity = Vector3.ZERO
	_jumping = false
	vaulted.emit()
	Sfx.play_at(&"climb", global_position, -8.0)


func _update_vault(delta: float) -> void:
	_vault_t += delta / _vault_time
	var t := minf(_vault_t, 1.0)
	var forward := CaptiveModel._pairs(VAULT_FORWARD, t)
	var up := CaptiveModel._pairs(VAULT_HEIGHT, t)
	global_position = Vector3(lerpf(_vault_from.x, _vault_to.x, forward), lerpf(_vault_from.y, _vault_to.y, up), 0.0)
	velocity = Vector3.ZERO
	if _vault_t >= 1.0:
		state = State.GROUND
		_coyote = stats.coyote_time
		_platforms_solid = true
		set_collision_mask_value(2, true)
		apply_floor_snap()


## S'agripper au mur pour l'escalader. Si le dessus est déjà à portée de
## mains, on se hisse directement.
func _start_wall(wall: Dictionary) -> void:
	_ledge_top = wall.top
	_ledge_wall = wall.wall_x
	velocity = Vector3.ZERO
	_jumping = false
	_wall_travel = 0.0
	global_position = Vector3(_ledge_wall - facing * (RADIUS + 0.02), global_position.y, 0.0)
	reset_physics_interpolation()
	wall_climb_started.emit()
	Sfx.play_at(&"grab", global_position + Vector3.UP * 1.6, -10.0)
	if global_position.y >= _ledge_top - HANG_HEIGHT:
		_start_mantle()
	else:
		state = State.WALL


## Escalade du mur : haut pour monter, bas pour descendre, rien pour rester
## agrippé, saut pour lâcher. Arrivé en haut avec haut tenu, il se hisse ;
## sinon il pend au rebord. Arrivé au sol en descendant, il se relève.
func _update_wall(delta: float, jump_pressed: bool) -> void:
	if jump_pressed:
		state = State.AIR
		_regrab_timer = stats.regrab_delay
		velocity = Vector3.ZERO
		return
	var climb := 0.0
	if controls.move.y > 0.5:
		climb = 1.0
	elif controls.move.y < -0.5:
		climb = -1.0
	var speed := stats.wall_climb_speed if climb > 0.0 else stats.wall_descend_speed
	var hang_y := _ledge_top - HANG_HEIGHT
	if climb > 0.0 and global_position.y + speed * delta >= hang_y:
		global_position.y = hang_y
		_start_mantle()
		return
	var before := global_position.y
	velocity = Vector3(0.0, climb * speed, 0.0)
	move_and_slide()
	velocity = Vector3.ZERO
	global_position.x = _ledge_wall - facing * (RADIUS + 0.02)
	_wall_travel += absf(global_position.y - before)
	if climb < 0.0 and is_on_floor():
		state = State.GROUND
		_coyote = stats.coyote_time
	elif climb >= 0.0 and global_position.y > hang_y:
		global_position.y = hang_y
		state = State.HANG


## Vrai si une face de mur continue sous le rebord saisi (on peut y poser
## les pieds pour descendre), au lieu du vide sous une plateforme.
func _wall_below() -> bool:
	var feet := global_position
	var query := PhysicsRayQueryParameters3D.create(Vector3(feet.x, feet.y + 0.9, 0.0), Vector3(feet.x + facing * (RADIUS + 0.2), feet.y + 0.9, 0.0), MASK_WORLD, [get_rid()])
	return not get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## Se hisser : le corps monte d'abord le long du mur, puis avance sur le
## dessus. Déplacement scripté, sans collision (le chemin est vérifié par
## `find_ledge`).
func _update_climb(delta: float) -> void:
	_climb_t += delta / stats.climb_time
	var t := _climb_progress()
	var rise := smoothstep(0.0, 0.62, t)
	var forward := smoothstep(0.45, 1.0, t)
	global_position = Vector3(lerpf(_climb_from.x, _climb_stand.x, forward), lerpf(_climb_from.y, _climb_stand.y, rise), 0.0)
	velocity = Vector3.ZERO
	if _climb_t >= 1.0 and _climb_down:
		_climb_down = false
		state = State.HANG
		global_position = _climb_from
		Sfx.play_at(&"grab", global_position + Vector3.UP * HANG_HEIGHT, -10.0)
		ledge_descended.emit()
	elif _climb_t >= 1.0:
		state = State.GROUND
		_coyote = stats.coyote_time
		# Posé sur le dessus : rien à traverser, le rebord peut être une plateforme.
		_platforms_solid = true
		set_collision_mask_value(2, true)
		apply_floor_snap()
		ledge_climbed.emit()


# --- Roulade ---------------------------------------------------------------

func _start_roll(input_x: float) -> void:
	_roll_dir = signf(input_x) if input_x != 0.0 else facing
	facing = _roll_dir
	_snap_turn()
	state = State.ROLL
	_roll_t = 0.0
	_jumping = false
	_set_low(true)
	rolled.emit()
	Sfx.play_at(&"roll", global_position, -8.0)


func _update_roll(delta: float) -> void:
	_roll_t += delta
	var speed := stats.roll_speed if _roll_t < stats.roll_time * 0.75 else stats.roll_speed * 0.55
	velocity.x = _roll_dir * speed
	velocity.y = maxf(velocity.y - stats.fall_gravity * delta, -stats.max_fall_speed)
	_update_platform_mask()
	move_and_slide()
	# Sous un plafond bas, la roulade continue jusqu'à pouvoir se relever.
	if _roll_t >= stats.roll_time and _can_stand():
		_set_low(false)
		_roll_cooldown = stats.roll_cooldown
		state = State.GROUND if is_on_floor() else State.AIR
		if state == State.GROUND:
			_coyote = stats.coyote_time


# --- Outils ----------------------------------------------------------------

func _set_low(low: bool) -> void:
	_stand_shape.disabled = low
	_low_shape.disabled = not low


func _can_stand() -> bool:
	return not _overlaps(MASK_WORLD, global_position)


## Vrai si la forme du héros (debout, ou basse pour `low`), placée pieds à
## `at`, chevauche un corps des couches `mask`.
func _overlaps(mask: int, at: Vector3, low: bool = false) -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _low_query if low else _stand_query
	var height := LOW_HEIGHT if low else STAND_HEIGHT
	query.transform = Transform3D(Basis.IDENTITY, at + Vector3.UP * (height * 0.5))
	query.collision_mask = mask
	query.exclude = [get_rid()]
	return not get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


## Orientation du modèle alignée d'un coup sur `facing` (roulade, prise de
## rebord, téléportation).
func _snap_turn() -> void:
	_turn = facing
	_turn_vel = 0.0
	_turn_target = facing
	_turn_time = -1.0


## Fait tourner l'orientation affichée vers `facing` en passant face à la
## caméra. Un nouveau demi-tour pendant le précédent repart de l'orientation
## en cours.
func _update_turn(delta: float) -> void:
	if facing != _turn_target:
		_turn_target = facing
		_turn_start = _turn
		_turn_time = 0.0
	var before := _turn
	if _turn_time < 0.0:
		_turn = facing
	else:
		_turn_time += delta
		var t := _turn_time
		if _turn_start * facing > 0.0:
			# Déjà du bon côté (demi-tour annulé en route) : retour direct.
			var back := maxf((1.0 - absf(_turn_start)) * HALF_TURN_TIME, 0.001)
			_turn = lerpf(_turn_start, facing, smoothstep(0.0, 1.0, t / back))
			if t >= back:
				_turn_time = -1.0
		else:
			var to_front := absf(_turn_start) * HALF_TURN_TIME
			var hold := FRONT_HOLD * absf(_turn_start)
			if t < to_front:
				_turn = lerpf(_turn_start, 0.0, smoothstep(0.0, 1.0, t / to_front))
			elif t < to_front + hold:
				_turn = 0.0
			else:
				var u := (t - to_front - hold) / HALF_TURN_TIME
				_turn = lerpf(0.0, facing, smoothstep(0.0, 1.0, u))
				if u >= 1.0:
					_turn_time = -1.0
	_turn_vel = (_turn - before) / delta


func _update_model(delta: float) -> void:
	if delta > 0.0:
		_update_turn(delta)
		var accel := (velocity.x - _prev_vx) / delta
		_accel_x = lerpf(_accel_x, accel, 1.0 - exp(-ACCEL_SMOOTHING * delta))
	_prev_vx = velocity.x
	# De -π/2 (face à +X) à +π/2 (face à -X) en passant par π : le demi-tour
	# se fait face à la caméra.
	_visual.rotation.y = PI + _turn * PI / 2.0
	# Avant du modèle selon X : 1 tourné vers +X, -1 vers -X, 0 face caméra.
	var forward_x := sin(_turn * PI / 2.0)
	_model.turn_rate = _turn_vel * PI / 2.0
	_model.drive = clampf(_accel_x * forward_x / stats.ground_accel, -1.0, 1.0) if state == State.GROUND else 0.0
	_model.move_ratio = clampf(absf(velocity.x) / stats.run_speed, 0.0, 1.0) if state == State.GROUND else 0.0
	_model.armed = armed
	_model.airborne = state == State.AIR
	_model.vertical_speed = velocity.y
	_model.hanging = state == State.HANG
	_model.climb_progress = _climb_progress() if state == State.CLIMB else -1.0
	_model.roll_progress = fposmod(_roll_t / stats.roll_time, 1.0) if state == State.ROLL else -1.0
	_model.recover_progress = _recover_t / stats.recovery_time if state == State.RECOVER else -1.0
	_model.vault_progress = minf(_vault_t, 1.0) if state == State.VAULT else -1.0
	_model.wall_climbing = state == State.WALL
	_model.wall_travel = _wall_travel
	if state == State.HANG or state == State.CLIMB or state == State.WALL:
		# Position du rebord dans le repère du modèle (-Z = devant).
		_model.ledge = Vector3(0.0, _ledge_top - global_position.y, -(_ledge_wall - global_position.x) * facing)
