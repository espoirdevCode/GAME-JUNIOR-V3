# Assemble un personnage : corps retargeté, tenue, cheveux et animations.
extends RefCounted

const Config = preload("res://scripts/characters/character_config.gd")
const Animations = preload("res://scripts/characters/character_animation.gd")
const Tenue = preload("res://scripts/characters/outfit.gd")

const CHEVEUX := "res://assets/Characters/Hairstyles/Rigged to Head Bone/glTF (Godot -Unreal)/%s.gltf"
const TEINTE_CHEVEUX := Color(0.12, 0.09, 0.08)


# base = true : force l'ancien corps, pour les habitants du quartier.
static func creer(nom: String, base := false) -> Node3D:
	if not base and Config.MODELES == "mixamo" and Config.MIXAMO.has(nom):
		return _creer_mixamo(nom)
	var config: Dictionary = Config.PERSONNAGES[nom]
	var modele: Node3D = (load(config["corps"]) as PackedScene).instantiate()
	modele.name = nom
	var taille: float = config["taille"]
	var largeur: float = taille * float(config["carrure"])
	modele.scale = Vector3(largeur, taille, largeur)
	var sq: Skeleton3D = modele.get_node("%GeneralSkeleton")
	for maillage: MeshInstance3D in sq.find_children("*", "MeshInstance3D", false, false):
		if String(maillage.name).to_lower().contains("hero"):
			modele.set_meta("tenue", Tenue.habiller(maillage, config))
		elif maillage.name == &"Eyebrows":
			_assombrir(maillage)
	for coiffure: String in config["cheveux"]:
		_coiffer(sq, coiffure, config.get("volume", 0.0))
	var tete := sq.find_bone("Head")
	if tete >= 0:
		sq.set_bone_pose_scale(tete, Vector3.ONE * float(config["tete"]))
	_animer(modele, "quartier")
	return modele


static func _creer_mixamo(nom: String) -> Node3D:
	var config: Dictionary = Config.MIXAMO[nom]
	var modele: Node3D = (load(Config.DOSSIER_MIXAMO % config["modele"]) as PackedScene).instantiate()
	modele.name = nom
	var sq: Skeleton3D = modele.find_children("*", "Skeleton3D", true, false)[0]
	var tete := sq.find_bone("Head")
	# L'os de la tête est à environ 87 % de la hauteur totale.
	var taille: float = float(config["hauteur"]) * 0.87 / sq.get_bone_global_rest(tete).origin.y
	modele.scale = Vector3.ONE * taille
	sq.set_bone_pose_scale(tete, Vector3.ONE * float(config["tete"]))
	var couleurs: Dictionary = config.get("couleurs", {})
	for piece: String in couleurs:
		var maillage: MeshInstance3D = modele.find_children(piece, "MeshInstance3D", true, false)[0]
		var origine := maillage.mesh.surface_get_material(0) as BaseMaterial3D
		var matiere := ShaderMaterial.new()
		matiere.shader = preload("res://scripts/characters/teinte.gdshader")
		matiere.set_shader_parameter("albedo", origine.albedo_texture)
		matiere.set_shader_parameter("normale", origine.normal_texture)
		matiere.set_shader_parameter("teinte", couleurs[piece])
		maillage.material_override = matiere
	if config.has("haut"):
		modele.set_meta("haut", modele.find_children(config["haut"], "MeshInstance3D", true, false)[0])
	if config.has("torse"):
		modele.set_meta("torse", _torse(sq, config["torse"]))
	_animer(modele, "mixamo_" + config["sexe"])
	return modele


# Le modèle Mixamo n'a pas de peau sous son haut : on prend le buste et les bras
# du corps de base, affinés, puis replacés sur les articulations de ce squelette.
const BUSTE := ["Hips", "Spine", "Chest", "UpperChest", "Neck", "LeftShoulder", "RightShoulder",
	"LeftUpperArm", "RightUpperArm", "LeftLowerArm", "RightLowerArm",
	"LeftUpperLeg", "RightUpperLeg"]


static func _torse(sq: Skeleton3D, peau_couleur: Color) -> MeshInstance3D:
	var base: Node = (load(Config.CORPS_HOMME) as PackedScene).instantiate()
	var corps: MeshInstance3D
	for m: MeshInstance3D in base.find_children("*", "MeshInstance3D", true, false):
		if corps == null or m.mesh.get_faces().size() > corps.mesh.get_faces().size():
			corps = m
	var peau := corps.skin
	var tableaux := corps.mesh.surface_get_arrays(0)
	Tenue._affiner(tableaux, peau, 0.35)
	var sommets: PackedVector3Array = tableaux[Mesh.ARRAY_VERTEX]
	var normales: PackedVector3Array = tableaux[Mesh.ARRAY_NORMAL]
	var os: PackedInt32Array = tableaux[Mesh.ARRAY_BONES]
	var poids: PackedFloat32Array = tableaux[Mesh.ARRAY_WEIGHTS]
	var par_sommet := os.size() / sommets.size()
	# Passage de chaque os du corps de base vers le même os du squelette Mixamo.
	var passages: Array[Transform3D] = []
	var noms: Array[String] = []
	var skin := Skin.new()
	# Même pose en T des deux côtés : on met le corps de base à la taille du
	# personnage puis on le déplace sur chaque articulation, sans le tordre.
	var echelle := 1.0
	for i in peau.get_bind_count():
		if peau.get_bind_name(i) == &"Head":
			echelle = sq.get_bone_global_rest(sq.find_bone("Head")).origin.y / peau.get_bind_pose(i).affine_inverse().origin.y
	for i in peau.get_bind_count():
		var nom := String(peau.get_bind_name(i))
		var cible := sq.find_bone(nom)
		var repos := sq.get_bone_global_rest(cible) if cible >= 0 else Transform3D.IDENTITY
		var origine := peau.get_bind_pose(i).affine_inverse().origin
		var passage := Transform3D(Basis.from_scale(Vector3.ONE * echelle), repos.origin - origine * echelle)
		passages.append(passage if cible >= 0 else Transform3D.IDENTITY)
		noms.append(nom)
		skin.add_named_bind(nom if cible >= 0 else "Hips", repos.affine_inverse())
	var garde := PackedByteArray()
	garde.resize(sommets.size())
	var taille_hanches := peau.get_bind_pose(noms.find("Hips")).affine_inverse().origin.y
	for v in sommets.size():
		var p := Vector3.ZERO
		var n := Vector3.ZERO
		var total := 0.0
		var dominant := 0
		var plus_fort := 0.0
		for k in par_sommet:
			var w := poids[v * par_sommet + k]
			if w <= 0.0:
				continue
			var i := os[v * par_sommet + k]
			p += passages[i] * sommets[v] * w
			n += normales[v] * w
			total += w
			if w > plus_fort:
				plus_fort = w
				dominant = i
		var nom := noms[dominant]
		# Le bas du buste descend sous la ceinture, un peu rentré, pour que le
		# pantalon le recouvre sans laisser de jour.
		var hauteur := sommets[v].y - taille_hanches
		garde[v] = 1 if nom in BUSTE and hauteur > (-0.03 if nom.ends_with("UpperLeg") else -0.085) else 0
		sommets[v] = p / total
		if hauteur < 0.1:
			var rentre := lerpf(0.86, 1.0, clampf(hauteur / 0.1, 0.0, 1.0))
			sommets[v] = Vector3(sommets[v].x * rentre, sommets[v].y, sommets[v].z * rentre)
		normales[v] = n.normalized()
	var indices := PackedInt32Array()
	var anciens: PackedInt32Array = tableaux[Mesh.ARRAY_INDEX]
	for t in range(0, anciens.size(), 3):
		if garde[anciens[t]] and garde[anciens[t + 1]] and garde[anciens[t + 2]]:
			indices.append_array(anciens.slice(t, t + 3))
	tableaux[Mesh.ARRAY_VERTEX] = sommets
	tableaux[Mesh.ARRAY_NORMAL] = normales
	tableaux[Mesh.ARRAY_TANGENT] = null
	tableaux[Mesh.ARRAY_INDEX] = indices
	var maillage := ArrayMesh.new()
	var format := Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if par_sommet == 8 else 0
	maillage.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tableaux, [], {}, format)
	var matiere := StandardMaterial3D.new()
	matiere.albedo_color = peau_couleur
	matiere.roughness = 0.75
	maillage.surface_set_material(0, matiere)
	var torse := MeshInstance3D.new()
	torse.name = "Torse"
	torse.mesh = maillage
	torse.skin = skin
	sq.add_child(torse)
	torse.skeleton = NodePath("..")
	base.free()
	return torse


static func _animer(modele: Node3D, style: String) -> void:
	var lecteur := AnimationPlayer.new()
	lecteur.name = "Animation"
	lecteur.add_animation_library(Animations.NOM, Animations.librairie(style))
	lecteur.add_to_group("personnages_animes")
	lecteur.set_meta("style", style)
	if style.begins_with("mixamo"):
		lecteur.set_meta("sexe", style.get_slice("_", 1))
	modele.add_child(lecteur)


# Bascule chaque personnage entre les animations Mixamo et les autres.
static func alterner_animations(arbre: SceneTree) -> void:
	for lecteur: AnimationPlayer in arbre.get_nodes_in_group("personnages_animes"):
		if not lecteur.has_meta("sexe"):
			continue
		var style: String = "ual" if lecteur.get_meta("style") != "ual" else "mixamo_" + lecteur.get_meta("sexe")
		var en_cours := lecteur.assigned_animation
		lecteur.remove_animation_library(Animations.NOM)
		lecteur.add_animation_library(Animations.NOM, Animations.librairie(style))
		lecteur.set_meta("style", style)
		if en_cours != "":
			lecteur.play(en_cours)


static func porter_haut(modele: Node3D, porte: bool) -> void:
	if modele.has_meta("tenue"):
		(modele.get_meta("tenue") as ShaderMaterial).set_shader_parameter("haut_porte", porte)
		return
	# Mixamo : sans le haut, Junior est torse nu.
	(modele.get_meta("haut") as MeshInstance3D).visible = porte
	if modele.has_meta("torse"):
		(modele.get_meta("torse") as MeshInstance3D).visible = not porte


static func haut_porte(modele: Node3D) -> bool:
	if modele.has_meta("tenue"):
		return (modele.get_meta("tenue") as ShaderMaterial).get_shader_parameter("haut_porte")
	return (modele.get_meta("haut") as MeshInstance3D).visible


static func main_droite(modele: Node3D) -> BoneAttachment3D:
	var sq: Skeleton3D = modele.get_node("%GeneralSkeleton")
	var attache := BoneAttachment3D.new()
	sq.add_child(attache)
	attache.bone_name = "RightHand"
	return attache


static func _coiffer(sq: Skeleton3D, coiffure: String, volume: float) -> void:
	var source: Node = (load(CHEVEUX % coiffure) as PackedScene).instantiate()
	for maillage: MeshInstance3D in source.find_children("*", "MeshInstance3D", true, false):
		var copie := maillage.duplicate() as MeshInstance3D
		copie.owner = null
		copie.skeleton = NodePath("..")
		_assombrir(copie)
		# La barbe reste près du visage ; les cheveux gonflent le long des normales.
		if volume > 0.0 and coiffure != "Hair_Beard":
			var matiere := copie.material_override as BaseMaterial3D
			matiere.grow = true
			matiere.grow_amount = volume
		sq.add_child(copie)
	source.free()


static func _assombrir(maillage: MeshInstance3D) -> void:
	var matiere := (maillage.mesh.surface_get_material(0) as BaseMaterial3D).duplicate() as BaseMaterial3D
	matiere.albedo_color = TEINTE_CHEVEUX
	maillage.material_override = matiere
