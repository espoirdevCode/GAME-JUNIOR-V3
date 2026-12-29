# Transforme le modèle FBX de la maison en une scène légère et texturée.
# À lancer après --import : godot --headless --path . -s tools/preparer_maison.gd
extends SceneTree

const SOURCE := "res://assets/environment/maison/source/house_6.fbx"
const SORTIE := "res://assets/environment/maison/maison.scn"
const TEXTURES := "res://assets/environment/maison/textures/%s.jpg"
# La porte d'entrée du modèle est placée à l'origine de la scène, face à +Z.
const DECALAGE := Vector3(6.87, 0, 2.25)

# matière d'origine -> [couleur, texture, taille d'un motif en mètres]
const MATIERES := {
	"biały tynksdf": ["e7c58e", "crepi", 2.5],
	"Material #1165sf": ["d9a566", "crepi", 2.0],
	"Material #1165sfdg": ["a9713d", "", 1.0],
	"10 - Defaultadf": ["b4553a", "", 1.0],
	"10 - Defaultadfciem": ["7a3a24", "", 1.0],
	"obróbki i rynny": ["7a3a24", "", 1.0],
	"1ggg": ["ffffff", "pierre", 1.2],
	"Material #2234959": ["f1ead8", "", 1.0],
	"13 - Default": ["5a4636", "bois", 1.0],
	"curtains": ["d8743c", "", 1.0],
	"Glass-White": ["1d2b38", "", 1.0],
}
# terrain : nom du maillage -> [couleur, texture, motif]
const TERRAIN := {
	"11_____001": ["c9d68a", "herbe", 4.0],
	"22_____001": ["e8b98a", "sable", 2.5],
	"23_____001": ["d8cbb8", "bordure", 0.8],
	"7______003": ["cfc4b4", "bordure", 0.8],
	"12_____002": ["b06a48", "terre", 1.5],
}
const TOITURE := ["16_____002", "16_____004", "16_____013"]

var _matieres := {}
var _outils := {}  # matière -> SurfaceTool (un seul appel de dessin chacune)


func _init() -> void:
	var document := FBXDocument.new()
	var etat := FBXState.new()
	if document.append_from_file(SOURCE, etat) != OK:
		push_error("Lecture impossible : " + SOURCE)
		quit(1)
		return
	var modele := document.generate_scene(etat)
	var avant := 0
	var apres := 0
	for noeud in modele.find_children("*", "", true, false):
		var maillage: Mesh = null
		if noeud is ImporterMeshInstance3D:
			maillage = (noeud as ImporterMeshInstance3D).mesh.get_mesh()
		elif noeud is MeshInstance3D:
			maillage = (noeud as MeshInstance3D).mesh
		if maillage == null:
			continue
		var nom := String(noeud.name).replace(" ", "_")
		if nom.contains("forest"):
			continue  # arbres factices de l'exporteur, sans volume
		var place := Transform3D()
		var n: Node = noeud
		while n != modele:
			place = (n as Node3D).transform * place
			n = n.get_parent()
		place.origin += DECALAGE
		for s in maillage.get_surface_count():
			var tableaux := maillage.surface_get_arrays(s)
			var triangles := _triangles(tableaux)
			avant += triangles
			var origine := maillage.surface_get_material(s)
			var cle := origine.resource_name if origine else ""
			if TERRAIN.has(nom):
				cle = nom
			if nom.begins_with("curtain"):
				# 15 000 triangles de plis par rideau : un panneau suffit.
				var boite := BoxMesh.new()
				var volume := maillage.get_aabb()
				boite.size = volume.size
				_ajouter(cle, boite, 0, place * Transform3D(Basis(), volume.get_center()))
				apres += 12
				continue
			var source := ArrayMesh.new()
			source.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tableaux)
			if nom in TOITURE:
				source = _simplifier(source)
			apres += _triangles(source.surface_get_arrays(0))
			_ajouter(cle, source, 0, place)
	var racine := Node3D.new()
	racine.name = "Maison"
	for cle: String in _outils:
		var visuel := MeshInstance3D.new()
		visuel.name = cle.validate_node_name()
		(_outils[cle] as SurfaceTool).index()
		visuel.mesh = (_outils[cle] as SurfaceTool).commit()
		visuel.material_override = _matiere(cle)
		if TERRAIN.has(cle):
			visuel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		racine.add_child(visuel)
		visuel.owner = racine
	var scene := PackedScene.new()
	scene.pack(racine)
	var erreur := ResourceSaver.save(scene, SORTIE, ResourceSaver.FLAG_COMPRESS)
	print("Maison : %d -> %d triangles, %d appels de dessin, erreur %d" % [avant, apres, racine.get_child_count(), erreur])
	modele.free()
	racine.free()
	quit(0 if erreur == OK else 1)


func _triangles(tableaux: Array) -> int:
	var indices = tableaux[Mesh.ARRAY_INDEX]
	if indices != null and indices.size() > 0:
		return indices.size() / 3
	return (tableaux[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3


func _ajouter(cle: String, maillage: Mesh, surface: int, place: Transform3D) -> void:
	if not _outils.has(cle):
		var outil := SurfaceTool.new()
		outil.begin(Mesh.PRIMITIVE_TRIANGLES)
		_outils[cle] = outil
	# On ne garde que positions et normales : les textures sont en projection.
	var t := maillage.surface_get_arrays(surface)
	var sommets: PackedVector3Array = t[Mesh.ARRAY_VERTEX]
	var normales: PackedVector3Array = t[Mesh.ARRAY_NORMAL]
	var indices := PackedInt32Array()
	if t[Mesh.ARRAY_INDEX] != null:
		indices = t[Mesh.ARRAY_INDEX]
	if indices.is_empty():
		indices = PackedInt32Array(range(sommets.size()))
	var rotation_normales := place.basis.inverse().transposed()
	for i in indices:
		(_outils[cle] as SurfaceTool).set_normal((rotation_normales * normales[i]).normalized())
		(_outils[cle] as SurfaceTool).add_vertex(place * sommets[i])


# Niveau de détail calculé par Godot (meshoptimizer), gardé comme maillage unique.
func _simplifier(source: ArrayMesh) -> ArrayMesh:
	var tableaux := source.surface_get_arrays(0)
	var importe := ImporterMesh.new()
	importe.add_surface(Mesh.PRIMITIVE_TRIANGLES, tableaux)
	importe.generate_lods(60.0, 25.0, [])
	var total := _triangles(tableaux)
	for i in importe.get_surface_lod_count(0):
		var indices := importe.get_surface_lod_indices(0, i)
		if indices.size() / 3 <= total * 0.4:
			tableaux[Mesh.ARRAY_INDEX] = indices
			var sortie := ArrayMesh.new()
			sortie.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tableaux)
			return sortie
	return source


func _matiere(cle: String) -> StandardMaterial3D:
	var reglage: Array = TERRAIN.get(cle, MATIERES.get(cle, ["bbbbbb", "", 1.0]))
	var matiere := StandardMaterial3D.new()
	matiere.resource_name = cle
	matiere.albedo_color = Color(reglage[0])
	matiere.roughness = 0.9
	matiere.cull_mode = BaseMaterial3D.CULL_DISABLED
	if cle == "Glass-White":
		matiere.roughness = 0.15
		matiere.metallic = 0.4
	if reglage[1] != "":
		matiere.albedo_texture = load(TEXTURES % reglage[1])
		matiere.uv1_triplanar = true
		matiere.uv1_world_triplanar = true
		matiere.uv1_scale = Vector3.ONE / float(reglage[2])
	return matiere
