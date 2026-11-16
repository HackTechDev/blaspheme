class_name PlayerStats
extends Resource
## Réglages de déplacement et de combat du héros (m, s, m/s, m/s²).

@export_group("Course")
## Allure par défaut : marche lourde ; la course se bascule (C).
@export var walk_speed: float = 1.9
@export var run_speed: float = 5.5
## Vitesse en profondeur, en part de la vitesse de l'allure : 1, aussi vite
## en profondeur que de côté (demande du porteur du projet).
@export var depth_speed_ratio: float = 1.0
## Accélération et freinage au sol, puis en l'air (environ 0,12 s pour
## atteindre la pleine vitesse, 0,14 s pour s'arrêter).
@export var ground_accel: float = 45.0
@export var ground_decel: float = 40.0
## Freinage d'un demi-tour en pleine course (dérapage d'environ 0,25 s).
@export var turn_decel: float = 45.0
@export var air_accel: float = 22.0
@export var air_decel: float = 12.0

@export_group("Saut")
## Hauteur atteinte (pieds) en gardant le bouton enfoncé : un petit bond,
## le héros est lourdement vêtu et armé.
@export var jump_height: float = 0.95
## Gravité à la montée et à la descente (plus forte : chute plus franche).
@export var gravity: float = 30.0
@export var fall_gravity: float = 42.0
@export var max_fall_speed: float = 20.0
## Vitesse de montée plafonnée quand on relâche le saut (saut court).
@export var jump_cut_speed: float = 1.8
## Délai après avoir quitté un bord pendant lequel on peut encore sauter.
@export var coyote_time: float = 0.1
## Un saut demandé juste avant de toucher le sol part à la réception.
@export var jump_buffer: float = 0.12
## Vitesse de chute au-delà de laquelle la réception est lourde.
@export var hard_landing_speed: float = 17.0
## Durée de la récupération après une réception lourde.
@export var recovery_time: float = 0.45
## Durée pendant laquelle une plateforme traversante est ignorée pour descendre.
@export var drop_through_time: float = 0.25

@export_group("Rebords")
## Vitesse de montée maximale pour s'agripper (proche du sommet du saut).
@export var grab_max_rise: float = 2.0
## Durée pour se hisser sur un rebord (et pour s'y laisser pendre).
@export var climb_time: float = 0.45
## Délai avant de pouvoir se rattraper après avoir lâché un rebord.
@export var regrab_delay: float = 0.35

@export_group("Obstacles et murs")
## Hauteurs (au-dessus des pieds) d'un obstacle à enjamber avec haut.
@export var vault_min_height: float = 0.35
@export var vault_max_height: float = 1.5
## Durée de l'enjambement d'un obstacle de 1,2 m (plus court s'il est bas).
@export var vault_time: float = 0.55
## Vitesses de montée et de descente le long d'un mur.
@export var wall_climb_speed: float = 2.2
@export var wall_descend_speed: float = 2.8
## Hauteur maximale d'un mur escaladable (dessus au-dessus des pieds).
@export var wall_climb_max_height: float = 5.5

@export_group("Roulade")
@export var roll_speed: float = 7.5
@export var roll_time: float = 0.5
## Fenêtre d'invulnérabilité, en secondes depuis le début de la roulade.
@export var roll_iframes_start: float = 0.04
@export var roll_iframes_end: float = 0.36
## Délai entre deux roulades.
@export var roll_cooldown: float = 0.15

@export_group("Combat")
@export var max_health: float = 100.0
## Enchaînement au sol (3 coups) : vif, vif, puis lourd.
@export var combo: Array[AttackData] = [
	AttackData.make(0.1, 0.1, 0.24, 10.0, 1.45, 1.6, 2.5),
	AttackData.make(0.09, 0.1, 0.26, 10.0, 1.45, 1.6, 2.5),
	AttackData.make(0.2, 0.12, 0.42, 20.0, 1.65, 2.6, 5.0, true),
]
## Délai après la fin d'un coup pendant lequel une nouvelle attaque continue
## l'enchaînement.
@export var combo_window: float = 0.22
## Attaque en l'air (une par saut) et attaque vers le bas (bas + attaque en
## l'air) ; celle-ci fait rebondir le héros quand elle touche.
@export var air_attack: AttackData = AttackData.make(0.08, 0.14, 0.22, 10.0, 1.4, 0.0, 2.0).with_zone(0.0, 1.4, 0.1, 1.8)
@export var down_attack: AttackData = AttackData.make(0.08, 0.3, 0.15, 12.0, 0.6, 0.0, 1.0).with_zone(-0.6, 0.6, -0.9, 0.5)
## Vitesse de rebond (m/s) après une attaque vers le bas qui touche.
@export var pogo_speed: float = 6.5
## Coup reçu : recul (m/s), durée sans contrôle, puis invulnérabilité
## (depuis le coup).
@export var hurt_knockback: float = 4.5
@export var hurt_lift: float = 3.0
@export var hurt_time: float = 0.35
@export var hurt_invulnerability: float = 1.0
## Temps entre la mort et la réapparition (effondrement puis fondu).
@export var death_time: float = 1.6

@export_group("Parade")
## Fenêtre de parade (depuis l'appui) ; parade manquée : le héros reste en
## garde jusqu'à `parry_time` (moment de faiblesse).
@export var parry_window: float = 0.2
@export var parry_time: float = 0.45
## Après une parade réussie : garde tenue encore ce temps, et une attaque
## pendant `counter_window` lance le contre.
@export var parry_riposte: float = 0.25
@export var counter_window: float = 0.6
## Contre : vif et lourd ; un ennemi qu'il ne tue pas est étourdi.
@export var counter_attack: AttackData = AttackData.make(0.06, 0.12, 0.35, 30.0, 1.8, 3.0, 4.0, true)
## Exécution d'un ennemi étourdi à cette distance devant le héros : Croc
## levé (préparation), planté (coup), retour.
@export var execution_reach: float = 1.7
@export var execution_attack: AttackData = AttackData.make(0.7, 0.1, 0.55, 0.0, 1.7, 0.0, 0.0, true)

@export_group("Extase")
@export var max_extase: float = 100.0
## Extase gagnée par coup qui porte, par parade réussie, par exécution.
@export var extase_per_hit: float = 4.0
@export var extase_per_parry: float = 15.0
@export var extase_per_execution: float = 25.0
## Psaume du Glas : coût, puis onde tout autour du héros (lourde, repousse).
@export var psalm_cost: float = 50.0
@export var psalm: AttackData = AttackData.make(0.5, 0.15, 0.5, 35.0, 3.5, 0.0, 6.0, true).with_zone(-3.5, 3.5, -0.3, 2.6).with_depth(3.0)


## Vitesse verticale de départ pour atteindre `jump_height`.
func jump_velocity() -> float:
	return sqrt(2.0 * gravity * jump_height)
