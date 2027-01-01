# La végétation : modèles du « low poly nature pack » de flo-bit (CC0).
# Tous les exemplaires d'un modèle dans un même carré de 40 m sont dessinés en une
# fois (MultiMesh), et le petit végétal disparaît au loin : léger pour le téléphone.
extends Node3D

const DOSSIER := "res://assets/environment/vegetation/%s.glb"
const CASE := 40.0
# famille -> [modèles, hauteur en mètres, distance d'affichage, ombre]
const FAMILLES := {
	"arbre": [["common_tree_1", "common_tree_2", "common_tree_3"], 5.6, 130.0, true],
	"palmier": [["palm_tree_1", "palm_tree_2"], 6.2, 130.0, true],
	"petit_palmier": [["palm_tree_3"], 2.8, 90.0, true],
	"buisson": [["bush_1", "bush_3", "bush_berries_1"], 0.8, 60.0, false],
	"plante": [["plant_1", "plant_3"], 0.7, 45.0, false],
	"fleur": [["flower_1", "flower_3"], 0.45, 35.0, false],
	"herbe": [["grass_1", "grass_3"], 0.3, 32.0, false],
}
# Zones où rien ne pousse (x, z, largeur, profondeur), en repère de la parcelle.
const LIBRES: Array[Rect2] = [
	Rect2(-6, -12, 13.5, 15.5),  # la maison et ses terrasses
	Rect2(-11.5, 11.5, 5, 4),  # douche et toilettes
	Rect2(-6.3, 5, 2.2, 2),  # robinet
	Rect2(-2.5, 2.5, 7, 22),  # du perron au portail
	Rect2(-100, 23.5, 200, 7.5),  # la rue
	Rect2(-100, 43.8, 200, 12),  # le boulevard
	Rect2(-22, 30, 5, 25), Rect2(7, 30, 5, 25),  # les ruelles
	Rect2(-64, 55, 110, 17),  # les commerces et immeubles visitables
]

var _places := {}  # "modèle|carré" -> transformations
var _hasard := RandomNumberGenerator.new()


func _init() -> void:
	_hasard.seed = 1980  # toujours le même quartier


# Ajoute un exemplaire ; il sera dessiné par construire().
func planter(famille: String, place: Vector3, echelle := 1.0) -> void:
	var modeles: Array = FAMILLES[famille][0]
	var modele: String = modeles[_hasard.randi() % modeles.size()]
	var cle := "%s|%s|%d|%d" % [famille, modele, floori(place.x / CASE), floori(place.z / CASE)]
	if not _places.has(cle):
		_places[cle] = []
	var taille := echelle * _hasard.randf_range(0.85, 1.15)
	_places[cle].append(Transform3D(Basis(Vector3.UP, _hasard.randf() * TAU).scaled(Vector3.ONE * taille), place))


# Sème « nombre » exemplaires au hasard dans un rectangle, hors des zones libres.
func semer(famille: String, zone: Rect2, nombre: int, interdits: Array[Rect2] = []) -> Array[Vector3]:
	var poses: Array[Vector3] = []
	for essai in nombre * 4:
		if poses.size() >= nombre:
			break
		var p := zone.position + Vector2(_hasard.randf(), _hasard.randf()) * zone.size
		if (LIBRES + interdits).any(func(r: Rect2) -> bool: return r.has_point(p)):
			continue
		var place := Vector3(p.x, 0, p.y)
		planter(famille, place)
		poses.append(place)
	return poses


func construire() -> void:
	var parties := {}  # modèle -> [[maillage, transformation], …] ramené à 1 m de haut
	for cle: String in _places:
		var famille: Array = FAMILLES[cle.get_slice("|", 0)]
		var modele := cle.get_slice("|", 1)
		if not parties.has(modele):
			parties[modele] = _charger(modele)
		for partie: Array in parties[modele]:
			var lot := MultiMesh.new()
			lot.transform_format = MultiMesh.TRANSFORM_3D
			lot.mesh = partie[0]
			lot.instance_count = _places[cle].size()
			# Le lot est posé au centre de ses exemplaires : c'est de là que se
			# mesure la distance d'affichage.
			var centre := Vector3.ZERO
			for t: Transform3D in _places[cle]:
				centre += t.origin / lot.instance_count
			for i in lot.instance_count:
				var t: Transform3D = _places[cle][i]
				t.origin -= centre
				lot.set_instance_transform(i, t * Transform3D(Basis.from_scale(Vector3.ONE * famille[1]), Vector3.ZERO) * partie[1])
			var visuel := MultiMeshInstance3D.new()
			visuel.multimesh = lot
			visuel.position = centre
			visuel.visibility_range_end = famille[2]
			if not famille[3]:
				visuel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(visuel)
	_places.clear()


func _charger(modele: String) -> Array:
	var scene: Node3D = (load(DOSSIER % modele) as PackedScene).instantiate()
	var parties := []
	var boite := AABB()
	for maillage: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		var t := Transform3D.IDENTITY
		var noeud: Node3D = maillage
		while noeud != scene:
			t = noeud.transform * t
			noeud = noeud.get_parent()
		boite = t * maillage.get_aabb() if parties.is_empty() else boite.merge(t * maillage.get_aabb())
		parties.append([maillage.mesh, t])
	var reduire := Transform3D(Basis.from_scale(Vector3.ONE / boite.size.y), Vector3(0, -boite.position.y / boite.size.y, 0))
	for partie: Array in parties:
		partie[1] = reduire * partie[1]
	scene.free()
	return parties
