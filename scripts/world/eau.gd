# L'eau du robinet : un filet et quelques gouttes. Léger (téléphone, HD 620).
extends Node3D

var coule := false

var _filet := MeshInstance3D.new()
var _gouttes := CPUParticles3D.new()


# La position du nœud est le bec du robinet ; « chute » va jusqu'au sol.
func _init(chute := 0.75) -> void:
	var matiere := StandardMaterial3D.new()
	matiere.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	matiere.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	matiere.albedo_color = Color(0.72, 0.88, 1.0, 0.75)
	var cylindre := CylinderMesh.new()
	cylindre.top_radius = 0.014
	cylindre.bottom_radius = 0.022
	cylindre.height = chute
	cylindre.radial_segments = 6
	cylindre.rings = 1
	_filet.mesh = cylindre
	_filet.material_override = matiere
	_filet.position.y = -chute / 2.0
	add_child(_filet)
	var goutte := BoxMesh.new()
	goutte.size = Vector3.ONE * 0.025
	goutte.material = matiere
	_gouttes.mesh = goutte
	_gouttes.amount = 16
	_gouttes.lifetime = 0.35
	_gouttes.direction = Vector3.UP
	_gouttes.spread = 60.0
	_gouttes.initial_velocity_min = 0.5
	_gouttes.initial_velocity_max = 1.1
	_gouttes.position.y = -chute + 0.18  # éclaboussures, au ras du seau
	add_child(_gouttes)
	couler(false)


func couler(oui: bool) -> void:
	coule = oui
	_filet.visible = oui
	_gouttes.emitting = oui
	_filet.scale = Vector3.ONE


func _process(_delta: float) -> void:
	if coule:  # le filet tremble un peu
		var largeur := 1.0 + sin(Time.get_ticks_msec() * 0.03) * 0.18
		_filet.scale = Vector3(largeur, 1.0, largeur)
