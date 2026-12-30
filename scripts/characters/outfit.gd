# Habille un corps de base : marque chaque sommet selon les os qui le déforment.
extends RefCounted

const SHADER := preload("res://scripts/characters/outfit.gdshader")
const ZONES := [
	["Spine", "Chest", "UpperChest", "LeftShoulder", "RightShoulder", "LeftUpperArm", "RightUpperArm"],
	["Hips", "LeftUpperLeg", "RightUpperLeg", "LeftLowerLeg", "RightLowerLeg"],
	["LeftFoot", "RightFoot", "LeftToes", "RightToes", "ball_leaf_l", "ball_leaf_r"],
]

# Affinement : os -> [os suivant, part de l'épaisseur retirée quand minceur = 1].
const AFFINER := {
	"Hips": ["Spine", 0.05], "Spine": ["Chest", 0.08], "Chest": ["UpperChest", 0.16],
	"UpperChest": ["Neck", 0.18], "Neck": ["Head", 0.12],
	"LeftShoulder": ["LeftUpperArm", 0.2], "RightShoulder": ["RightUpperArm", 0.2],
	"LeftUpperArm": ["LeftLowerArm", 0.32], "RightUpperArm": ["RightLowerArm", 0.32],
	"LeftLowerArm": ["LeftHand", 0.22], "RightLowerArm": ["RightHand", 0.22],
	"LeftUpperLeg": ["LeftLowerLeg", 0.16], "RightUpperLeg": ["RightLowerLeg", 0.16],
	"LeftLowerLeg": ["LeftFoot", 0.12], "RightLowerLeg": ["RightFoot", 0.12],
}

static var _maillages := {}  # [maillage source, minceur] -> maillage marqué et affiné


static func habiller(corps: MeshInstance3D, config: Dictionary) -> ShaderMaterial:
	var source := corps.mesh
	var origine := source.surface_get_material(0) as BaseMaterial3D
	var minceur: float = config.get("minceur", 0.0)
	var cle := [source, minceur]
	if not _maillages.has(cle):
		_maillages[cle] = _marquer(source, corps.skin, minceur)
	corps.mesh = _maillages[cle]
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


static func _marquer(source: Mesh, peau: Skin, minceur: float) -> ArrayMesh:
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
		if minceur > 0.0:
			_affiner(tableaux, peau, minceur)
		for c in [Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_CUSTOM2, Mesh.ARRAY_CUSTOM3]:
			tableaux[c] = null  # canaux inutilisés par notre matière
		var drapeaux := Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if par_sommet == 8 else 0
		sortie.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tableaux, [], {}, drapeaux)
		sortie.surface_set_material(s, source.surface_get_material(s))
	return sortie


# Resserre chaque membre autour de son os, puis lisse les reliefs musculaires.
# La tête, les mains et les pieds gardent leur forme.
static func _affiner(tableaux: Array, peau: Skin, minceur: float) -> void:
	var joints := {}
	for i in peau.get_bind_count():
		joints[String(peau.get_bind_name(i))] = peau.get_bind_pose(i).affine_inverse().origin
	var sommets: PackedVector3Array = tableaux[Mesh.ARRAY_VERTEX]
	var os: PackedInt32Array = tableaux[Mesh.ARRAY_BONES]
	var poids: PackedFloat32Array = tableaux[Mesh.ARRAY_WEIGHTS]
	var par_sommet := os.size() / sommets.size()
	# Les sommets confondus (coutures) sont traités comme un seul point.
	var indice := {}
	var soude := PackedInt32Array()
	var points: Array[Vector3] = []
	var lissage: Array[float] = []
	for v in sommets.size():
		var p := sommets[v]
		var cle := Vector3i((p * 10000.0).round())
		if not indice.has(cle):
			indice[cle] = points.size()
			var deplacement := Vector3.ZERO
			var part := 0.0
			for k in par_sommet:
				var w := poids[v * par_sommet + k]
				var nom := String(peau.get_bind_name(os[v * par_sommet + k]))
				if w <= 0.0 or not AFFINER.has(nom) or not joints.has(AFFINER[nom][0]):
					continue
				var a: Vector3 = joints[nom]
				var axe: Vector3 = (joints[AFFINER[nom][0]] - a).normalized()
				var sur_axe := a + axe * (p - a).dot(axe)
				deplacement += (sur_axe - p) * float(AFFINER[nom][1]) * minceur * w
				part += w
			points.append(p + deplacement)
			lissage.append(part)
		soude.append(indice[cle])
	var triangles: PackedInt32Array = tableaux[Mesh.ARRAY_INDEX]
	var voisins: Array[Dictionary] = []
	for i in points.size():
		voisins.append({})
	for t in range(0, triangles.size(), 3):
		for k in 3:
			var a := soude[triangles[t + k]]
			var b := soude[triangles[t + (k + 1) % 3]]
			voisins[a][b] = true
			voisins[b][a] = true
	for passe in roundi(5.0 * minceur):
		var suivant := points.duplicate()
		for i in points.size():
			if voisins[i].is_empty():
				continue
			var moyenne := Vector3.ZERO
			for j: int in voisins[i]:
				moyenne += points[j]
			suivant[i] = points[i].lerp(moyenne / voisins[i].size(), 0.5 * lissage[i])
		points = suivant
	# Normales recalculées, en conservant leur sens d'origine.
	var normales: PackedVector3Array = tableaux[Mesh.ARRAY_NORMAL]
	var cumul: Array[Vector3] = []
	cumul.resize(points.size())
	cumul.fill(Vector3.ZERO)
	for t in range(0, triangles.size(), 3):
		var a := soude[triangles[t]]
		var b := soude[triangles[t + 1]]
		var c := soude[triangles[t + 2]]
		var n := (points[c] - points[a]).cross(points[b] - points[a])
		cumul[a] += n
		cumul[b] += n
		cumul[c] += n
	for v in sommets.size():
		sommets[v] = points[soude[v]]
		var n := cumul[soude[v]].normalized()
		if n != Vector3.ZERO:
			normales[v] = n if n.dot(normales[v]) >= 0.0 else -n
	tableaux[Mesh.ARRAY_VERTEX] = sommets
	tableaux[Mesh.ARRAY_NORMAL] = normales
