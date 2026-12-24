class_name PixelRenderer
extends CanvasLayer
## Rendu pixel-art (essai de direction artistique) : la scène 3D est rendue
## dans une petite image (`SubViewport`, de 540 à 90 pixels de haut), puis
## agrandie sans lissage à l'écran. Un shader ramène les couleurs à une
## palette réduite (avec un léger tramage) et trace un contour sombre d'un
## pixel autour du héros, là où il est visible (masque tiré du tampon de
## pochoir : ses parties cachées par le décor n'ont pas de contour).
##
## La caméra du rendu réduit copie chaque image la caméra de la salle, mais
## calée sur la grille des pixels du plan de jeu : le décor de ce plan ne
## « grouille » pas quand la caméra avance. Le reste du déplacement (moins
## d'un pixel) est rendu en décalant l'image agrandie : la caméra reste
## fluide. Les plans plus éloignés (perspective) scintillent légèrement.
##
## Inactif (`mode` 0), il ne fait rien : la salle est rendue normalement.

## Modes : 0 = rendu normal ; sinon hauteur de l'image réduite en pixels.
## Plus la hauteur est petite, plus les pixels sont gros (à 1080 lignes
## d'écran : 2, 3, 4, 6, 8 et 12 pixels d'écran par pixel, toujours un
## nombre entier pour des pixels réguliers).
const MODE_HEIGHTS: Array[int] = [0, 540, 360, 270, 180, 135, 90]
const MODE_NAMES: Array[String] = ["normal", "pixel 540", "pixel 360", "pixel 270", "pixel 180", "pixel 135", "pixel 90"]
## Marge d'un pixel autour de l'image réduite, pour le décalage fin.
const MARGIN := 1
## Calque des quadrilatères plein écran du masque de contour (calque 20) :
## vus seulement par la caméra du masque.
const MASK_LAYER := 1 << 19
## Cadence des poses du héros en pixel-art (images par seconde).
const ANIMATION_FPS := 12.0

const SHADER := preload("res://scripts/rendering/pixel_art.gdshader")
const MASK_CLEAR := preload("res://scripts/rendering/mask_clear.gdshader")
const MASK_HERO := preload("res://scripts/rendering/mask_hero.gdshader")

## Mode appliqué au lancement de la salle (index de `MODE_HEIGHTS`).
@export var start_mode: int = 0

var mode: int = 0
## Taille de l'image réduite (sans la marge).
var pixel_size := Vector2i.ZERO
## Décalage fin de la dernière image, en pixels de l'image réduite.
var subpixel := Vector2.ZERO

var _view: SubViewport
var _mask: SubViewport
var _camera: Camera3D
var _mask_camera: Camera3D
var _rect: TextureRect
var _mask_quads: Array[MeshInstance3D] = []
var _source: Camera3D
var _scale := 1.0


func _init() -> void:
	layer = -10


func _ready() -> void:
	if start_mode != 0:
		# Après la caméra de la salle (elle doit être prête et active).
		set_mode.call_deferred(start_mode)


## Choisit le mode (0 = rendu normal) ; renvoie le mode appliqué.
func set_mode(value: int) -> int:
	mode = clampi(value, 0, MODE_HEIGHTS.size() - 1)
	if mode == 0:
		_disable()
	else:
		_enable()
	refresh_models()
	return mode


func cycle_mode() -> int:
	return set_mode((mode + 1) % MODE_HEIGHTS.size())


func _enable() -> void:
	var root := get_viewport()
	_source = root.get_camera_3d()
	if _view == null:
		_build()
	_view.world_3d = root.world_3d
	_mask.world_3d = root.world_3d
	_resize()
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_mask.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_camera.current = true
	_mask_camera.current = true
	_rect.visible = true
	for quad in _mask_quads:
		quad.visible = true
	# La scène n'est plus rendue en pleine taille (coût divisé).
	root.disable_3d = true
	if not root.size_changed.is_connected(_resize):
		root.size_changed.connect(_resize)
	_sync_cameras()


func _disable() -> void:
	var root := get_viewport()
	if root == null:
		return
	root.disable_3d = false
	if _view != null:
		_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_mask.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_rect.visible = false
		# Le monde est partagé : la caméra de la salle les verrait.
		for quad in _mask_quads:
			quad.visible = false
	if root.size_changed.is_connected(_resize):
		root.size_changed.disconnect(_resize)


func _exit_tree() -> void:
	_disable()


func _build() -> void:
	_view = SubViewport.new()
	_view.name = "PixelView"
	_view.msaa_3d = Viewport.MSAA_DISABLED
	_view.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	_view.audio_listener_enable_3d = false
	add_child(_view)
	_camera = Camera3D.new()
	# Recopiée à chaque image d'affichage depuis la caméra de la salle, déjà
	# interpolée : pas d'interpolation de physique en plus (sinon Godot
	# signale une caméra interpolée déplacée hors de la physique).
	_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_camera.cull_mask &= ~MASK_LAYER
	_view.add_child(_camera)

	# Masque du contour : la scène entière (pour que le décor cache le héros),
	# puis tout en noir, puis en blanc là où le pochoir du héros est écrit.
	_mask = SubViewport.new()
	_mask.name = "OutlineMask"
	_mask.debug_draw = Viewport.DEBUG_DRAW_UNSHADED
	_mask.msaa_3d = Viewport.MSAA_DISABLED
	_mask.audio_listener_enable_3d = false
	add_child(_mask)
	_mask_camera = Camera3D.new()
	_mask_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.background_color = Color.BLACK
	_mask_camera.environment = env
	_mask.add_child(_mask_camera)
	for i in 2:
		var quad := MeshInstance3D.new()
		var mesh := QuadMesh.new()
		quad.mesh = mesh
		quad.layers = MASK_LAYER
		quad.extra_cull_margin = 16384.0
		quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var quad_material := ShaderMaterial.new()
		quad_material.shader = MASK_HERO if i == 1 else MASK_CLEAR
		quad_material.render_priority = i
		quad.material_override = quad_material
		# Suit la caméra du masque (jamais hors champ).
		_mask_camera.add_child(quad)
		quad.position = Vector3(0.0, 0.0, -1.0)
		_mask_quads.append(quad)

	_rect = TextureRect.new()
	_rect.name = "PixelImage"
	_rect.texture = _view.get_texture()
	_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter(&"outline_mask", _mask.get_texture())
	_rect.material = material
	add_child(_rect)


## Taille de l'image réduite selon la hauteur du mode et le format de
## l'écran ; l'image agrandie déborde d'un pixel (`MARGIN`) de chaque côté.
func _resize() -> void:
	if _view == null or mode == 0:
		return
	var screen := get_viewport().get_visible_rect().size
	var height := MODE_HEIGHTS[mode]
	_scale = screen.y / float(height)
	pixel_size = Vector2i(ceili(screen.x / _scale), height)
	var full := pixel_size + Vector2i(2 * MARGIN, 2 * MARGIN)
	_view.size = full
	_mask.size = full
	_rect.size = Vector2(full) * _scale


func _process(_delta: float) -> void:
	if mode > 0:
		_sync_cameras()


## Copie la caméra de la salle, calée sur la grille des pixels du plan z = 0.
func _sync_cameras() -> void:
	if _source == null or not is_instance_valid(_source):
		_source = get_viewport().get_camera_3d()
		if _source == null:
			return
	var xform := _source.get_global_transform_interpolated()
	var right := xform.basis.x.normalized()
	var up := xform.basis.y.normalized()
	var forward := -xform.basis.z.normalized()
	# Distance au plan de jeu le long de l'axe de visée.
	var depth := absf(xform.origin.z / forward.z) if absf(forward.z) > 0.01 else 13.0
	var texel := 2.0 * depth * tan(deg_to_rad(_source.fov) * 0.5) / float(pixel_size.y)
	var lx := xform.origin.dot(right) / texel
	var ly := xform.origin.dot(up) / texel
	subpixel = Vector2(lx - roundf(lx), ly - roundf(ly))
	xform.origin -= (right * subpixel.x + up * subpixel.y) * texel
	# Champ élargi de la marge, à densité de pixels égale.
	var fov := rad_to_deg(2.0 * atan(tan(deg_to_rad(_source.fov) * 0.5) * float(pixel_size.y + 2 * MARGIN) / float(pixel_size.y)))
	for cam: Camera3D in [_camera, _mask_camera]:
		cam.global_transform = xform
		cam.fov = fov
		cam.near = _source.near
		cam.far = _source.far
	_camera.environment = _source.environment
	_camera.attributes = _source.attributes
	# La caméra calée est en retard de `subpixel` : on décale l'image dans
	# le sens du mouvement restant (l'axe Y de l'écran est inversé).
	_rect.position = Vector2(-float(MARGIN) - subpixel.x, -float(MARGIN) + subpixel.y) * _scale


## Donne la cadence du mode à tous les modèles animés (héros, ennemis) ; à
## rappeler quand des ennemis apparaissent.
func refresh_models() -> void:
	var fps := ANIMATION_FPS if mode > 0 else 0.0
	for node in get_tree().get_nodes_in_group(&"pixel_animated"):
		node.set(&"animation_fps", fps)
