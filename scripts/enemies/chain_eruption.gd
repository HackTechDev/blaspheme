class_name ChainEruption
extends Node3D
## Chaînes invoquées par un Hiérophante : un signe géométrique rouge s'allume
## au sol (annonce), puis des chaînes hérissées jaillissent du sol, restent
## dressées pendant le coup et se retirent.
##
## Simple effet visuel : la zone touchée est celle de l'attaque
## (`Enemy.attack_box`). Pieds (sol) à l'origine.

const COLOR := Color(1.0, 0.08, 0.06)
const CHAINS: Array[Vector3] = [Vector3(-0.32, 0.0, 0.18), Vector3(0.05, 0.0, -0.15), Vector3(0.36, 0.0, 0.1)]
const HEIGHTS: Array[float] = [1.9, 2.4, 2.0]
const LINK_STEP := 0.11
const RISE_TIME := 0.08
const RETRACT_TIME := 0.35

enum Phase { GLYPH, UP, DOWN }

var phase := Phase.GLYPH
## Temps des chaînes dressées (le coup).
var hold_time := 0.35
var _t := 0.0
var _rise := 0.0
var _glyph: Node3D
var _glyph_material: StandardMaterial3D
var _chains: Array[Node3D] = []
var _light: OmniLight3D


func _ready() -> void:
	_glyph_material = StandardMaterial3D.new()
	_glyph_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glyph_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glyph_material.albedo_color = Color(COLOR, 0.0)
	_glyph_material.emission_enabled = true
	_glyph_material.emission = COLOR
	_glyph_material.emission_energy_multiplier = 0.9
	_glyph = Node3D.new()
	_glyph.position.y = 0.02
	add_child(_glyph)
	# Cercle et triangle inscrit, motif des scarifications.
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.6
	torus.outer_radius = 0.68
	torus.rings = 24
	torus.ring_segments = 3
	ring.mesh = torus
	ring.material_override = _glyph_material
	ring.scale = Vector3(1.0, 0.1, 1.0)
	_glyph.add_child(ring)
	for k in 3:
		var a := TAU * float(k) / 3.0
		var side := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(1.04, 0.01, 0.05)
		side.mesh = box
		side.material_override = _glyph_material
		side.position = Vector3(cos(a + PI / 3.0) * 0.3, 0.0, sin(a + PI / 3.0) * 0.3)
		side.rotation.y = -(a + PI / 3.0) + PI / 2.0
		_glyph.add_child(side)
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.28, 0.27, 0.29)
	iron.roughness = 0.6
	iron.metallic = 0.6
	var link_mesh := TorusMesh.new()
	link_mesh.inner_radius = 0.03
	link_mesh.outer_radius = 0.055
	link_mesh.rings = 8
	link_mesh.ring_segments = 5
	var tip_mesh := CylinderMesh.new()
	tip_mesh.top_radius = 0.0
	tip_mesh.bottom_radius = 0.06
	tip_mesh.height = 0.22
	tip_mesh.radial_segments = 6
	for c in CHAINS.size():
		var chain := Node3D.new()
		chain.position = CHAINS[c]
		add_child(chain)
		var links := int(HEIGHTS[c] / LINK_STEP)
		for i in links:
			var link := MeshInstance3D.new()
			link.mesh = link_mesh
			link.material_override = iron
			link.position.y = LINK_STEP * (float(i) + 0.5)
			link.rotation = Vector3(0.0, PI / 2.0 * (i % 2), PI / 2.0)
			link.scale = Vector3(1.0, 1.0, 1.4)
			chain.add_child(link)
		var tip := MeshInstance3D.new()
		tip.mesh = tip_mesh
		tip.material_override = iron
		tip.position.y = HEIGHTS[c] + 0.1
		chain.add_child(tip)
		chain.visible = false
		_chains.append(chain)
	_light = OmniLight3D.new()
	_light.light_color = COLOR
	_light.omni_range = 3.0
	_light.light_volumetric_fog_energy = 0.0
	_light.position = Vector3.UP * 0.4
	add_child(_light)
	_update()


## Les chaînes jaillissent (début du coup).
func erupt(hold: float) -> void:
	hold_time = hold
	phase = Phase.UP
	_t = 0.0
	Sfx.play_at(&"chain_burst", global_position + Vector3.UP, -2.0)


## Attaque abandonnée (Hiérophante frappé) : le signe s'éteint, les chaînes
## rentrent.
func cancel() -> void:
	if phase != Phase.DOWN:
		phase = Phase.DOWN
		_t = 0.0


func _process(delta: float) -> void:
	_t += delta
	match phase:
		Phase.GLYPH:
			pass
		Phase.UP:
			_rise = minf(_t / RISE_TIME, 1.0)
			if _t >= hold_time:
				phase = Phase.DOWN
				_t = 0.0
		Phase.DOWN:
			_rise = maxf(_rise - delta / RETRACT_TIME, 0.0)
			if _t >= RETRACT_TIME:
				queue_free()
				return
	_update()


func _update() -> void:
	var glow := 0.0
	match phase:
		Phase.GLYPH:
			glow = minf(_t / 0.15, 1.0) * (0.75 + 0.25 * sin(_t * 30.0))
		Phase.UP:
			glow = 1.0
		Phase.DOWN:
			glow = maxf(1.0 - _t / RETRACT_TIME, 0.0)
	_glyph_material.albedo_color.a = glow
	_light.light_energy = 2.5 * glow
	for c in _chains.size():
		var chain := _chains[c]
		chain.visible = _rise > 0.0
		# Sous le sol au repos : la chaîne sort du dallage.
		chain.position.y = -(HEIGHTS[c] + 0.3) * (1.0 - _rise)
