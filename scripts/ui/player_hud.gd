class_name PlayerHud
extends CanvasLayer
## Interface du héros : barre de vie (avec la trace claire des dégâts qui
## s'efface), jauge d'Extase (marque du coût du Psaume), et fondu au noir à
## la mort puis au retour à la vie, et entre deux salles (`World`).

const BAR_POSITION := Vector2(24.0, 150.0)
const BAR_SIZE := Vector2(320.0, 14.0)
const EXTASE_POSITION := Vector2(24.0, 170.0)
const EXTASE_SIZE := Vector2(240.0, 10.0)
const FADE_TIME := 0.45

var health_bar: HealthBar
var extase_bar: ExtaseBar
var fade: ColorRect
var _player: Player
var _fade_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 2
	health_bar = HealthBar.new()
	health_bar.name = "HealthBar"
	health_bar.position = BAR_POSITION
	health_bar.size = BAR_SIZE
	add_child(health_bar)
	extase_bar = ExtaseBar.new()
	extase_bar.name = "ExtaseBar"
	extase_bar.position = EXTASE_POSITION
	extase_bar.size = EXTASE_SIZE
	add_child(extase_bar)
	fade = ColorRect.new()
	fade.name = "Fade"
	fade.color = Color(0.0, 0.0, 0.0, 0.0)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fade)
	var world := get_parent()
	if world != null:
		_player = world.get_node_or_null(^"Player") as Player
	if _player != null:
		_player.health.health_changed.connect(_on_health_changed)
		health_bar.set_value(_player.health.health, _player.health.max_health, true)
		_player.extase_changed.connect(_on_extase_changed)
		extase_bar.mark = _player.stats.psalm_cost / _player.stats.max_extase
		extase_bar.set_value(_player.extase, _player.stats.max_extase)
	EventBus.player_died.connect(_on_player_died)
	EventBus.player_respawned.connect(_on_player_respawned)


func _on_health_changed(current: float, maximum: float) -> void:
	health_bar.set_value(current, maximum)


func _on_extase_changed(current: float, maximum: float) -> void:
	extase_bar.set_value(current, maximum)


func _on_player_died(_p: Node3D) -> void:
	fade_to(1.0)


func _on_player_respawned(_p: Node3D) -> void:
	health_bar.set_value(_player.health.health, _player.health.max_health, true)
	fade_to(0.0)


## Fondu du voile noir vers l'opacité `alpha` en `time` secondes.
func fade_to(alpha: float, time: float = FADE_TIME) -> Tween:
	if _fade_tween != null:
		_fade_tween.kill()
	_fade_tween = create_tween()
	_fade_tween.tween_property(fade, ^"color:a", alpha, time)
	return _fade_tween


## Barre de vie dessinée : cadre de fer, sang, trace des dégâts récents.
class HealthBar:
	extends Control

	var ratio := 1.0
	## Trace des dégâts : rejoint `ratio` après un court délai.
	var trail := 1.0
	var _trail_delay := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_value(current: float, maximum: float, instant: bool = false) -> void:
		ratio = clampf(current / maxf(maximum, 0.001), 0.0, 1.0)
		if instant or ratio > trail:
			trail = ratio
		else:
			_trail_delay = 0.4
		queue_redraw()

	func _process(delta: float) -> void:
		if trail > ratio:
			_trail_delay -= delta
			if _trail_delay <= 0.0:
				trail = move_toward(trail, ratio, delta * 0.8)
			queue_redraw()

	func _draw() -> void:
		var inner := Rect2(Vector2(3.0, 3.0), size - Vector2(6.0, 6.0))
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.13, 0.12, 0.14))
		draw_rect(inner, Color(0.05, 0.03, 0.04))
		draw_rect(Rect2(inner.position, Vector2(inner.size.x * trail, inner.size.y)), Color(0.86, 0.76, 0.6))
		draw_rect(Rect2(inner.position, Vector2(inner.size.x * ratio, inner.size.y)), Color(0.58, 0.07, 0.06))
		# Reflet en haut de la barre.
		draw_rect(Rect2(inner.position, Vector2(inner.size.x * ratio, 2.0)), Color(0.78, 0.2, 0.15))
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.42, 0.36, 0.27), false, 1.0)


## Jauge d'Extase : bleu pâle (lumière de l'Envers), trait au coût du Psaume ;
## elle s'éclaire quand le Psaume est possible.
class ExtaseBar:
	extends Control

	var ratio := 0.0
	## Part de la jauge que coûte le Psaume.
	var mark := 0.5

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_value(current: float, maximum: float) -> void:
		ratio = clampf(current / maxf(maximum, 0.001), 0.0, 1.0)
		queue_redraw()

	func _draw() -> void:
		var inner := Rect2(Vector2(2.0, 2.0), size - Vector2(4.0, 4.0))
		var ready := ratio >= mark
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.13, 0.12, 0.14))
		draw_rect(inner, Color(0.03, 0.04, 0.06))
		var fill := Color(0.55, 0.8, 1.0) if ready else Color(0.3, 0.45, 0.62)
		draw_rect(Rect2(inner.position, Vector2(inner.size.x * ratio, inner.size.y)), fill)
		var x := inner.position.x + inner.size.x * mark
		draw_line(Vector2(x, 0.0), Vector2(x, size.y), Color(0.86, 0.76, 0.6), 1.0)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.42, 0.36, 0.27), false, 1.0)
