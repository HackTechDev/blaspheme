class_name CaptiveModel
extends Node3D
## Modèle 3D procédural du Captif, le héros.
##
## Squelette, IK des bras et outils d'images clés repris de `SoldierModel`
## (projet *Commando*) ; silhouette gothique : cage de fer verrouillée sur la
## tête, manteau en lambeaux, chaînes rivées, le Croc (lame-crochet) à la main
## ou porté sur le côté.
## Le modèle regarde vers -Z, pieds à l'origine. L'animation est procédurale :
## chaque image, une pose cible (`Pose`) est calculée selon l'état, puis les
## articulations la rejoignent avec un lissage.

const HIP_HEIGHT := 0.92
const THIGH_LENGTH := 0.44
const SHIN_LENGTH := 0.40
const UPPER_ARM_LENGTH := 0.29
const FOREARM_LENGTH := 0.29
const ANKLE_MIN := -0.9
const ANKLE_MAX := 1.0
## Direction des coudes par défaut (repère du torse, x vers l'extérieur).
const ARM_POLE := Vector3(0.7, -1.0, 0.2)
## Coudes vers l'extérieur et l'arrière, bras levés (suspendu).
const HANG_POLE := Vector3(1.0, 0.2, 0.6)
## Le Croc dans la main droite : inclinaison de la lame par rapport à
## l'avant-bras (vers l'avant).
const SWORD_TILT := 1.15
## Taille du Croc : lame de 0,8 m du pommeau à la courbe du crochet (1,08 m
## avant réduction).
const SWORD_SCALE := 0.75
## Le Croc porté sur le côté (repère du torse) : poignée à la ceinture, sur
## la hanche droite, lame vers le bas et l'arrière, un peu écartée de la
## cuisse.
static var sword_side := Transform3D(Basis.from_euler(Vector3(-0.22, 0.0, 0.1)), Vector3(0.25, 0.08, 0.04))
const SHEATH_TIME := 0.22
## Cadence de la course (rad/s) à pleine vitesse (5,5 m/s : environ 2,9 m par cycle).
const RUN_PHASE_RATE := 12.0

# Se hisser sur un rebord (instants 0..1, synchronisés avec le trajet du corps
# dans `Player._update_climb`) : suspendu, traction (coudes pliés), buste
# par-dessus le rebord, genou gauche posé dessus, redressement.
const CLIMB_TIMES: Array[float] = [0.0, 0.35, 0.6, 0.8, 1.0]
const CLIMB_HIPS: Array[float] = [0.98, 0.95, 0.62, 0.55, 0.9]
const CLIMB_LEAN: Array[float] = [-0.1, -0.45, -0.7, -0.35, -0.08]
const CLIMB_THIGH_L: Array[float] = [0.25, 0.5, 1.6, 1.45, 0.15]
const CLIMB_KNEE_L: Array[float] = [-0.6, -1.0, -2.0, -1.45, -0.2]
const CLIMB_THIGH_R: Array[float] = [0.1, 0.2, 0.7, -0.1, -0.1]
const CLIMB_KNEE_R: Array[float] = [-0.35, -0.5, -1.6, -1.47, -0.1]
const CLIMB_BODY_Z: Array[float] = [-0.1, -0.12, -0.08, 0.0, 0.0]
const CLIMB_HEAD: Array[float] = [0.35, 0.1, 0.05, 0.0, -0.1]
# Enjamber un obstacle à mi-hauteur : images clés de l'escalade d'une caisse
# de *Commando* (`SoldierModel.CLIMB_UP_*`), par paires (instant 0..1,
# valeur), calculées pour 1,2 m sans que les membres ne traversent
# l'obstacle : accroupi, mains sur le rebord, traction, pied droit posé sur
# le dessus, jambe gauche ramenée, redressement.
const VAULT_HIPS: Array[float] = [0, 0.92, 0.12, 0.85, 0.26, 0.95, 0.45, 0.801, 0.54, 0.95, 0.62, 0.95, 0.72, 0.95, 0.84, 0.793, 1, 0.92]
const VAULT_THIGH_L: Array[float] = [0, 0, 0.12, 0.3, 0.26, 0.285, 0.45, 0.271, 0.54, 0.283, 0.62, 0.298, 0.72, 0.419, 0.84, 0.6, 1, 0]
const VAULT_KNEE_L: Array[float] = [0, 0, 0.12, -0.788, 0.26, -0.869, 0.45, -0.954, 0.54, -1.032, 0.62, -1.107, 0.72, -1.157, 0.84, -1.2, 1, 0]
const VAULT_THIGH_R: Array[float] = [0, 0, 0.12, 0.3, 0.26, 0.227, 0.45, 0.156, 0.54, 0.723, 0.62, 1.325, 0.72, 0.962, 0.84, 0.6, 1, 0]
const VAULT_KNEE_R: Array[float] = [0, 0, 0.12, -0.793, 0.26, -1.238, 0.45, -1.678, 0.54, -1.987, 0.62, -1.663, 0.72, -1.431, 0.84, -1.2, 1, 0]
const VAULT_LEAN: Array[float] = [0, 0, 0.12, -0.181, 0.26, -0.375, 0.45, -0.612, 0.54, -1.1, 0.62, -0.831, 0.72, -0.556, 0.84, -0.277, 1, 0]
const VAULT_SHEATH: Array[float] = [0.0, 0.0, 0.14, 1.0, 0.82, 1.0, 1.0, 0.0]
## Mains (repère du torse) aux instants `VAULT_HAND_TIMES` : repos, tendues
## vers le dessus, appui pour pousser, appui, repos.
const VAULT_HAND_TIMES: Array[float] = [0.0, 0.2, 0.45, 0.72, 0.96]
const VAULT_REACH := Vector3(0.2, 0.5, -0.42)
const VAULT_PUSH := Vector3(0.22, 0.05, -0.25)
## Escalade d'un mur : distance grimpée par cycle complet (deux prises de
## chaque main).
const WALL_STRIDE := 0.9

# Attaques : pour chaque type (enchaînement 1 à 3, en l'air, vers le bas,
# parade, contre, exécution, Psaume ; voir `Player.ATTACK_*`),
# pose aux instants 0 (garde), 1 (fin de la préparation), 2 (fin du coup) et
# 3 (retour en garde) : main droite (repère du torse), inclinaison du Croc,
# buste penché (lean) et tourné (twist).
const ATTACK_HAND: Array = [
	# 1 : taille en diagonale, de haut derrière l'épaule à bas devant.
	[Vector3(0.27, 0.1, -0.2), Vector3(0.3, 0.78, 0.12), Vector3(0.18, 0.02, -0.5), Vector3(0.27, 0.1, -0.2)],
	# 2 : revers montant, de bas derrière à haut devant.
	[Vector3(0.27, 0.1, -0.2), Vector3(0.32, -0.02, 0.28), Vector3(0.12, 0.72, -0.42), Vector3(0.27, 0.1, -0.2)],
	# 3 : coup lourd par-dessus la tête, jusqu'au sol devant.
	[Vector3(0.27, 0.1, -0.2), Vector3(0.12, 0.98, 0.1), Vector3(0.14, -0.12, -0.52), Vector3(0.27, 0.1, -0.2)],
	# En l'air : taille horizontale.
	[Vector3(0.3, 0.2, -0.1), Vector3(0.34, 0.55, 0.28), Vector3(0.08, 0.42, -0.52), Vector3(0.3, 0.2, -0.1)],
	# Vers le bas : Croc levé, puis planté sous les pieds.
	[Vector3(0.3, 0.2, -0.1), Vector3(0.22, 0.7, -0.15), Vector3(0.1, -0.25, -0.12), Vector3(0.1, -0.2, -0.12)],
	# Parade : Croc en travers devant la poitrine, lame dressée.
	[Vector3(0.27, 0.1, -0.2), Vector3(0.1, 0.42, -0.34), Vector3(0.1, 0.44, -0.32), Vector3(0.27, 0.1, -0.2)],
	# Contre : ramené à la hanche, puis estoc droit devant.
	[Vector3(0.27, 0.1, -0.2), Vector3(0.32, 0.25, 0.18), Vector3(0.1, 0.36, -0.62), Vector3(0.27, 0.1, -0.2)],
	# Exécution : Croc levé haut, puis planté devant, à hauteur d'un homme à
	# genoux.
	[Vector3(0.27, 0.1, -0.2), Vector3(0.16, 0.9, -0.08), Vector3(0.12, 0.0, -0.5), Vector3(0.14, 0.05, -0.45)],
	# Psaume : Croc brandi à la verticale au-dessus de la tête.
	[Vector3(0.27, 0.1, -0.2), Vector3(0.12, 0.98, -0.12), Vector3(0.12, 1.02, -0.12), Vector3(0.27, 0.1, -0.2)],
]
# Inclinaison du Croc : 0 = lame dans le prolongement de l'avant-bras ;
# positive, elle bascule vers l'avant du poignet (avant-bras levé : du haut
# vers l'avant puis le bas ; tendu devant : vers le haut).
const ATTACK_TILT: Array = [
	[1.15, -0.7, -0.2, 1.15],
	[1.15, -0.8, 0.5, 1.15],
	[1.15, -1.8, -0.3, 1.15],
	[1.2, 0.2, 0.0, 1.2],
	[1.2, 2.9, 0.05, 0.05],
	[1.15, 2.0, 2.0, 1.15],
	[1.15, 0.6, 0.12, 1.15],
	[1.15, 2.9, 0.35, 0.35],
	[1.15, 0.05, 0.05, 1.15],
]
const ATTACK_LEAN: Array = [
	[0.0, 0.12, -0.32, -0.05],
	[0.0, -0.05, -0.15, -0.05],
	[0.0, 0.22, -0.55, -0.1],
	[0.0, 0.05, -0.2, 0.0],
	[0.0, 0.1, -0.35, -0.3],
	[0.0, 0.08, 0.06, 0.0],
	[0.0, 0.12, -0.4, -0.05],
	[0.0, 0.15, -0.6, -0.4],
	[0.0, 0.18, 0.22, 0.0],
]
const ATTACK_TWIST: Array = [
	[0.15, 0.4, -0.35, 0.1],
	[0.15, 0.45, -0.3, 0.1],
	[0.15, 0.2, -0.2, 0.1],
	[0.0, 0.55, -0.5, 0.0],
	[0.0, 0.1, 0.0, 0.0],
	[0.15, 0.35, 0.35, 0.1],
	[0.15, 0.6, -0.4, 0.1],
	[0.15, 0.1, 0.0, 0.0],
	[0.15, 0.0, 0.0, 0.1],
]

# Réception lourde (instants 0..1 de la récupération) : un genou à terre,
# main gauche au sol, puis redressement.
const RECOVER_TIMES: Array[float] = [0.0, 0.15, 0.6, 1.0]
const RECOVER_HIPS: Array[float] = [0.8, 0.52, 0.55, 0.88]
const RECOVER_THIGH_L: Array[float] = [0.5, 1.45, 1.4, 0.18]
const RECOVER_KNEE_L: Array[float] = [-1.0, -1.45, -1.4, -0.25]
const RECOVER_THIGH_R: Array[float] = [0.4, -0.1, -0.1, -0.12]
const RECOVER_KNEE_R: Array[float] = [-1.0, -1.47, -1.45, -0.1]
const RECOVER_LEAN: Array[float] = [-0.3, -0.6, -0.4, -0.1]

## Palette rouge sang : manteau sang séché, cuir sang-de-bœuf, bandages
## imbibés, ferrures cuivrées ; peau pâle et lame d'acier pour le contraste.
@export var coat_color := Color(0.42, 0.035, 0.06)
@export var leather_color := Color(0.33, 0.06, 0.06)
@export var skin_color := Color(0.8, 0.68, 0.63)
@export var iron_color := Color(0.42, 0.36, 0.38)
@export var brass_color := Color(0.45, 0.13, 0.08)
@export var bandage_color := Color(0.5, 0.14, 0.13)
@export var blood_color := Color(0.45, 0.0, 0.02)
## Lueur des yeux derrière la cage.
@export var eye_color := Color(1.0, 0.16, 0.1)
## Calques de rendu des maillages : le calque 2 reçoit la lumière propre au
## héros (`CharacterLight`, qui n'éclaire que lui).
@export_flags_3d_render var render_layers: int = 0b11
## Cadence des poses (images par seconde) : 0 = chaque image ; sinon la pose
## est tenue entre deux pas, comme une animation image par image (rendu
## pixel-art). Le déplacement du héros reste fluide.
var animation_fps: float = 0.0
## Valeur écrite dans le tampon de pochoir par les maillages du héros.
const STENCIL_REF := 1
var _held := 0.0

## Vitesse au sol, de 0 (arrêt) à 1 (course).
var move_ratio: float = 0.0
## Le Croc en main ; sinon porté sur le côté.
var armed: bool = true
## Vitesse de rotation du demi-tour (rad/s, signe de la rotation autour de Y) :
## la tête et les épaules devancent le corps.
var turn_rate: float = 0.0
## Accélération vers l'avant du modèle, de -1 (freinage, dérapage) à 1
## (élan) : le buste se penche en conséquence, le manteau suit par inertie.
var drive: float = 0.0
## En l'air (saut, chute) et vitesse verticale (m/s, + vers le haut).
var airborne: bool = false
var vertical_speed: float = 0.0
## Suspendu à un rebord.
var hanging: bool = false
## Position du rebord saisi, dans le repère du modèle (suspendu ou en escalade).
var ledge: Vector3 = Vector3(0.0, 1.95, -0.32)
## Avancement (0 à 1) pour se hisser, de la roulade, de la récupération
## après une réception lourde ; négatif hors de ces actions.
var climb_progress: float = -1.0
var roll_progress: float = -1.0
## Roulade sous un plafond bas : reste en boule d'un tour à l'autre (sinon il
## se déplie à chaque tour et sa tête entre dans le plafond).
var roll_tucked: bool = false
var recover_progress: float = -1.0
## Avancement (0 à 1) de l'enjambement d'un obstacle ; négatif hors action.
var vault_progress: float = -1.0
## Agrippé à un mur, et distance parcourue le long du mur (cadence des prises).
var wall_climbing: bool = false
var wall_travel: float = 0.0
## Attaque en cours (-1 sans attaque ; voir `Player.attacked`) et son
## avancement : 0 à 1 préparation, 1 à 2 coup, 2 à 3 retour.
var attack_kind: int = -1
var attack_phase: float = -1.0
## Coup reçu (0 à 1 pendant le recul) ; mort (secondes depuis la mort).
## Négatifs hors de ces états.
var hurt_progress: float = -1.0
var dead_progress: float = -1.0

var _body: Node3D
var _hips: Node3D
var _torso: Node3D
var _head: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _knee_l: Node3D
var _knee_r: Node3D
var _ankle_l: Node3D
var _ankle_r: Node3D
## Pivots des bras : [épaule gauche, coude gauche, épaule droite, coude droit].
var _arm_joints: Array[Node3D] = []
## Pans du manteau : avant G/D, arrière G/D, flanc G/D.
var _flaps: Array[Node3D] = []
var _sword: Node3D
var _sheath: float = 0.0
var _sword_tilt: float = SWORD_TILT
var _phase: float = 0.0
var _last_step: int = 0
var _time: float = 0.0
## Choc de la dernière réception (0 à 1), qui s'amortit.
var _land_kick: float = 0.0
var _pitch: float = 0.0

var _m_coat: StandardMaterial3D
var _m_leather: StandardMaterial3D
var _m_skin: StandardMaterial3D
var _m_iron: StandardMaterial3D
var _m_brass: StandardMaterial3D
var _m_bandage: StandardMaterial3D
var _m_blood: StandardMaterial3D
var _m_eye: StandardMaterial3D
var _m_blade: StandardMaterial3D


## Pose cible d'une image. Mains dans le repère du torse.
class Pose:
	var pitch := 0.0
	## Hauteur du centre de rotation du corps (roulade).
	var pivot_y := 0.0
	var body_pos := Vector3.ZERO
	var hips_y := HIP_HEIGHT
	var thigh := Vector2.ZERO
	var knee := Vector2.ZERO
	var spread := Vector2.ZERO
	var lean := 0.0
	var side := 0.0
	var twist := 0.0
	var head := Vector2.ZERO
	var left := Vector3(-0.27, 0.06, -0.05)
	var right := Vector3(0.27, 0.1, -0.15)
	var pole := ARM_POLE
	var sheath := 0.0
	## Inclinaison du Croc par rapport à l'avant-bras (+ vers l'avant).
	var sword_tilt := SWORD_TILT
	## Pans du manteau soulevés (chute, roulade).
	var coat := 0.0
	## Pans du manteau projetés vers l'avant (+) ou l'arrière (-) par inertie.
	var coat_swing := 0.0
	## Vitesse de rapprochement des articulations (1/s).
	var rate := 14.0
	## Rotation du corps imposée sans lissage (elle fait un tour complet).
	var direct_pitch := false


func _ready() -> void:
	add_to_group(&"pixel_animated")
	_m_coat = _mat(coat_color, 0.9)
	_m_leather = _mat(leather_color, 0.6)
	_m_skin = _mat(skin_color, 0.75)
	_m_iron = _mat(iron_color, 0.45, 0.85)
	_m_brass = _mat(brass_color, 0.35, 0.9)
	_m_bandage = _mat(bandage_color, 0.95)
	_m_blood = _mat(blood_color, 0.5)
	_m_eye = _mat(eye_color, 1.0)
	_m_eye.emission_enabled = true
	_m_eye.emission = eye_color
	_m_eye.emission_energy_multiplier = 3.0
	_m_blade = _mat(Color(0.62, 0.6, 0.58), 0.38, 0.6)

	_body = _pivot(self, Vector3.ZERO, "Body")
	_hips = _pivot(_body, Vector3(0.0, HIP_HEIGHT, 0.0), "Hips")
	_build_legs()
	_build_coat()
	_build_torso()
	_build_head()
	_build_arm(-1.0)
	_build_arm(1.0)
	_build_sword()
	var rest := Pose.new()
	var arms := _solve_arms(rest.left, rest.right, rest.pole)
	for i in _arm_joints.size():
		_arm_joints[i].quaternion = arms[i]


func _process(frame_delta: float) -> void:
	var delta := frame_delta
	if animation_fps > 0.0:
		_held += frame_delta
		if _held < 1.0 / animation_fps:
			return
		delta = _held
		_held = 0.0
	_time += delta
	_land_kick = maxf(_land_kick - delta * 4.0, 0.0)
	var pose := Pose.new()
	if dead_progress >= 0.0:
		_pose_dead(pose, dead_progress)
	elif hurt_progress >= 0.0:
		_pose_hurt(pose, hurt_progress)
	elif climb_progress >= 0.0:
		_pose_climb(pose, climb_progress)
	elif vault_progress >= 0.0:
		_pose_vault(pose, vault_progress)
	elif wall_climbing:
		_pose_wall(pose)
	elif hanging:
		_pose_hang(pose)
	elif roll_progress >= 0.0:
		_pose_roll(pose, roll_progress)
	elif recover_progress >= 0.0:
		_pose_recover(pose, recover_progress)
	elif airborne:
		_pose_air(pose)
	else:
		_pose_ground(pose, delta)
	if attack_kind >= 0 and attack_phase >= 0.0 and dead_progress < 0.0 and hurt_progress < 0.0:
		_pose_attack(pose, attack_kind, attack_phase)
	_apply(pose, delta)


## Réception d'une chute : `strength` de 0 (petit saut) à 1 (chute lourde).
func land_impact(strength: float) -> void:
	_land_kick = maxf(_land_kick, clampf(strength, 0.0, 1.0))


## Position du Croc (repère du torse), pour les tests et les effets.
func sword_transform() -> Transform3D:
	return _sword.transform


# --- Poses -----------------------------------------------------------------

func _pose_ground(p: Pose, delta: float) -> void:
	var r := clampf(move_ratio, 0.0, 1.0)
	# Freinage ou dérapage : la foulée se fige, pied avant planté.
	var brake := clampf(-drive, 0.0, 1.0)
	var push := clampf(drive, 0.0, 1.0)
	_phase += delta * RUN_PHASE_RATE * (0.35 + 0.65 * r) * minf(r * 4.0, 1.0) * (1.0 - 0.75 * brake)
	_play_steps(r)
	var s := sin(_phase)
	var c := cos(_phase)
	# Foulée : déjà ample à la marche (environ 1/3 de la vitesse de course),
	# plus longue en courant ; genou peu levé à la marche.
	var gait := minf(r * 4.0, 1.0)
	var swing := (0.45 + 0.35 * r) * gait * (1.0 - 0.8 * brake)
	var lift := lerpf(1.0, 1.8, r)
	var idle := 1.0 - r
	# Pivot du demi-tour : le corps s'abaisse un peu pendant la rotation.
	var pivot := clampf(absf(turn_rate) / 15.0, 0.0, 1.0)
	# Garde au repos : pied gauche en avant, genoux souples, tête inclinée.
	var dip := 0.04 * idle + 0.14 * _land_kick + 0.1 * brake + 0.06 * pivot
	var bend := _knee_bend(dip)
	p.hips_y = HIP_HEIGHT - dip + absf(s) * 0.05 * r
	p.thigh = Vector2(s * swing + 0.2 * idle + bend, -s * swing - 0.14 * idle + bend)
	p.knee = Vector2(-maxf(-c, 0.0) * swing * lift - 0.2 * idle - 2.0 * bend, -maxf(c, 0.0) * swing * lift - 0.06 * idle - 2.0 * bend)
	p.spread = Vector2(-0.05, 0.05) * idle
	var breath := sin(_time * 1.6) * 0.015
	# Dérapage : jambe avant tendue devant, jambe arrière fléchie.
	p.thigh += Vector2(0.45, -0.25) * brake
	p.knee += Vector2(-0.05, -0.55) * brake
	p.lean = -0.06 * idle - 0.22 * r + breath - 0.2 * _land_kick + 0.38 * brake - 0.15 * push
	p.side = s * 0.05 * r
	p.twist = -s * 0.18 * r + 0.15 * idle
	p.head = Vector2(-0.18 * idle + 0.12 * r + 0.15 * _land_kick, -0.1 * idle)
	# Bras gauche balancé à l'opposé de la jambe gauche ; le Croc tenu bas
	# devant au repos, traîné en arrière en courant.
	p.left = Vector3(-0.27, 0.06 + 0.08 * r, -0.06 + 0.3 * s * r)
	p.right = Vector3(0.27, 0.1 + 0.04 * r, -0.2 * idle + (0.12 - 0.12 * s) * r)
	# En courant, la lame traîne derrière, pointe vers le sol.
	p.sword_tilt = lerpf(SWORD_TILT, -0.7, r)
	# Bras gauche écarté pour l'équilibre pendant le dérapage.
	p.left = p.left.lerp(Vector3(-0.4, 0.32, -0.22), brake)
	p.coat = 0.1 * r
	p.coat_swing = 0.6 * brake - 0.3 * push
	p.rate = 14.0


func _pose_air(p: Pose) -> void:
	var rise := clampf(vertical_speed / 8.0, -1.0, 1.0)
	var up := maxf(rise, 0.0)
	var down := maxf(-rise, 0.0)
	# Montée : genou gauche haut ; chute : jambes tendues vers le sol, bras
	# écartés, manteau soulevé.
	p.thigh = Vector2(0.25 + 0.85 * up + 0.2 * down, -0.1 - 0.1 * up + 0.15 * down)
	p.knee = Vector2(-0.4 - 1.1 * up - 0.2 * down, -0.3 - 0.4 * up - 0.25 * down)
	p.spread = Vector2(-0.08, 0.08) * down
	p.lean = -0.12 * up + 0.08 * down
	p.head = Vector2(0.15 * up - 0.25 * down, 0.0)
	p.left = Vector3(-0.34, 0.25 + 0.2 * down, -0.12)
	p.right = Vector3(0.34, 0.18 + 0.15 * down, 0.02)
	p.sword_tilt = -0.2
	p.coat = 0.2 + 0.7 * down
	p.rate = 10.0


func _pose_hang(p: Pose) -> void:
	var sway := sin(_time * 2.2)
	p.body_pos = Vector3(0.0, 0.06, -0.1)
	p.thigh = Vector2(0.28 + 0.05 * sway, 0.08 - 0.05 * sway)
	p.knee = Vector2(-0.65, -0.35)
	p.lean = -0.05
	p.head = Vector2(0.35, 0.0)
	var hands := _ledge_hands(p)
	p.left = hands[0]
	p.right = hands[1]
	p.pole = HANG_POLE
	p.sheath = 1.0
	p.coat = 0.05
	p.rate = 18.0


func _pose_climb(p: Pose, t: float) -> void:
	p.hips_y = _keys(CLIMB_TIMES, CLIMB_HIPS, t)
	p.lean = _keys(CLIMB_TIMES, CLIMB_LEAN, t)
	p.thigh = Vector2(_keys(CLIMB_TIMES, CLIMB_THIGH_L, t), _keys(CLIMB_TIMES, CLIMB_THIGH_R, t))
	p.knee = Vector2(_keys(CLIMB_TIMES, CLIMB_KNEE_L, t), _keys(CLIMB_TIMES, CLIMB_KNEE_R, t))
	p.body_pos = Vector3(0.0, 0.0, _keys(CLIMB_TIMES, CLIMB_BODY_Z, t))
	p.head = Vector2(_keys(CLIMB_TIMES, CLIMB_HEAD, t), 0.0)
	# Mains sur le rebord pendant la traction, puis sur le genou avancé.
	var hands := _ledge_hands(p)
	var release := smoothstep(0.5, 0.75, t)
	p.left = hands[0].lerp(Vector3(-0.2, 0.0, -0.35), release)
	p.right = hands[1].lerp(Vector3(0.27, 0.1, -0.2), release)
	p.pole = HANG_POLE.lerp(ARM_POLE, release)
	p.sheath = 1.0 - smoothstep(0.85, 1.0, t)
	p.rate = 30.0


## Roulade avant : groupé, un tour complet autour du centre du corps.
func _pose_roll(p: Pose, t: float) -> void:
	var tuck := 1.0 if roll_tucked else smoothstep(0.0, 0.15, t) * (1.0 - smoothstep(0.82, 1.0, t))
	p.direct_pitch = true
	p.pitch = -TAU * smoothstep(0.08, 0.88, t)
	p.pivot_y = 0.45
	p.hips_y = lerpf(HIP_HEIGHT, 0.5, tuck)
	p.thigh = Vector2(1.9, 1.75) * tuck
	p.knee = Vector2(-2.3, -2.2) * tuck
	p.lean = -0.9 * tuck
	p.head = Vector2(-0.5 * tuck, 0.0)
	p.left = Vector3(-0.27, 0.06, -0.05).lerp(Vector3(-0.15, 0.15, -0.35), tuck)
	p.right = Vector3(0.27, 0.1, -0.15).lerp(Vector3(0.18, 0.2, -0.3), tuck)
	p.sword_tilt = -1.2
	p.coat = 0.6 * tuck
	p.rate = 30.0


func _pose_vault(p: Pose, t: float) -> void:
	p.hips_y = _pairs(VAULT_HIPS, t)
	p.thigh = Vector2(_pairs(VAULT_THIGH_L, t), _pairs(VAULT_THIGH_R, t))
	p.knee = Vector2(_pairs(VAULT_KNEE_L, t), _pairs(VAULT_KNEE_R, t))
	p.lean = _pairs(VAULT_LEAN, t)
	p.head = Vector2(-0.5 * p.lean, 0.0)
	var rest_left := Vector3(-0.27, 0.06, -0.05)
	var rest_right := Vector3(0.27, 0.1, -0.15)
	var left: Array[Vector3] = [rest_left, _mirror(VAULT_REACH), _mirror(VAULT_PUSH), _mirror(VAULT_PUSH), rest_left]
	var right: Array[Vector3] = [rest_right, VAULT_REACH, VAULT_PUSH, VAULT_PUSH, rest_right]
	p.left = _hand_keys(left, t)
	p.right = _hand_keys(right, t)
	p.sheath = _pairs(VAULT_SHEATH, t)
	p.rate = 35.0


## Escalade d'un mur, face au mur : les mains se posent l'une au-dessus de
## l'autre ; jambes bien pliées, genoux écartés, une jambe remonte chercher
## une prise pendant que l'autre pousse, pieds contre la paroi. À l'arrêt, le
## héros reste agrippé (léger balancement).
func _pose_wall(p: Pose) -> void:
	var phase := wall_travel / WALL_STRIDE * TAU
	var s := sin(phase)
	var c := cos(phase)
	# Bassin écarté de la paroi pour que les genoux pliés y tiennent, buste
	# penché vers le mur.
	p.body_pos = Vector3(0.0, 0.0, 0.1)
	p.lean = -0.15
	p.hips_y = HIP_HEIGHT - 0.05
	# Cuisses de 0,5 à 1,2 rad vers le mur ; tibia presque vertical (genou
	# replié d'autant), pied sous le genou contre la paroi.
	p.thigh = Vector2(0.85 + 0.35 * s, 0.85 - 0.35 * s)
	p.knee = Vector2(-p.thigh.x - 0.25 - 0.15 * maxf(c, 0.0), -p.thigh.y - 0.25 - 0.15 * maxf(-c, 0.0))
	p.spread = Vector2(-0.18, 0.18)
	p.head = Vector2(0.35, 0.0)
	# Mains sur la face du mur (repère du modèle), jamais au-dessus du rebord.
	var wall_z := ledge.z
	var reach := 1.75 + 0.06 * sin(_time * 1.5)
	var left := Vector3(-0.2, minf(reach + 0.22 * s + 0.08 * maxf(c, 0.0), ledge.y), wall_z)
	var right := Vector3(0.2, minf(reach - 0.22 * s + 0.08 * maxf(-c, 0.0), ledge.y), wall_z)
	var to_torso := _torso_transform(p).affine_inverse()
	p.left = to_torso * left
	p.right = to_torso * right
	p.pole = HANG_POLE
	p.sheath = 1.0
	p.coat = 0.05
	p.rate = 18.0


func _pose_recover(p: Pose, t: float) -> void:
	p.hips_y = _keys(RECOVER_TIMES, RECOVER_HIPS, t)
	p.thigh = Vector2(_keys(RECOVER_TIMES, RECOVER_THIGH_L, t), _keys(RECOVER_TIMES, RECOVER_THIGH_R, t))
	p.knee = Vector2(_keys(RECOVER_TIMES, RECOVER_KNEE_L, t), _keys(RECOVER_TIMES, RECOVER_KNEE_R, t))
	p.lean = _keys(RECOVER_TIMES, RECOVER_LEAN, t)
	p.head = Vector2(-0.3 + 0.3 * t, 0.0)
	# Main gauche posée au sol, Croc planté devant.
	var down := 1.0 - smoothstep(0.55, 1.0, t)
	p.left = Vector3(-0.27, 0.06, -0.05).lerp(Vector3(-0.22, -0.32, -0.4), down)
	p.right = Vector3(0.27, 0.1, -0.15).lerp(Vector3(0.28, 0.0, -0.35), down)
	p.coat = 0.3 * down
	p.rate = 22.0


## Attaque, par-dessus la pose de base (au sol ou en l'air) : bras droit,
## Croc et buste suivent les images clés `ATTACK_*` ; au sol, fente (pied
## gauche devant) ; vers le bas, jambes repliées.
func _pose_attack(p: Pose, kind: int, phase: float) -> void:
	var i := clampi(floori(phase), 0, 2)
	var u := clampf(phase - float(i), 0.0, 1.0)
	# Préparation et retour adoucis ; coup qui part vite et freine.
	var w := 1.0 - (1.0 - u) * (1.0 - u) if i == 1 else smoothstep(0.0, 1.0, u)
	var hands: Array = ATTACK_HAND[kind]
	var tilts: Array = ATTACK_TILT[kind]
	var leans: Array = ATTACK_LEAN[kind]
	var twists: Array = ATTACK_TWIST[kind]
	p.right = (hands[i] as Vector3).lerp(hands[i + 1], w)
	p.sword_tilt = lerpf(tilts[i], tilts[i + 1], w)
	p.lean += lerpf(leans[i], leans[i + 1], w)
	p.twist = lerpf(twists[i], twists[i + 1], w)
	p.sheath = 0.0
	# Bras gauche écarté pour l'équilibre, plus haut au moment du coup.
	var strike := 1.0 - absf(phase - 1.6) / 1.6
	p.left = Vector3(-0.36, 0.18 + 0.18 * strike, -0.12 + 0.2 * strike)
	var settle := clampf(phase, 0.0, 1.0) * (1.0 - clampf(phase - 2.0, 0.0, 1.0))
	if kind == 5:
		# Parade : main gauche sur le dos de la lame, genoux fléchis.
		p.left = Vector3(-0.08, 0.4, -0.36).lerp(Vector3(-0.27, 0.06, -0.05), 1.0 - settle)
		var dip := 0.06 * settle
		var bend := _knee_bend(dip)
		p.hips_y = HIP_HEIGHT - dip
		p.thigh = Vector2(0.25 * settle + bend, -0.2 * settle + bend)
		p.knee = Vector2(-0.3 * settle - 2.0 * bend, -0.2 * settle - 2.0 * bend)
	elif kind == 8:
		# Psaume : main gauche levée, paume vers le ciel ; debout, tête levée.
		p.left = Vector3(-0.3, 0.06, -0.05).lerp(Vector3(-0.3, 0.75, -0.25), settle)
		p.head = Vector2(-0.35 * settle, 0.0)
	if kind <= 2 or kind == 6 or kind == 7:
		# Fente : jambe gauche devant, droite derrière, bassin abaissé.
		var lunge := clampf(phase, 0.0, 1.0) * (1.0 - clampf(phase - 2.0, 0.0, 1.0))
		var deep := 1.4 if kind == 2 or kind == 7 else 1.0
		var dip := 0.08 * lunge * deep
		var bend := _knee_bend(dip)
		p.hips_y = HIP_HEIGHT - dip
		p.thigh = Vector2(0.45 * lunge * deep + bend, -0.35 * lunge * deep + bend)
		p.knee = Vector2(-0.35 * lunge - 2.0 * bend, -0.2 * lunge - 2.0 * bend)
		p.head = Vector2(0.1 - 0.3 * p.lean, 0.0)
	elif kind == 4:
		p.thigh = Vector2(1.1, 0.9)
		p.knee = Vector2(-1.6, -1.4)
	p.rate = 40.0


## Coup reçu : rejeté en arrière, bras écartés, tête renversée.
func _pose_hurt(p: Pose, t: float) -> void:
	var k := 1.0 - smoothstep(0.4, 1.0, t)
	p.lean = 0.4 * k
	p.head = Vector2(-0.5 * k, 0.0)
	p.thigh = Vector2(0.35, -0.1) * k
	p.knee = Vector2(-0.5, -0.4) * k
	p.left = Vector3(-0.42, 0.3, 0.15)
	p.right = Vector3(0.42, 0.25, 0.1)
	p.sword_tilt = 0.3
	p.coat = 0.4 * k
	p.coat_swing = -0.5 * k
	p.rate = 28.0


## Mort : tombe à genoux (0,5 s), puis s'effondre vers l'avant.
func _pose_dead(p: Pose, t: float) -> void:
	var kneel := smoothstep(0.0, 0.45, t)
	var slump := smoothstep(0.45, 1.1, t)
	p.hips_y = lerpf(HIP_HEIGHT, 0.5, kneel)
	p.thigh = Vector2(1.45, 0.1) * kneel
	p.knee = Vector2(-1.45, -1.55) * kneel
	p.lean = -0.25 * kneel - 0.95 * slump
	p.head = Vector2(-0.4 * kneel - 0.4 * slump, 0.0)
	p.left = Vector3(-0.3, 0.06, -0.05).lerp(Vector3(-0.22, -0.2, -0.45), slump)
	p.right = Vector3(0.3, 0.06, -0.05).lerp(Vector3(0.28, -0.25, -0.4), slump)
	p.sword_tilt = 0.4
	p.coat = 0.3 * kneel
	p.rate = 10.0


## Mains sur le rebord (`ledge`, repère du modèle), ramenées dans le repère
## du torse de la pose `p`.
func _ledge_hands(p: Pose) -> Array[Vector3]:
	var to_torso := _torso_transform(p).affine_inverse()
	return [to_torso * (ledge + Vector3(-0.2, 0.0, -0.03)), to_torso * (ledge + Vector3(0.2, 0.0, -0.03))]


# --- Application -----------------------------------------------------------

func _apply(p: Pose, delta: float) -> void:
	var w := 1.0 - exp(-p.rate * delta)
	if p.direct_pitch:
		_pitch = p.pitch
	else:
		_pitch = lerp_angle(_pitch, p.pitch, w)
	var center := Vector3(0.0, p.pivot_y, 0.0)
	_body.rotation = Vector3(_pitch, 0.0, 0.0)
	var body_target := p.body_pos + center - Basis(Vector3.RIGHT, _pitch) * center
	_body.position = body_target if p.direct_pitch else _body.position.lerp(body_target, w)
	_hips.position.y = lerpf(_hips.position.y, p.hips_y, w)
	_leg_l.rotation.x = lerp_angle(_leg_l.rotation.x, p.thigh.x, w)
	_leg_r.rotation.x = lerp_angle(_leg_r.rotation.x, p.thigh.y, w)
	_leg_l.rotation.z = lerp_angle(_leg_l.rotation.z, p.spread.x, w)
	_leg_r.rotation.z = lerp_angle(_leg_r.rotation.z, p.spread.y, w)
	_knee_l.rotation.x = lerp_angle(_knee_l.rotation.x, p.knee.x, w)
	_knee_r.rotation.x = lerp_angle(_knee_r.rotation.x, p.knee.y, w)
	_level_feet()
	# Demi-tour : la tête devance les épaules, qui devancent le bassin.
	var lead := clampf(turn_rate * 0.03, -0.45, 0.45)
	_torso.rotation = _torso.rotation.lerp(Vector3(p.lean, p.twist + 0.5 * lead, p.side), w)
	_head.rotation.x = lerp_angle(_head.rotation.x, p.head.x, w)
	_head.rotation.y = lerp_angle(_head.rotation.y, p.head.y + lead, w)

	var arms := _solve_arms(p.left, p.right, p.pole)
	var arm_w := 1.0 - exp(-maxf(p.rate, 20.0) * delta)
	for i in _arm_joints.size():
		_arm_joints[i].quaternion = _arm_joints[i].quaternion.slerp(arms[i], arm_w)

	# Pans du manteau : ceux de devant suivent les cuisses vers l'avant, ceux
	# de derrière vers l'arrière, ceux des flancs à mi-chemin ; ils se
	# soulèvent en chute.
	var thighs := [_leg_l.rotation.x, _leg_r.rotation.x]
	for i in _flaps.size():
		var thigh: float = thighs[i % 2]
		var goal: float
		if i < 2:
			goal = maxf(thigh, 0.0) * 0.9 + 0.6 * p.coat + 0.04
		elif i < 4:
			goal = minf(thigh, 0.0) * 0.9 - 0.8 * p.coat - 0.06 - 0.12 * move_ratio
		else:
			goal = thigh * 0.55 - 0.35 * p.coat - 0.1 * move_ratio
		goal += p.coat_swing
		_flaps[i].rotation.x = lerp_angle(_flaps[i].rotation.x, goal, 1.0 - exp(-8.0 * delta))

	# Croc : dans la main droite, ou porté sur le côté (rangé par le joueur,
	# ou quand les mains servent).
	# Une attaque sort le Croc d'un geste vif.
	var sheath_time := 0.06 if attack_kind >= 0 else SHEATH_TIME
	_sheath = move_toward(_sheath, maxf(p.sheath, 0.0 if armed else 1.0), delta / sheath_time)
	_sword_tilt = lerpf(_sword_tilt, p.sword_tilt, w)
	var shoulder := _arm_joints[2]
	var elbow := _arm_joints[3]
	var in_hand := shoulder.transform * elbow.transform * Transform3D(Basis(Vector3.RIGHT, _sword_tilt), Vector3(0.0, -FOREARM_LENGTH - 0.04, 0.0))
	_sword.transform = in_hand.interpolate_with(sword_side, smoothstep(0.0, 1.0, _sheath))


## Repère du torse (dans celui du modèle) pour la pose `p`.
func _torso_transform(p: Pose) -> Transform3D:
	var center := Vector3(0.0, p.pivot_y, 0.0)
	var body_basis := Basis(Vector3.RIGHT, p.pitch)
	var body := Transform3D(body_basis, p.body_pos + center - body_basis * center)
	return body * Transform3D(Basis.IDENTITY, Vector3(0.0, p.hips_y, 0.0)) * Transform3D(Basis.from_euler(Vector3(p.lean, p.twist, p.side)), Vector3.ZERO)


## Bruit de pas à chaque pied posé (deux par cycle).
func _play_steps(ratio: float) -> void:
	var step := floori(_phase / PI)
	if step == _last_step:
		return
	_last_step = step
	if ratio < 0.3 or not is_inside_tree():
		return
	Sfx.play_at(&"step", global_position, -14.0, 0.12)


# --- Outils repris de SoldierModel ------------------------------------------

## Angle de flexion des cuisses (genoux à deux fois cet angle) qui abaisse le
## bassin de `dip` sans décoller les pieds du sol.
static func _knee_bend(dip: float) -> float:
	return acos(clampf((THIGH_LENGTH + SHIN_LENGTH - dip) / (THIGH_LENGTH + SHIN_LENGTH), -1.0, 1.0))


## Valeur interpolée (avec adoucissement) d'une piste d'images clés donnée
## par paires (instant, valeur) — `SoldierModel.sample_keys` de *Commando*.
static func _pairs(keys: Array[float], t: float) -> float:
	var count := keys.size() / 2
	if t <= keys[0]:
		return keys[1]
	for i in range(1, count):
		if t <= keys[i * 2]:
			var from_t := keys[(i - 1) * 2]
			var weight := smoothstep(0.0, 1.0, (t - from_t) / (keys[i * 2] - from_t))
			return lerpf(keys[(i - 1) * 2 + 1], keys[i * 2 + 1], weight)
	return keys[count * 2 - 1]


## Position d'une main aux instants `VAULT_HAND_TIMES`.
static func _hand_keys(points: Array[Vector3], t: float) -> Vector3:
	for i in range(1, VAULT_HAND_TIMES.size()):
		if t <= VAULT_HAND_TIMES[i]:
			var from_t := VAULT_HAND_TIMES[i - 1]
			var weight := smoothstep(0.0, 1.0, (t - from_t) / (VAULT_HAND_TIMES[i] - from_t))
			return points[i - 1].lerp(points[i], weight)
	return points[points.size() - 1]


static func _mirror(hand: Vector3) -> Vector3:
	return Vector3(-hand.x, hand.y, hand.z)


## Valeur adoucie d'une piste `values` aux instants `times` (0..1).
static func _keys(times: Array[float], values: Array[float], t: float) -> float:
	if t <= times[0]:
		return values[0]
	for i in range(1, times.size()):
		if t <= times[i]:
			var weight := smoothstep(0.0, 1.0, (t - times[i - 1]) / (times[i] - times[i - 1]))
			return lerpf(values[i - 1], values[i], weight)
	return values[values.size() - 1]


## IK des pieds : la cheville garde la semelle parallèle au bassin.
func _level_feet() -> void:
	_ankle_l.rotation.x = clampf(-(_leg_l.rotation.x + _knee_l.rotation.x), ANKLE_MIN, ANKLE_MAX)
	_ankle_r.rotation.x = clampf(-(_leg_r.rotation.x + _knee_r.rotation.x), ANKLE_MIN, ANKLE_MAX)


func _shoulder_position(side: float) -> Vector3:
	return Vector3(0.23 * side, 0.5, 0.0)


## Rotations [épaule gauche, coude gauche, épaule droite, coude droit] qui
## amènent les mains aux positions données (repère du torse). IK à deux os.
func _solve_arms(left_hand: Vector3, right_hand: Vector3, pole_hint: Vector3 = ARM_POLE) -> Array[Quaternion]:
	var pose: Array[Quaternion] = []
	for side: float in [-1.0, 1.0]:
		var shoulder := _shoulder_position(side)
		var to_hand := (left_hand if side < 0.0 else right_hand) - shoulder
		var reach := clampf(to_hand.length(), 0.05, UPPER_ARM_LENGTH + FOREARM_LENGTH - 0.01)
		var dir := to_hand.normalized() if to_hand.length_squared() > 0.0001 else Vector3.DOWN
		var hand := shoulder + dir * reach
		var along := (UPPER_ARM_LENGTH * UPPER_ARM_LENGTH - FOREARM_LENGTH * FOREARM_LENGTH + reach * reach) / (2.0 * reach)
		var height := sqrt(maxf(UPPER_ARM_LENGTH * UPPER_ARM_LENGTH - along * along, 0.0))
		var pole := Vector3(pole_hint.x * side, pole_hint.y, pole_hint.z)
		pole = pole - dir * pole.dot(dir)
		pole = pole.normalized() if pole.length_squared() > 0.0001 else Vector3.BACK
		var elbow := shoulder + dir * along + pole * height
		var upper := _basis_pointing_down(elbow - shoulder)
		var lower := _basis_pointing_down(hand - elbow)
		pose.append(upper.get_rotation_quaternion())
		pose.append((upper.inverse() * lower).get_rotation_quaternion())
	return pose


## Base orthonormée dont l'axe -Y suit `direction`.
static func _basis_pointing_down(direction: Vector3) -> Basis:
	var y := -direction.normalized()
	var x := y.cross(Vector3.BACK)
	if x.length_squared() < 0.0001:
		x = Vector3.RIGHT
	x = x.normalized()
	return Basis(x, y, x.cross(y))


# --- Construction ----------------------------------------------------------

func _build_legs() -> void:
	for side: float in [-1.0, 1.0]:
		var leg := _pivot(_hips, Vector3(0.11 * side, 0.0, 0.0), "LegL" if side < 0.0 else "LegR")
		_box(leg, Vector3(0.16, THIGH_LENGTH, 0.18), Vector3(0.0, -0.22, 0.0), _m_leather)
		# Sangles de cuir autour de la cuisse.
		for i in 2:
			_box(leg, Vector3(0.17, 0.03, 0.19), Vector3(0.0, -0.12 - 0.16 * i, 0.0), _m_coat)
		var knee := _pivot(leg, Vector3(0.0, -THIGH_LENGTH, 0.0), "Knee")
		_box(knee, Vector3(0.14, SHIN_LENGTH, 0.16), Vector3(0.0, -0.2, 0.0), _m_bandage)
		# Bandes tachées de sang et genouillère de fer.
		_box(knee, Vector3(0.145, 0.035, 0.165), Vector3(0.0, -0.13, 0.0), _m_blood)
		_box(knee, Vector3(0.15, 0.12, 0.07), Vector3(0.0, -0.02, -0.085), _m_iron)
		var ankle := _pivot(knee, Vector3(0.0, -SHIN_LENGTH, 0.0), "Ankle")
		# Pied enveloppé de bandes, semelle de cuir.
		_box(ankle, Vector3(0.13, 0.12, 0.16), Vector3(0.0, 0.03, 0.0), _m_bandage)
		_box(ankle, Vector3(0.13, 0.06, 0.27), Vector3(0.0, -0.05, -0.05), _m_leather)
		if side < 0.0:
			_leg_l = leg
			_knee_l = knee
			_ankle_l = ankle
		else:
			_leg_r = leg
			_knee_r = knee
			_ankle_r = ankle


## Manteau en lambeaux : pans articulés aux hanches, aux bords déchiquetés.
## Devant et derrière (vus de face) et sur les flancs (vus de profil, la vue
## du jeu) ; chacun suit la cuisse de son côté.
func _build_coat() -> void:
	var lengths := [0.78, 0.7, 0.86, 0.8, 0.82, 0.76]
	for i in 6:
		var side := -1.0 if i % 2 == 0 else 1.0
		var at: Vector3
		var size: Vector3
		if i < 4:
			at = Vector3(0.1 * side, 0.06, -0.12 if i < 2 else 0.12)
			size = Vector3(0.21, 0.0, 0.025)
		else:
			at = Vector3(0.19 * side, 0.06, 0.02)
			size = Vector3(0.025, 0.0, 0.28)
		var flap := _pivot(_hips, at, "Flap%d" % i)
		var length: float = lengths[i]
		size.y = length
		_box(flap, size, Vector3(0.0, -length * 0.5, 0.0), _m_coat)
		# Lambeaux du bas, de longueurs inégales.
		for j in 3:
			var shred := 0.06 + 0.07 * float((i + j * 2) % 3)
			var offset := -0.07 + 0.07 * j
			var piece := Vector3(0.06, shred, 0.02) if i < 4 else Vector3(0.02, shred, 0.08)
			var piece_at := Vector3(offset, -length - shred * 0.5, 0.0) if i < 4 else Vector3(0.0, -length - shred * 0.5, offset * 1.3)
			_box(flap, piece, piece_at, _m_coat)
		_flaps.append(flap)


func _build_torso() -> void:
	_torso = _pivot(_hips, Vector3.ZERO, "Torso")
	# Bassin, ceinture et boucle de laiton.
	_box(_torso, Vector3(0.36, 0.16, 0.22), Vector3(0.0, 0.03, 0.0), _m_leather)
	_box(_torso, Vector3(0.38, 0.06, 0.24), Vector3(0.0, 0.1, 0.0), _m_coat)
	var buckle := _box(_torso, Vector3(0.06, 0.06, 0.02), Vector3(0.0, 0.1, -0.125), _m_brass)
	buckle.rotation.z = PI / 4.0
	# Buste sous le manteau, épaules couvertes d'un camail.
	_box(_torso, Vector3(0.36, 0.44, 0.22), Vector3(0.0, 0.33, 0.0), _m_coat)
	_box(_torso, Vector3(0.5, 0.12, 0.3), Vector3(0.0, 0.5, 0.0), _m_coat)
	_box(_torso, Vector3(0.42, 0.1, 0.27), Vector3(0.0, 0.42, 0.0), _m_coat)
	# Capuche rabattue dans le dos.
	var hood := _sphere(_torso, 0.15, Vector3(0.0, 0.56, 0.13), _m_coat)
	hood.scale = Vector3(1.1, 0.7, 0.8)
	# Chaîne en bandoulière, de l'épaule gauche à la hanche droite.
	_chain(_torso, Vector3(-0.2, 0.55, -0.12), Vector3(0.18, 0.08, -0.12), 9)
	_chain(_torso, Vector3(-0.2, 0.55, 0.12), Vector3(0.18, 0.08, 0.12), 9)
	# Cadenas de laiton sur le cœur, rivé à la chaîne.
	var lock := _box(_torso, Vector3(0.07, 0.07, 0.03), Vector3(0.0, 0.33, -0.14), _m_brass)
	lock.rotation.z = PI / 4.0
	_box(_torso, Vector3(0.015, 0.015, 0.01), Vector3(0.0, 0.33, -0.158), _m_iron)


## Tête dans une cage de fer verrouillée : barreaux verticaux, deux cerclages,
## calotte, cadenas sur la face ; lueur des yeux à l'intérieur.
func _build_head() -> void:
	_head = _pivot(_torso, Vector3(0.0, 0.56, 0.0), "Head")
	_cylinder(_head, 0.055, 0.1, Vector3(0.0, 0.03, 0.0), _m_skin)
	var skull := _sphere(_head, 0.105, Vector3(0.0, 0.17, 0.0), _m_skin)
	skull.scale = Vector3(0.95, 1.12, 1.02)
	# Bandeau de lin sur la bouche.
	_box(_head, Vector3(0.2, 0.05, 0.2), Vector3(0.0, 0.11, -0.01), _m_bandage)
	for side: float in [-1.0, 1.0]:
		var eye := _sphere(_head, 0.016, Vector3(0.038 * side, 0.19, -0.095), _m_eye)
		eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bars := 12
	for i in bars:
		var angle := TAU * float(i) / bars
		var bar := _cylinder(_head, 0.008, 0.3, Vector3(sin(angle) * 0.14, 0.18, cos(angle) * 0.14), _m_iron)
		bar.rotation.x = 0.0
	for y: float in [0.06, 0.3]:
		var ring := TorusMesh.new()
		ring.inner_radius = 0.13
		ring.outer_radius = 0.152
		ring.rings = 24
		ring.ring_segments = 6
		_mesh(_head, ring, Vector3(0.0, y, 0.0), _m_iron)
	# Calotte bombée et anneau de suspension.
	var dome := SphereMesh.new()
	dome.radius = 0.145
	dome.height = 0.09
	dome.is_hemisphere = true
	dome.radial_segments = 12
	dome.rings = 4
	_mesh(_head, dome, Vector3(0.0, 0.32, 0.0), _m_iron)
	var hoop := TorusMesh.new()
	hoop.inner_radius = 0.025
	hoop.outer_radius = 0.037
	var top_ring := _mesh(_head, hoop, Vector3(0.0, 0.39, 0.0), _m_iron)
	top_ring.rotation.x = PI / 2.0
	# Cadenas sur la face de la cage.
	_box(_head, Vector3(0.06, 0.055, 0.025), Vector3(0.0, 0.03, -0.165), _m_brass)
	var shackle := TorusMesh.new()
	shackle.inner_radius = 0.016
	shackle.outer_radius = 0.024
	var loop := _mesh(_head, shackle, Vector3(0.0, 0.065, -0.165), _m_iron)
	loop.rotation.x = PI / 2.0


## Bras articulé : pivot d'épaule → bras → pivot de coude → avant-bras et main.
## Au repos (rotations nulles), le bras pend vers le bas.
func _build_arm(side: float) -> void:
	var shoulder := _pivot(_torso, _shoulder_position(side), "ShoulderL" if side < 0.0 else "ShoulderR")
	_sphere(shoulder, 0.08, Vector3.ZERO, _m_coat)
	_box(shoulder, Vector3(0.12, UPPER_ARM_LENGTH, 0.13), Vector3(0.0, -UPPER_ARM_LENGTH * 0.5, 0.0), _m_coat)
	# Spalière de fer à clous (épaule droite seulement : asymétrie).
	if side > 0.0:
		var plate := _box(shoulder, Vector3(0.16, 0.05, 0.17), Vector3(0.02, 0.05, 0.0), _m_iron)
		plate.rotation.z = -0.35
		for i in 3:
			var spike := CylinderMesh.new()
			spike.top_radius = 0.0
			spike.bottom_radius = 0.014
			spike.height = 0.07
			spike.radial_segments = 6
			var stud := _mesh(shoulder, spike, Vector3(0.0 + 0.05 * i, 0.1 - 0.015 * i, -0.04 + 0.04 * i), _m_iron)
			stud.rotation.z = -0.35
	var elbow := _pivot(shoulder, Vector3(0.0, -UPPER_ARM_LENGTH, 0.0), "Elbow")
	_sphere(elbow, 0.06, Vector3.ZERO, _m_coat)
	# Avant-bras bandé, bracelet de fer et anneau de chaîne rivé.
	_box(elbow, Vector3(0.09, FOREARM_LENGTH, 0.1), Vector3(0.0, -FOREARM_LENGTH * 0.5, 0.0), _m_bandage)
	_box(elbow, Vector3(0.105, 0.06, 0.115), Vector3(0.0, -FOREARM_LENGTH + 0.05, 0.0), _m_iron)
	_box(elbow, Vector3(0.092, 0.025, 0.102), Vector3(0.0, -0.1, 0.0), _m_blood)
	var link := TorusMesh.new()
	link.inner_radius = 0.022
	link.outer_radius = 0.034
	var ring := _mesh(elbow, link, Vector3(0.06 * side, -FOREARM_LENGTH + 0.05, 0.0), _m_iron)
	ring.rotation.z = PI / 2.0
	# Main.
	_box(elbow, Vector3(0.075, 0.09, 0.09), Vector3(0.0, -FOREARM_LENGTH - 0.045, 0.0), _m_skin)
	_arm_joints.append(shoulder)
	_arm_joints.append(elbow)


## Le Croc : poignée gainée de cuir, garde de laiton en losange, longue lame
## qui se recourbe en crochet de boucher. La lame suit l'axe -Y du pivot.
func _build_sword() -> void:
	_sword = _pivot(_torso, Vector3.ZERO, "Croc")
	# La géométrie est construite à l'échelle d'origine dans un nœud réduit
	# (`SWORD_SCALE`) : `_sword` reçoit chaque image une transformation sans
	# échelle (main ou côté), la poignée reste au même point.
	var shape := _pivot(_sword, Vector3.ZERO, "Shape")
	shape.scale = Vector3.ONE * SWORD_SCALE
	var grip := _cylinder(shape, 0.018, 0.2, Vector3(0.0, 0.04, 0.0), _m_leather)
	grip.rotation.x = 0.0
	_sphere(shape, 0.03, Vector3(0.0, 0.15, 0.0), _m_brass)
	var guard := _box(shape, Vector3(0.14, 0.03, 0.03), Vector3(0.0, -0.07, 0.0), _m_brass)
	guard.rotation.y = 0.0
	var diamond := _box(shape, Vector3(0.05, 0.05, 0.035), Vector3(0.0, -0.07, 0.0), _m_brass)
	diamond.rotation.z = PI / 4.0
	# Lame droite, puis courbe et pointe en crochet (vers l'avant, -Z).
	# Vue de profil, la caméra voit le plan YZ du modèle : la lame est large
	# en Z (plat visible) et fine en X.
	_box(shape, Vector3(0.014, 0.8, 0.085), Vector3(0.0, -0.49, 0.0), _m_blade)
	var segments := [[-0.92, -0.02, 0.4], [-1.02, -0.08, 0.9], [-1.08, -0.17, 1.4], [-1.07, -0.26, 1.9]]
	for seg: Array in segments:
		var piece := _box(shape, Vector3(0.014, 0.14, 0.075), Vector3(0.0, seg[0], seg[1]), _m_blade)
		piece.rotation.x = seg[2]
	# Rainure de sang le long de la lame.
	_box(shape, Vector3(0.016, 0.62, 0.016), Vector3(0.0, -0.46, 0.02), _m_blood)


## Chaîne de maillons alternés entre deux points (repère de `parent`).
func _chain(parent: Node3D, from: Vector3, to: Vector3, links: int) -> void:
	var link := TorusMesh.new()
	link.inner_radius = 0.018
	link.outer_radius = 0.03
	link.rings = 10
	link.ring_segments = 5
	var dir := (to - from).normalized()
	for i in links:
		var at := from.lerp(to, (float(i) + 0.5) / links)
		var m := _mesh(parent, link, at, _m_iron)
		# Anneau le long de la chaîne, un sur deux tourné d'un quart de tour.
		var basis := Basis.looking_at(dir, Vector3.FORWARD if absf(dir.dot(Vector3.UP)) > 0.99 else Vector3.UP)
		m.basis = (basis * Basis(Vector3.BACK, PI / 2.0 * (i % 2))).scaled_local(Vector3(1.0, 1.0, 1.3))


# --- Primitives (reprises de SoldierModel) ----------------------------------

func _mat(color: Color, roughness: float, metallic: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	# Marque les pixels où le héros est visible (pochoir = 1) : le contour du
	# rendu pixel-art ne suit que ces pixels, pas les parties cachées.
	material.stencil_mode = BaseMaterial3D.STENCIL_MODE_CUSTOM
	material.stencil_flags = BaseMaterial3D.STENCIL_FLAG_WRITE
	material.stencil_compare = BaseMaterial3D.STENCIL_COMPARE_ALWAYS
	material.stencil_reference = STENCIL_REF
	return material


func _pivot(parent: Node3D, at: Vector3, node_name: String) -> Node3D:
	var node := Node3D.new()
	node.name = node_name
	node.position = at
	parent.add_child(node)
	return node


func _mesh(parent: Node3D, mesh: Mesh, at: Vector3, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	instance.material_override = material
	instance.layers = render_layers
	parent.add_child(instance)
	return instance


func _box(parent: Node3D, size: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _mesh(parent, mesh, at, material)


func _sphere(parent: Node3D, radius: float, at: Vector3, material: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 16
	mesh.rings = 8
	return _mesh(parent, mesh, at, material)


func _cylinder(parent: Node3D, radius: float, height: float, at: Vector3, material: Material) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 10
	return _mesh(parent, mesh, at, material)
