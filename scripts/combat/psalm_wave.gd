class_name PsalmWave
extends Node3D
## Onde du Psaume du Glas : anneau de lumière pâle qui s'élargit au sol
## autour du héros et s'efface, avec un éclair de lumière.

const COLOR := Color(1.0, 0.88, 0.6)
const LIFE := 0.6

## Rayon atteint (m), celui de la zone touchée.
var radius := 3.5
var _t := 0.0
var _ring: MeshInstance3D
var _material: StandardMaterial3D
var _light: OmniLight3D


func _ready() -> void:
	_material = StandardMaterial3D.new()
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.albedo_color = COLOR
	_material.emission_enabled = true
	_material.emission = COLOR
	_material.emission_energy_multiplier = 0.9
	var torus := TorusMesh.new()
	torus.inner_radius = 0.9
	torus.outer_radius = 1.0
	torus.rings = 32
	torus.ring_segments = 4
	_ring = MeshInstance3D.new()
	_ring.mesh = torus
	_ring.material_override = _material
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)
	_light = OmniLight3D.new()
	_light.light_color = COLOR
	_light.omni_range = radius * 2.0
	_light.light_volumetric_fog_energy = 0.0
	_light.position = Vector3.UP * 1.2
	add_child(_light)
	_update()


func _process(delta: float) -> void:
	_t += delta
	if _t >= LIFE:
		queue_free()
		return
	_update()


func _update() -> void:
	var u := clampf(_t / LIFE, 0.0, 1.0)
	var r := lerpf(0.3, radius, 1.0 - (1.0 - u) * (1.0 - u))
	# Anneau aplati, étiré le long du plan de jeu (peu profond vers la caméra).
	_ring.scale = Vector3(r, 0.25 + 0.6 * u, minf(r, 1.2))
	_material.albedo_color.a = 1.0 - u
	_light.light_energy = 4.0 * (1.0 - u)
