class_name Cloister
extends GothicRoom
## Le cloître, derrière le chœur de la chapelle : galerie basse éclairée par
## la lune. Un Pénitent garde l'estrade du milieu, un Desservant la tribune.
##
## De gauche à droite : porte de la chapelle, estrade à enjamber, poutre
## suspendue, tribune au fond (à enjamber).

const BLOCKS: Array[Rect2] = [
	Rect2(-4.0, -4.0, 42.0, 4.0),   # sol (dessus à 0)
	Rect2(-4.0, 2.6, 4.0, 9.4),     # mur gauche, au-dessus de la porte
	Rect2(-4.0, 0.0, 1.0, 2.6),     # fond de la porte
	Rect2(34.0, 0.0, 4.0, 12.0),    # mur droit
	Rect2(-4.0, 10.0, 42.0, 2.0),   # voûte
	Rect2(11.0, 0.0, 6.0, 1.0),     # estrade
	Rect2(26.0, 0.0, 8.0, 1.2),     # tribune
]
const PLATFORMS: Array[Rect2] = [
	Rect2(19.0, 1.95, 4.5, 0.25),
]
const WINDOWS: Array[Vector2] = [
	Vector2(3.5, 2.6), Vector2(10.5, 2.6), Vector2(17.5, 2.6), Vector2(24.5, 2.6), Vector2(31.0, 2.6),
]


func _ready() -> void:
	bounds = Rect2(0.0, -2.0, 34.0, 12.0)
	build_environment(17.0)
	for rect in BLOCKS:
		add_block(rect)
	for rect in PLATFORMS:
		add_platform(rect, 10.0)
	build_back_wall(Rect2(-4.0, -4.0, 42.0, 16.0), WINDOWS)
	add_columns([0.0, 7.0, 14.0, 21.0, 28.0], 0.0, 10.0, [0.4, 8.6])
	add_candles([Vector2(5.5, 0.0), Vector2(15.8, 1.0), Vector2(32.0, 1.2)])
	add_braziers([Vector2(21.0, 0.0)])
	add_hanging_chains(8, 2.0, 10.0, 5.0, 8.0)
	finish_chains()
	add_flame_light(Vector3(-1.8, 1.8, -1.5), CANDLE_LIGHT, 2.2, 4.5)
	enemies_layout = [
		[PENITENT, Vector3(14.0, 1.0, 0.0)],
		[DESSERVANT, Vector3(30.0, 1.2, 0.0)],
	]
	add_passage(Passage.door(&"west", Vector3(1.0, 0.05, 0.0), 1.0, Rect2(-4.0, -0.5, 3.2, 3.5), &"chapel", &"choir"))
