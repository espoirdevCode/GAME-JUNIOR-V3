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
	var emprunts: Dictionary = config.get("emprunts", {})
	for ancienne: String in emprunts:
		_emprunter(modele, sq, ancienne, emprunts[ancienne][0], emprunts[ancienne][1])
	var couleurs: Dictionary = config.get("couleurs", {})
	for piece: String in couleurs:
		var maillage: MeshInstance3D = modele.find_children(piece, "MeshInstance3D", true, false)[0]
		var origine := maillage.mesh.surface_get_material(0) as BaseMaterial3D
		var matiere := ShaderMaterial.new()
		matiere.shader = preload("res://scripts/characters/teinte.gdshader")
		matiere.set_shader_parameter("albedo", origine.albedo_texture)
		matiere.set_shader_parameter("normale", origine.normal_texture)
		matiere.set_shader_parameter("teinte", couleurs[piece])
		matiere.set_shader_parameter("reference", _luminosite(origine.albedo_texture))
		# "ample" est en mètres ; le maillage est dans les unités du squelette.
		var ample: float = config.get("ample", {}).get(piece, 0.0)
		matiere.set_shader_parameter("ampleur", ample / taille)
		# Uniforme : couleur unie (chemise et pantalon identiques), boutons et poche.
		if config.get("uniforme", false):
			matiere.set_shader_parameter("contraste", 0.15)
			if piece == "Shirt":
				_details(maillage, matiere)
		maillage.material_override = matiere
	if config.has("pantalon_uniforme"):
		var droit := _emprunter(modele, sq, "", config["pantalon_uniforme"], "Pants", "PantsUniforme")
		var origine := droit.mesh.surface_get_material(0) as BaseMaterial3D
		var tissu := ShaderMaterial.new()
		tissu.shader = preload("res://scripts/characters/teinte.gdshader")
		tissu.set_shader_parameter("albedo", origine.albedo_texture)
		tissu.set_shader_parameter("normale", origine.normal_texture)
		tissu.set_shader_parameter("teinte", config["couleurs"]["Shirt"])
		tissu.set_shader_parameter("reference", _luminosite(origine.albedo_texture))
		tissu.set_shader_parameter("contraste", 0.15)
		tissu.set_shader_parameter("ampleur", float(config["ample"]["PantsUniforme"]) / taille)
		droit.material_override = tissu
		modele.set_meta("pantalon_uniforme", droit)
	if config.has("jambes"):
		_jambes(modele, config["jambes"], 0.034 / taille)
	if config.has("haut"):
		modele.set_meta("haut", modele.find_children(config["haut"], "MeshInstance3D", true, false)[0])
	if config.has("cheveux"):
		_coiffer_mixamo(sq, config["cheveux"])
	if config.has("torse"):
		# Bras seuls, sous les manches courtes. Le buste reste toujours habillé.
		var torse := _torse(sq, config["torse"])
		torse.visible = false  # montré seulement avant de mettre la chemise
		modele.set_meta("torse", torse)
		var bras := _torse(sq, config["torse"], BRAS, false)
		bras.name = "Bras"
		modele.set_meta("bras", bras)
	if config.get("uniforme", false):
		sq.set_bone_pose_position(tete, sq.get_bone_rest(tete).origin * 0.82)
		if config["sexe"] == "f":
			for cote: String in ["Left", "Right"]:
				sq.set_bone_pose_scale(sq.find_bone(cote + "UpperLeg"), Vector3(0.86, 1.0, 0.86))
				sq.set_bone_pose_scale(sq.find_bone(cote + "Foot"), Vector3(1.12, 1.0, 1.12))
	_animer(modele, "mixamo_" + config["sexe"])
	if config.has("pantalon_uniforme"):
		porter_haut(modele, true)  # jamais les deux pantalons à la fois
	return modele


# Remplace un vêtement par celui d'un autre modèle Mixamo. Les os portent les
# mêmes noms : la peau (Skin) suffit pour que la pièce suive ce squelette.
static func _emprunter(modele: Node3D, sq: Skeleton3D, ancienne: String, source: String, piece: String, nom := "") -> MeshInstance3D:
	var autre: Node = (load(Config.DOSSIER_MIXAMO % source) as PackedScene).instantiate()
	var neuve := (autre.find_children(piece, "MeshInstance3D", true, false)[0] as MeshInstance3D).duplicate() as MeshInstance3D
	neuve.owner = null
	neuve.skeleton = NodePath("..")
	for vieille in (modele.find_children(ancienne, "MeshInstance3D", true, false) if ancienne != "" else []):
		vieille.get_parent().remove_child(vieille)
		vieille.free()
	if nom != "":
		neuve.name = nom
	sq.add_child(neuve)
	neuve.owner = modele
	autre.free()
	return neuve


# Jambes de pantalon : les triangles des jambes du corps, écartés de la peau.
# Même Skin que le corps, donc elles le suivent sans jamais le laisser traverser.
static func _jambes(modele: Node3D, couleur: Color, ampleur: float) -> void:
	var corps: MeshInstance3D = modele.find_children("Body", "MeshInstance3D", true, false)[0]
	var peau := corps.skin
	var t := corps.mesh.surface_get_arrays(0)
	var sommets: PackedVector3Array = t[Mesh.ARRAY_VERTEX]
	var normales: PackedVector3Array = t[Mesh.ARRAY_NORMAL]
	var os: PackedInt32Array = t[Mesh.ARRAY_BONES]
	var poids: PackedFloat32Array = t[Mesh.ARRAY_WEIGHTS]
	var par := os.size() / sommets.size()
	var garde := PackedByteArray()
	garde.resize(sommets.size())
	for v in sommets.size():
		var part := 0.0
		for k in par:
			var nom := String(peau.get_bind_name(os[v * par + k]))
			if nom.ends_with("UpperLeg") or nom.ends_with("LowerLeg"):
				part += poids[v * par + k]
		garde[v] = 1 if part > 0.5 else 0
		sommets[v] += normales[v] * ampleur
	var anciens: PackedInt32Array = t[Mesh.ARRAY_INDEX]
	var indices := PackedInt32Array()
	for i in range(0, anciens.size(), 3):
		if garde[anciens[i]] and garde[anciens[i + 1]] and garde[anciens[i + 2]]:
			indices.append_array(anciens.slice(i, i + 3))
	t[Mesh.ARRAY_VERTEX] = sommets
	t[Mesh.ARRAY_INDEX] = indices
	for c in [Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_CUSTOM2, Mesh.ARRAY_CUSTOM3]:
		t[c] = null
	var maillage := ArrayMesh.new()
	maillage.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, t, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if par == 8 else 0)
	var matiere := StandardMaterial3D.new()
	matiere.albedo_color = couleur
	matiere.roughness = 0.85
	maillage.surface_set_material(0, matiere)
	var jambes := MeshInstance3D.new()
	jambes.name = "Jambes"
	jambes.mesh = maillage
	jambes.skin = peau
	corps.get_parent().add_child(jambes)
	jambes.skeleton = corps.skeleton


# Le mannequin est fait de pièces avec une rainure à chaque articulation. On soude
# les points proches, on lisse, puis on recalcule les normales : plus de traits.
static func _lisser(sommets: PackedVector3Array, normales: PackedVector3Array, indices: PackedInt32Array, maille: float) -> void:
	var cases := {}
	var soude := PackedInt32Array()
	var points: Array[Vector3] = []
	var nombre: Array[int] = []
	for v in sommets.size():
		var cle := Vector3i((sommets[v] / maille).round())
		if not cases.has(cle):
			cases[cle] = points.size()
			points.append(Vector3.ZERO)
			nombre.append(0)
		var i: int = cases[cle]
		soude.append(i)
		points[i] += sommets[v]
		nombre[i] += 1
	for i in points.size():
		points[i] /= nombre[i]
	var voisins: Array[Dictionary] = []
	for i in points.size():
		voisins.append({})
	for t in range(0, indices.size(), 3):
		for k in 3:
			var a := soude[indices[t + k]]
			var b := soude[indices[t + (k + 1) % 3]]
			if a != b:
				voisins[a][b] = true
				voisins[b][a] = true
	# Lissage de Taubin : un pas qui resserre, un pas qui regonfle (le volume reste).
	for passe in 24:
		var force := 0.6 if passe % 2 == 0 else -0.62
		var suivant := points.duplicate()
		for i in points.size():
			if voisins[i].is_empty():
				continue
			var moyenne := Vector3.ZERO
			for j: int in voisins[i]:
				moyenne += points[j]
			suivant[i] = points[i] + (moyenne / voisins[i].size() - points[i]) * force
		points = suivant
	var cumul: Array[Vector3] = []
	cumul.resize(points.size())
	cumul.fill(Vector3.ZERO)
	for t in range(0, indices.size(), 3):
		var a := soude[indices[t]]
		var b := soude[indices[t + 1]]
		var c := soude[indices[t + 2]]
		var n := (points[c] - points[a]).cross(points[b] - points[a])
		cumul[a] += n
		cumul[b] += n
		cumul[c] += n
	for v in sommets.size():
		sommets[v] = points[soude[v]]
		var n := cumul[soude[v]].normalized()
		if n != Vector3.ZERO:
			normales[v] = n if n.dot(normales[v]) >= 0.0 else -n


# Garde la position de repos de chaque point (UV2, et le devant dans COLOR) pour
# que le shader dessine la patte, les boutons et la poche sans qu'ils glissent.
static func _details(maillage: MeshInstance3D, matiere: ShaderMaterial) -> void:
	var source := maillage.mesh
	var boite := source.get_aabb()
	var neuf := ArrayMesh.new()
	for s in source.get_surface_count():
		var t := source.surface_get_arrays(s)
		var sommets: PackedVector3Array = t[Mesh.ARRAY_VERTEX]
		var normales: PackedVector3Array = t[Mesh.ARRAY_NORMAL]
		var reperes := PackedVector2Array()
		var devant := PackedColorArray()
		for v in sommets.size():
			var p := sommets[v]
			reperes.append(Vector2(p.x - boite.get_center().x, boite.end.y - p.y) / boite.size.y)
			devant.append(Color.WHITE if normales[v].z > 0.0 and p.z > boite.get_center().z else Color.BLACK)
		t[Mesh.ARRAY_TEX_UV2] = reperes
		t[Mesh.ARRAY_COLOR] = devant
		for c in [Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_CUSTOM2, Mesh.ARRAY_CUSTOM3]:
			t[c] = null
		var par: int = t[Mesh.ARRAY_BONES].size() / sommets.size()
		neuf.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, t, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if par == 8 else 0)
		neuf.surface_set_material(s, source.surface_get_material(s))
	maillage.mesh = neuf
	matiere.set_shader_parameter("details", true)


# Luminosité moyenne d'une texture, pour que chaque tissu garde la couleur voulue.
static func _luminosite(texture: Texture2D) -> float:
	if texture == null:
		return 0.03
	var image := texture.get_image()
	if image == null:
		return 0.03
	if image.is_compressed():
		image.decompress()
	image.resize(1, 1, Image.INTERPOLATE_TRILINEAR)
	var c := image.get_pixel(0, 0)
	return c.r * 0.299 + c.g * 0.587 + c.b * 0.114


const BRAS := ["LeftUpperArm", "RightUpperArm", "LeftLowerArm", "RightLowerArm"]


# Le modèle Mixamo n'a pas de peau sous son haut : on prend le buste et les bras
# du corps de base, affinés, puis replacés sur les articulations de ce squelette.
const BUSTE := ["Hips", "Spine", "Chest", "UpperChest", "Neck", "LeftShoulder", "RightShoulder",
	"LeftUpperArm", "RightUpperArm", "LeftLowerArm", "RightLowerArm",
	"LeftUpperLeg", "RightUpperLeg"]


static func _torse(sq: Skeleton3D, peau_couleur: Color, os_gardes: Array = BUSTE, mannequin := true) -> MeshInstance3D:
	# Le mannequin ne sert qu'au torse nu. Habillé, les bras viennent du corps de base.
	var peau: Skin
	var source: Mesh
	var base: Node
	if mannequin:
		peau = load("res://assets/Characters/Mixamo/mannequin_peau.res")
		source = load("res://assets/Characters/Mixamo/mannequin_maillage.res")
	else:
		base = (load(Config.CORPS_HOMME) as PackedScene).instantiate()
		var corps: MeshInstance3D
		for m: MeshInstance3D in base.find_children("*", "MeshInstance3D", true, false):
			if corps == null or m.mesh.get_faces().size() > corps.mesh.get_faces().size():
				corps = m
		peau = corps.skin
		source = corps.mesh
	var tableaux := source.surface_get_arrays(0)
	if not mannequin:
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
	var base_tete := peau.get_bind_pose(noms.find("Head")).affine_inverse().origin.y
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
			var q: Vector3 = passages[i] * sommets[v]
			var enfant := noms.find(noms[i].replace("UpperArm", "LowerArm") if noms[i].ends_with("UpperArm") else noms[i].replace("LowerArm", "Hand"))
			if noms[i].ends_with("Arm") and enfant >= 0:
				var a := peau.get_bind_pose(i).affine_inverse().origin
				var b := peau.get_bind_pose(enfant).affine_inverse().origin
				var le_long := clampf((sommets[v] - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.15)
				var voulu := sq.get_bone_global_rest(sq.find_bone(noms[enfant])).origin - sq.get_bone_global_rest(sq.find_bone(noms[i])).origin
				q += (voulu * (1.08 if noms[i].ends_with("LowerArm") else 1.0) - (b - a) * echelle) * le_long
			p += q * w
			n += normales[v] * w
			total += w
			if w > plus_fort:
				plus_fort = w
				dominant = i
		var nom := noms[dominant]
		# Le bas du buste descend sous la ceinture et le bassin s'évase, pour
		# remplir le pantalon sans laisser de jour.
		var source_y := sommets[v].y
		var hauteur := source_y - taille_hanches
		garde[v] = 1 if nom in os_gardes and hauteur > (0.0 if nom.ends_with("UpperLeg") else -0.07) else 0
		# Bras seuls : rien près de l'épaule, la manche le couvre (sinon la peau traverse).
		if os_gardes == BRAS and absf(sommets[v].x) < 0.28:
			garde[v] = 0
		# Torse nu : le cou monte sous la mâchoire, pour rejoindre la tête sans jour.
		var cou := mannequin and nom in ["Neck", "Head"]
		if cou and os_gardes == BUSTE:
			garde[v] = 1 if source_y < base_tete + 0.008 else 0
		sommets[v] = p / total
		if mannequin:
			# Un peu plus de carrure que le mannequin d'origine.
			var gonfle := 0.013  # buste ; rien sous la ceinture, sinon la peau traverse
			if cou:
				gonfle = 0.003
			elif nom.ends_with("Arm") or nom.ends_with("Hand"):
				gonfle = 0.004
			sommets[v] += n.normalized() * gonfle * echelle * clampf((hauteur - 0.06) / 0.08, 0.0, 1.0)
		if cou:
			var axe := sq.get_bone_global_rest(sq.find_bone("Neck")).origin
			sommets[v].x = lerpf(sommets[v].x, axe.x, 0.12)
			sommets[v].z = lerpf(sommets[v].z, axe.z, 0.12)
		if hauteur < 0.1:
			var part := 1.0 - clampf(hauteur / 0.1, 0.0, 1.0)
			sommets[v] = Vector3(sommets[v].x * (1.0 + 0.12 * part), sommets[v].y, sommets[v].z * (1.0 - 0.07 * part))
		normales[v] = n.normalized()
	var indices := PackedInt32Array()
	var anciens: PackedInt32Array = tableaux[Mesh.ARRAY_INDEX]
	for t in range(0, anciens.size(), 3):
		if garde[anciens[t]] and garde[anciens[t + 1]] and garde[anciens[t + 2]]:
			indices.append_array(anciens.slice(t, t + 3))
	if mannequin:
		_lisser(sommets, normales, indices, 0.011 * echelle)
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
	if base:
		base.free()
	return torse


# Coiffure des corps de base posée sur une tête Mixamo, à la même échelle que
# le corps : on garde sa place par rapport à l'os de la tête.
static func _coiffer_mixamo(sq: Skeleton3D, coiffure: String) -> void:
	var source: Node = (load(CHEVEUX % coiffure) as PackedScene).instantiate()
	var tete := sq.get_bone_global_rest(sq.find_bone("Head"))
	var attache := BoneAttachment3D.new()
	sq.add_child(attache)
	attache.bone_name = "Head"
	for maillage: MeshInstance3D in source.find_children("*", "MeshInstance3D", true, false):
		var origine := Vector3.ZERO
		for i in maillage.skin.get_bind_count():
			if maillage.skin.get_bind_name(i) == &"Head":
				origine = maillage.skin.get_bind_pose(i).affine_inverse().origin
		var echelle := tete.origin.y / origine.y
		var cheveux := MeshInstance3D.new()
		cheveux.mesh = maillage.mesh
		_assombrir(cheveux)
		var pose := Transform3D(Basis.from_scale(Vector3.ONE * echelle), tete.origin - origine * echelle)
		cheveux.transform = tete.affine_inverse() * pose
		attache.add_child(cheveux)
	source.free()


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
	# Mixamo : sans la chemise, Junior est torse nu.
	(modele.get_meta("haut") as MeshInstance3D).visible = porte
	# À la maison, son ancien pantalon ; avec la chemise, celui de l'uniforme.
	if modele.has_meta("pantalon_uniforme"):
		(modele.find_children("Pants", "MeshInstance3D", true, false)[0] as MeshInstance3D).visible = not porte
		(modele.get_meta("pantalon_uniforme") as MeshInstance3D).visible = porte
	if modele.has_meta("torse"):
		(modele.get_meta("torse") as MeshInstance3D).visible = not porte
		(modele.get_meta("bras") as MeshInstance3D).visible = porte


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
