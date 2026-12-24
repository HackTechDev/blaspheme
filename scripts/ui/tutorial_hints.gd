class_name TutorialHints
extends CanvasLayer
## Bulles d'aide d'un niveau d'initiation : chaque bulle apparaît en fondu
## quand le héros se trouve dans sa zone (et que sa condition est remplie),
## pointée sur un point du décor ou au-dessus d'un personnage, et s'efface
## quand il en sort.
##
## Deux sortes de bulles :
## - de lieu (`add_place`) : zone de la salle (pieds du héros) et point du
##   décor où pointer ; plusieurs peuvent être visibles ensemble ;
## - de situation (`add_situation`) : condition seule, bulle au-dessus de la
##   tête du héros ; seule la première vraie (ordre d'ajout) s'affiche, elle
##   passe devant les bulles de lieu (cachées pendant ce temps).

## Vitesse du fondu (part de l'opacité par seconde).
const FADE_RATE := 6.0
## Hauteur au-dessus des pieds du héros où pointent les bulles de situation.
const HEAD_HEIGHT := 2.35

class Hint:
	var zone := Rect2()
	var anchor := Vector3.ZERO
	var situation := false
	var condition: Callable
	var bubble: HintBubble
	var wanted := false

var player: Player
var camera: Camera3D
var hints: Array[Hint] = []


func _init() -> void:
	# Sous le voile noir des fondus (`PlayerHud`, calque 2).
	layer = 1


func setup(p_player: Player, p_camera: Camera3D) -> void:
	player = p_player
	camera = p_camera


## Bulle de lieu : visible quand les pieds du héros sont dans `zone` (x, y,
## largeur, hauteur, en mètres) et que `condition` (facultative) est vraie ;
## pointe sur `anchor`. `entries` : liste de [touche, action] (voir
## `HintBubble`).
func add_place(zone: Rect2, anchor: Vector3, entries: Array, condition := Callable()) -> HintBubble:
	var hint := Hint.new()
	hint.zone = zone
	hint.anchor = anchor
	hint.condition = condition
	return _add(hint, entries)


## Bulle de situation : visible quand `condition` est vraie, au-dessus de la
## tête du héros.
func add_situation(condition: Callable, entries: Array) -> HintBubble:
	var hint := Hint.new()
	hint.situation = true
	hint.condition = condition
	return _add(hint, entries)


func _add(hint: Hint, entries: Array) -> HintBubble:
	hint.bubble = HintBubble.new(entries)
	add_child(hint.bubble)
	hints.append(hint)
	return hint.bubble


## Vrai si la bulle doit être affichée (avant priorité entre situations).
func wants(hint: Hint) -> bool:
	if player == null or player.is_dead():
		return false
	if not hint.situation and not hint.zone.has_point(Vector2(player.global_position.x, player.global_position.y)):
		return false
	return not hint.condition.is_valid() or hint.condition.call()


func _process(delta: float) -> void:
	if player == null or camera == null:
		return
	var situation_shown := false
	for hint in hints:
		var show := wants(hint)
		if hint.situation:
			show = show and not situation_shown
			situation_shown = situation_shown or show
		hint.wanted = show
	for hint in hints:
		var show := hint.wanted
		if not hint.situation and situation_shown:
			show = false
		var target := 1.0 if show else 0.0
		var bubble := hint.bubble
		bubble.modulate.a = move_toward(bubble.modulate.a, target, FADE_RATE * delta)
		bubble.visible = bubble.modulate.a > 0.01
		if not bubble.visible:
			continue
		var at := hint.anchor
		if hint.situation:
			at = player.global_position + Vector3(0.0, HEAD_HEIGHT, 0.0)
		bubble.point_at(_to_screen(at, bubble.position))


## Point de l'écran où pointer pour `at` ; `fallback` si la projection
## est impossible (vue sans taille, point derrière ou sur le plan de la
## caméra). Projection perspective faite ici (hauteur de champ fixe, comme
## la caméra de salle) plutôt que `unproject_position`, qui échoue tant que
## la caméra n'a pas été rendue.
func _to_screen(at: Vector3, fallback: Vector2) -> Vector2:
	var screen := get_viewport().get_visible_rect().size
	if screen.y < 1.0:
		return fallback
	var local := camera.global_transform.affine_inverse() * at
	if local.z > -camera.near:
		return fallback
	var half := tan(deg_to_rad(camera.fov) * 0.5)
	var ndc := Vector2(local.x / -local.z / (half * screen.x / screen.y), local.y / -local.z / half)
	return Vector2((ndc.x + 1.0) * 0.5 * screen.x, (1.0 - ndc.y) * 0.5 * screen.y)


## Bulles affichées (opacité visée atteinte ou en cours), pour les tests.
func shown() -> Array[HintBubble]:
	var out: Array[HintBubble] = []
	for hint in hints:
		if hint.bubble.visible and hint.bubble.modulate.a > 0.0:
			out.append(hint.bubble)
	return out
