class_name Hit
extends RefCounted
## Un coup porté : dégâts, sens et force du recul, auteur. Reçu par
## `take_hit(hit) -> bool` (héros, ennemis), qui renvoie vrai s'il a porté.
##
## Le héros pare les coups `parryable` reçus de face pendant sa fenêtre de
## parade : il marque alors le coup `parried` et renvoie faux, et l'ennemi
## qui l'a porté est déséquilibré.

const MASK_WORLD := 1
## Hauteurs (m, au-dessus des pieds) d'où part un coup et où il peut porter,
## pour savoir si un mur l'arrête (`reaches`).
const FROM_HEIGHTS: Array[float] = [0.5, 1.2]
const TO_HEIGHTS: Array[float] = [0.3, 0.9, 1.5]

var damage: float = 0.0
## Sens du recul selon X (+1 vers la droite, -1 vers la gauche).
var direction: float = 1.0
## Vitesse de recul horizontale (m/s) donnée à la cible.
var knockback: float = 0.0
## Coup lourd : interrompt la cible même pendant une attaque.
var heavy: bool = false
## Faux : imparable (annonce rouge).
var parryable: bool = true
## Écrit par la cible : le coup a été paré.
var parried: bool = false
## Contre (après une parade) : étourdit la cible s'il ne la tue pas.
var counter: bool = false
## Exécution d'un ennemi étourdi : le tue quels que soient ses points de vie.
var execution: bool = false
## Coup de lame (le Croc) : fait jaillir le sang de la cible (voir
## `BloodSpray`). Faux pour l'onde du Psaume.
var blade: bool = false
var source: Node3D


static func make(amount: float, dir: float, push: float, from: Node3D = null, is_heavy: bool = false) -> Hit:
	var hit := Hit.new()
	hit.damage = amount
	hit.direction = signf(dir) if dir != 0.0 else 1.0
	hit.knockback = push
	hit.source = from
	hit.heavy = is_heavy
	return hit


## Cherche, dans la boîte `box` (centre et demi-tailles, repère du monde), les
## corps des couches `mask` qui savent recevoir un coup (`take_hit`). `exclude`
## : RID à ignorer.
static func query_targets(space: PhysicsDirectSpaceState3D, center: Vector3, half: Vector3, mask: int, exclude: Array[RID] = []) -> Array[Node3D]:
	var shape := BoxShape3D.new()
	shape.size = half * 2.0
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, center)
	query.collision_mask = mask
	query.exclude = exclude
	var found: Array[Node3D] = []
	for result in space.intersect_shape(query, 16):
		var body := result.get("collider") as Node3D
		if body != null and body.has_method(&"take_hit") and not found.has(body):
			found.append(body)
	return found


## Vrai si un coup parti de `feet` (pieds de l'attaquant, ou point du sol d'où
## il jaillit) atteint `target` sans qu'un mur l'arrête. Une seule ligne
## dégagée suffit : une marche ou un plafond bas ne protège pas une cible à
## moitié découverte. Les plateformes n'arrêtent pas les coups.
static func reaches(space: PhysicsDirectSpaceState3D, feet: Vector3, target: Node3D) -> bool:
	for from in FROM_HEIGHTS:
		for to in TO_HEIGHTS:
			var ray := PhysicsRayQueryParameters3D.create(feet + Vector3.UP * from, target.global_position + Vector3.UP * to, MASK_WORLD)
			if space.intersect_ray(ray).is_empty():
				return true
	return false
