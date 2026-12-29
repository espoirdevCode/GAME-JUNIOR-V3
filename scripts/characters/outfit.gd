# Habille un corps de base : marque chaque sommet selon les os qui le déforment.
extends RefCounted

const SHADER := preload("res://scripts/characters/outfit.gdshader")
const ZONES := [
	["Spine", "Chest", "UpperChest", "LeftShoulder", "RightShoulder", "LeftUpperArm", "RightUpperArm"],
	["Hips", "LeftUpperLeg", "RightUpperLeg", "LeftLowerLeg", "RightLowerLeg"],
	["LeftFoot", "RightFoot", "LeftToes", "RightToes", "ball_leaf_l", "ball_leaf_r"],
]

static var _maillages := {}  # maillage source -> maillage marqué


static func habiller(corps: MeshInstance3D, config: Dictionary) -> ShaderMaterial:
	var source := corps.mesh
	var origine := source.surface_get_material(0) as BaseMaterial3D
	if not _maillages.has(source):
		_maillages[source] = _marquer(source, corps.skin)
	corps.mesh = _maillages[source]
	var matiere := ShaderMaterial.new()
	matiere.shader = SHADER
	matiere.set_shader_parameter("peau", origine.albedo_texture)
	matiere.set_shader_parameter("relief", origine.normal_texture)
	matiere.set_shader_parameter("relief_force", config["relief"])
	matiere.set_shader_parameter("ampleur", config["ampleur"])
	for partie in ["haut", "bas", "chaussures"]:
		matiere.set_shader_parameter(partie, config[partie])
	corps.material_override = matiere
	return matiere


static func _marquer(source: Mesh, peau: Skin) -> ArrayMesh:
	var zone_du_lien := PackedInt32Array()
	for i in peau.get_bind_count():
		var zone := -1
		for z in ZONES.size():
			if String(peau.get_bind_name(i)) in ZONES[z]:
				zone = z
		zone_du_lien.append(zone)
	var sortie := ArrayMesh.new()
	for s in source.get_surface_count():
		var tableaux := source.surface_get_arrays(s)
		var sommets: int = (tableaux[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		var os: PackedInt32Array = tableaux[Mesh.ARRAY_BONES]
		var poids: PackedFloat32Array = tableaux[Mesh.ARRAY_WEIGHTS]
		var par_sommet := os.size() / sommets
		var couleurs := PackedColorArray()
		couleurs.resize(sommets)
		for v in sommets:
			var couverture := [0.0, 0.0, 0.0]
			for k in par_sommet:
				var zone := zone_du_lien[os[v * par_sommet + k]]
				if zone >= 0:
					couverture[zone] += poids[v * par_sommet + k]
			couleurs[v] = Color(couverture[0], couverture[1], couverture[2])
		tableaux[Mesh.ARRAY_COLOR] = couleurs
		for c in [Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_CUSTOM2, Mesh.ARRAY_CUSTOM3]:
			tableaux[c] = null  # canaux inutilisés par notre matière
		var drapeaux := Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if par_sommet == 8 else 0
		sortie.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tableaux, [], {}, drapeaux)
		sortie.surface_set_material(s, source.surface_get_material(s))
	return sortie
