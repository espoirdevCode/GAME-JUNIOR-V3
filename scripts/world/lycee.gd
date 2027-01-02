# Le Lycée Technique Thomas Sankara : la cour au grand bâtiment blanc à toit vert,
# la classe de Junior à l'étage, le portail sur la route et le terrain.
extends Node3D

const MODELES := "res://assets/foliage/Models/%s.fbx"
const PORTAIL := Vector3(0, 0, 11)
const TERRAIN := Vector3(9, 0, -8)
const MAT := Vector3(-3, 0, -17)
const ETAGE := 3.2
const ANGLE := -0.5  # orientation du grand bâtiment
# Positions « dans le bâtiment » : x le long de la façade, la porte vers z = -4.
const PORTE := Vector3(-6, ETAGE, -3.4)
const ESCALIER_BAS := Vector3(2.4, 0, -3.2)
const ESCALIER_HAUT := Vector3(-3.4, ETAGE, -3.2)
const PLACE := Vector3(-8.4, ETAGE, -6.8)  # le banc de Junior

var repere := Transform3D(Basis(Vector3.UP, ANGLE), Vector3(13, 0, -30)).translated_local(Vector3(9.5, 0, 4.9))
var bancs: Array[Vector3] = []  # les bancs de la classe de Junior (dans le monde)
var bancs_bas: Array[Vector3] = []
var ballon: RigidBody3D
var _mats := {}


# D'une position « dans le bâtiment » au monde, et l'inverse.
func m(p: Vector3) -> Vector3:
	return repere * p


func local(p: Vector3) -> Vector3:
	return repere.affine_inverse() * p


func tourner(v: Vector3) -> Vector3:
	return repere.basis * v


func construire(c: Node3D) -> void:
	c.add_child(self)
	_sol()
	_batiment(Vector3(13, 0, -30), ANGLE, 40.0)
	_salles()
	_batiment_loin()
	_drapeau(MAT)
	_vegetation()
	_entree()
	_terrain()


# Matière unie, avec un grain calculé (aucune texture tierce).
func _mat(couleur: String, grain := 0.0) -> StandardMaterial3D:
	var cle := couleur + str(grain)
	if not _mats.has(cle):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(couleur)
		m.roughness = 0.95
		if grain > 0.0:
			var bruit := NoiseTexture2D.new()
			bruit.seamless = true
			bruit.noise = FastNoiseLite.new()
			bruit.noise.frequency = 0.02
			var rampe := Gradient.new()
			rampe.set_color(0, Color(1.0 - grain, 1.0 - grain, 1.0 - grain))
			rampe.set_color(1, Color.WHITE)
			bruit.color_ramp = rampe
			m.albedo_texture = bruit
			m.uv1_triplanar = true
			m.uv1_world_triplanar = true
			m.uv1_scale = Vector3.ONE * 0.12
		_mats[cle] = m
	return _mats[cle]


func _boite(parent: Node3D, place: Vector3, taille: Vector3, couleur: String, solide := false, grain := 0.0) -> MeshInstance3D:
	var visuel := MeshInstance3D.new()
	var boite := BoxMesh.new()
	boite.size = taille
	visuel.mesh = boite
	visuel.material_override = _mat(couleur, grain)
	visuel.position = place
	parent.add_child(visuel)
	if solide:
		var corps := StaticBody3D.new()
		var forme := CollisionShape3D.new()
		forme.shape = BoxShape3D.new()
		forme.shape.size = taille
		corps.add_child(forme)
		visuel.add_child(corps)
	return visuel


func _sol() -> void:
	_boite(self, Vector3(0, -0.5, -15), Vector3(400, 1, 400), "55702c", true, 0.4)
	# Cour bitumée à gauche, allées de terre : [x, z, largeur, longueur, angle, couleur]
	for p in [[-11, -1, 15, 18, 0.15, "8d857e"], [-4, -7, 20, 3, 0.1, "a89b88"], [3, -16, 3, 30, -0.9, "b5a48c"],
			[14, -13, 34, 3.2, 0.5, "b09c80"], [-14, -22, 30, 2, -0.25, "b5a48c"]]:
		var dalle := _boite(self, Vector3(p[0], 0.01, p[1]), Vector3(p[2], 0.02 + 0.002 * p[2] / 40.0, p[3]), p[5], false, 0.3)
		dalle.rotation.y = p[4]


# Les ailes du bâtiment, de part et d'autre des salles.
func _batiment(place: Vector3, angle: float, longueur: float) -> void:
	var b := Node3D.new()
	b.position = place
	b.rotation.y = angle
	add_child(b)
	for aile in [[-20.0, -6.5], [6.5, 20.0]]:
		var milieu: float = (aile[0] + aile[1]) / 2.0
		var large: float = aile[1] - aile[0]
		_boite(b, Vector3(milieu, 3.2, -1.6), Vector3(large, 6.4, 5), "b9bab2", true, 0.12)
		# À droite, la galerie commence après l'escalier.
		var debut: float = 12.0 if aile[0] > 0 else aile[0]
		for etage in 2:
			var y: float = etage * 3.2
			_boite(b, Vector3((debut + aile[1]) / 2.0, y + 0.12 if etage == 0 else y - 0.1, 1.8), Vector3(aile[1] - debut, 0.2, 2), "cfcfc8", true)
			var x: float = aile[0]
			while x < aile[1] - 2.9:
				_boite(b, Vector3(x + 1.0, y + 1.25, 0.92), Vector3(0.95, 2.1, 0.06), "3f4a52")
				_boite(b, Vector3(x + 2.3, y + 1.7, 0.92), Vector3(1.1, 1.0, 0.06), "55646e")
				x += 3.2
			x = debut
			while x <= aile[1]:
				_boite(b, Vector3(x, y + 1.6, 2.7), Vector3(0.22, 3.2, 0.22), "dcdcd4", etage == 0)
				x += 3.2
		_rampe(b, Vector3(debut, 3.2, 2.7), Vector3(aile[1], 3.2, 2.7))
		_toit(b, Vector3(milieu, 7.35, -0.4), large, 7.6)
		_boite(b, Vector3(milieu, 6.4, 0.3), Vector3(large, 0.25, 5.4), "cfcfc8")
	_toit(b, Vector3(0, 7.5, -3.2), 13.6, 12.8)


func _toit(parent: Node3D, place: Vector3, longueur: float, largeur: float) -> void:
	var toit := MeshInstance3D.new()
	var prisme := PrismMesh.new()
	prisme.size = Vector3(largeur, 2.0, longueur)
	toit.mesh = prisme
	toit.material_override = _mat("5f9c8c", 0.2)
	toit.position = place
	toit.rotation.y = PI / 2
	parent.add_child(toit)


# Deux salles l'une sur l'autre : murs, sol, plafond, fenêtres à grilles, escalier.
func _salles() -> void:
	var s := Node3D.new()
	s.transform = repere
	add_child(s)
	_boite(s, Vector3(-9.5, 0.02, -9), Vector3(13, 0.04, 10), "9a8f84", false, 0.2)
	_boite(s, Vector3(-9.5, ETAGE - 0.1, -8.1), Vector3(13, 0.2, 11.8), "9a8f84", true, 0.2)
	_boite(s, Vector3(-9.5, ETAGE * 2 - 0.1, -8.1), Vector3(13.2, 0.2, 12), "cfcdc5", true)
	for niveau in 2:
		var y := niveau * ETAGE
		var h := ETAGE - 0.2
		for x in [-16.0, -3.0]:
			_boite(s, Vector3(x, y + h / 2, -9), Vector3(0.25, h, 10), "d6cdac", true)
		_facade(s, -16.0, -3.0, y, -14.0, [-13.8, -11.2, -8.4, -5.4])
		_facade(s, -16.0, -6.8, y, -4.0, [-13.8, -11.2, -8.6])
		_facade(s, -5.2, -3.0, y, -4.0, [])
		for x in [-16.0, -12.8, -9.6, -7.2, -3.2]:
			_boite(s, Vector3(x, y + h / 2, -2.2), Vector3(0.22, h, 0.22), "dcdcd4", true)
		_boite(s, Vector3(-15.85, y + 1.6, -9), Vector3(0.05, 1.3, 4.2), "1f3d2e")  # tableau
		_boite(s, Vector3(-14.2, y + 0.4, -11.9), Vector3(0.7, 0.8, 1.4), "6b4a32", true)  # bureau
		for rang in 3:
			for colonne in 3:
				_table_banc(s, Vector3(-12.4 + rang * 2.0, y, -11.2 + colonne * 2.2), bancs if niveau == 1 else bancs_bas)
		var lampe := OmniLight3D.new()
		lampe.position = Vector3(-9.5, y + 2.7, -9)
		lampe.omni_range = 9.0
		lampe.light_energy = 0.4
		s.add_child(lampe)
	_ecrire(s, "ÉLECTRICITÉ\nU = R × I", Vector3(-15.8, ETAGE + 1.6, -9), PI / 2)
	_ecrire(s, "Salle 1", Vector3(-6, 2.6, -3.8), 0.0)
	_ecrire(s, "Salle 2 — Électrotechnique", Vector3(-6, ETAGE + 2.7, -3.8), 0.0)
	_ecrire(s, "Salle 2 : à l’étage", Vector3(2.4, 1.9, -2.2), 0.0)
	_rampe(s, Vector3(-16, ETAGE, -2.2), Vector3(-3, ETAGE, -2.2))
	_boite(s, Vector3(-16, ETAGE + 0.5, -3.1), Vector3(0.1, 1.0, 1.8), "dcdcd4", true)
	_escalier(s)


func _table_banc(s: Node3D, place: Vector3, liste: Array[Vector3]) -> void:
	_boite(s, place + Vector3(-0.42, 0.74, 0), Vector3(0.45, 0.06, 1.6), "8a5a34")
	_boite(s, place + Vector3(0.22, 0.43, 0), Vector3(0.32, 0.06, 1.6), "8a5a34")
	for z in [-0.74, 0.74]:
		_boite(s, place + Vector3(-0.45, 0.37, z), Vector3(0.4, 0.74, 0.06), "5a3b24")
		_boite(s, place + Vector3(0.22, 0.2, z), Vector3(0.28, 0.42, 0.06), "5a3b24")
		_boite(s, place + Vector3(-0.1, 0.08, z), Vector3(0.85, 0.07, 0.07), "5a3b24")
	var corps := StaticBody3D.new()
	corps.position = place + Vector3(-0.15, 0.4, 0)
	s.add_child(corps)
	_forme(corps, Vector3(0.95, 0.8, 1.6))
	liste.append(m(place + Vector3(0.22, 0, 0)))


func _forme(corps: StaticBody3D, taille: Vector3) -> void:
	var forme := CollisionShape3D.new()
	forme.shape = BoxShape3D.new()
	forme.shape.size = taille
	corps.add_child(forme)


# Une façade percée de fenêtres à grilles : on voit le vrai horizon à travers.
func _facade(s: Node3D, x0: float, x1: float, y: float, z: float, fenetres: Array) -> void:
	var h := ETAGE - 0.2
	var debut := x0
	for centre: float in fenetres:
		_plein(s, debut, centre - 0.8, y, z, h)
		_plein(s, centre - 0.8, centre + 0.8, y, z, 1.0)
		_plein(s, centre - 0.8, centre + 0.8, y + 2.3, z, h - 2.3)
		var corps := StaticBody3D.new()  # la grille arrête Junior et la caméra
		corps.position = Vector3(centre, y + 1.65, z)
		s.add_child(corps)
		_forme(corps, Vector3(1.6, 1.3, 0.2))
		for i in 7:
			_boite(corps, Vector3(-0.8 + i * 1.6 / 6.0, 0, 0), Vector3(0.05, 1.3, 0.08), "dcdcd4")
		for i in 4:
			_boite(corps, Vector3(0, -0.4 + i * 0.27, 0), Vector3(1.6, 0.05, 0.08), "dcdcd4")
		debut = centre + 0.8
	_plein(s, debut, x1, y, z, h)


func _plein(s: Node3D, x0: float, x1: float, y: float, z: float, h: float) -> void:
	if x1 - x0 > 0.01:
		_boite(s, Vector3((x0 + x1) / 2, y + h / 2, z), Vector3(x1 - x0, h, 0.25), "d6cdac", true)


# Garde-corps droit ou en pente, d'un point à l'autre.
func _rampe(parent: Node3D, de: Vector3, vers: Vector3) -> void:
	var corps := StaticBody3D.new()
	var axe := vers - de
	corps.position = (de + vers) / 2 + Vector3(0, 0.5, 0)
	corps.rotation.z = atan(axe.y / axe.x)
	parent.add_child(corps)
	_forme(corps, Vector3(axe.length(), 1.0, 0.08))
	_boite(corps, Vector3(0, 0.46, 0), Vector3(axe.length(), 0.08, 0.1), "dcdcd4")
	for i in int(axe.length() / 0.4) + 1:
		_boite(corps, Vector3(-axe.length() / 2 + i * 0.4, 0, 0), Vector3(0.06, 0.95, 0.06), "dcdcd4")


# Des marches à voir, une pente lisse à monter.
func _escalier(s: Node3D) -> void:
	var haut := Vector3(-3.0, ETAGE, -3.1)
	var bas := Vector3(2.0, 0, -3.1)
	var axe := bas - haut
	var corps := StaticBody3D.new()
	corps.rotation.z = -atan(ETAGE / axe.x)
	corps.position = (haut + bas) / 2 - corps.basis.y * 0.1
	s.add_child(corps)
	_forme(corps, Vector3(axe.length(), 0.2, 1.8))
	for i in 16:
		_boite(s, haut + axe * ((i + 0.5) / 16.0), Vector3(axe.x / 16.0 + 0.04, 0.18, 1.8), "b0ab9e")
	for z in [-2.2, -4.0]:
		_rampe(s, Vector3(-3.0, ETAGE, z), Vector3(2.0, 0, z))


func _ecrire(parent: Node3D, texte: String, place: Vector3, angle: float) -> void:
	var label := Label3D.new()
	label.text = texte
	label.font_size = 48
	label.pixel_size = 0.005
	label.outline_size = 10
	label.double_sided = false
	label.position = place
	label.rotation.y = angle
	parent.add_child(label)


# La route, le mur d'enceinte et le portail par où Junior arrive.
func _entree() -> void:
	_boite(self, Vector3(0, 0.02, 17), Vector3(90, 0.04, 6), "3c3c40")
	_boite(self, Vector3(0, 0.03, 12.7), Vector3(90, 0.04, 2.4), "a89b88")
	_boite(self, Vector3(0, 0.025, 7), Vector3(4, 0.02, 9), "b09c80", false, 0.3)
	for x in [-10.25, 10.25]:
		_boite(self, Vector3(x, 0.85, 11), Vector3(15.5, 1.7, 0.3), "d6cdac", true)
	for x in [-2.7, 2.7]:
		_boite(self, Vector3(x, 1.45, 11), Vector3(0.6, 2.9, 0.6), "8c4a32", true)
	_boite(self, Vector3(0, 3.25, 11), Vector3(6.2, 0.7, 0.2), "e8e8e2")
	for face in [1.0, -1.0]:
		_ecrire(self, "LYCÉE TECHNIQUE THOMAS SANKARA", Vector3(0, 3.25, 11 + 0.12 * face), 0.0 if face > 0 else PI)
		var nom: Label3D = get_child(get_child_count() - 1)
		nom.modulate = Color("1c4f8a")
		nom.font_size = 66


func _terrain() -> void:
	for x in [-5.0, 5.0]:
		for z in [-1.5, 1.5]:
			_boite(self, TERRAIN + Vector3(x, 0.8, z), Vector3(0.1, 1.6, 0.1), "e8e8e2", true)
		_boite(self, TERRAIN + Vector3(x, 1.6, 0), Vector3(0.1, 0.1, 3.1), "e8e8e2")
	ballon = RigidBody3D.new()
	ballon.collision_layer = 4  # il ne bloque jamais Junior
	ballon.collision_mask = 1 | 2
	ballon.position = TERRAIN + Vector3(0, 0.3, 0)
	ballon.mass = 0.45
	ballon.linear_damp = 0.6
	var forme := CollisionShape3D.new()
	forme.shape = SphereShape3D.new()
	forme.shape.radius = 0.16
	ballon.add_child(forme)
	var rond := MeshInstance3D.new()
	rond.mesh = SphereMesh.new()
	rond.mesh.radius = 0.16
	rond.mesh.height = 0.32
	ballon.add_child(rond)
	add_child(ballon)


func _batiment_loin() -> void:
	_boite(self, Vector3(-40, 5, -48), Vector3(10, 10, 8), "6f93b8", true)
	_boite(self, Vector3(-31, 6, -52), Vector3(6, 12, 6), "9aa0a4", true)
	for etage in 4:
		_boite(self, Vector3(-40, 1.6 + etage * 2.4, -43.9), Vector3(9, 0.9, 0.1), "34485c")


func _drapeau(place: Vector3) -> void:
	_boite(self, place + Vector3(0, 4, 0), Vector3(0.1, 8, 0.1), "8a8f94", true)
	var toile := ShaderMaterial.new()  # vert, jaune, rouge en diagonale
	toile.shader = Shader.new()
	toile.shader.code = """shader_type spatial;
render_mode cull_disabled;
void fragment() {
	float d = UV.x + (1.0 - UV.y);
	ALBEDO = d < 0.75 ? vec3(0.0, 0.3, 0.1) : (d < 1.25 ? vec3(0.95, 0.7, 0.0) : vec3(0.65, 0.02, 0.02));
}"""
	var tissu := MeshInstance3D.new()
	tissu.mesh = QuadMesh.new()
	tissu.mesh.size = Vector2(1.5, 1.0)
	tissu.material_override = toile
	tissu.position = place + Vector3(0.8, 7.4, 0)
	add_child(tissu)


# Un modèle du pack, répété en un seul appel de dessin.
# matieres : une par surface du modèle.
func _semer(nom: String, transforms: Array[Transform3D], matieres: Array) -> void:
	var source: Node = load(MODELES % nom).instantiate()
	var modele: MeshInstance3D = source.find_children("*", "MeshInstance3D", true, false)[0]
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var maillage: Mesh = modele.mesh.duplicate()
	for i in maillage.get_surface_count():
		var fichier: String = matieres[mini(i, matieres.size() - 1)]
		maillage.surface_set_material(i, load("res://assets/foliage/Materials/%s.tres" % fichier))
	mm.mesh = maillage
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i, transforms[i] * Transform3D(modele.transform.basis, Vector3.ZERO))
	var lot := MultiMeshInstance3D.new()
	lot.multimesh = mm
	add_child(lot)
	source.free()


func _pose(x: float, z: float, echelle: float, angle := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, angle).scaled(Vector3.ONE * echelle), Vector3(x, 0, z))


func _vegetation() -> void:
	var arbres: Array[Transform3D] = []
	for a in [[9, -11, 1.25], [14, -14, 1.0], [2, -23, 0.7], [-19, -20, 0.95], [-25, -24, 0.8], [-13, -36, 0.9],
			[-7, -38, 1.0], [6, -44, 1.1], [-32, -30, 0.9], [20, -8, 0.9]]:
		arbres.append(_pose(a[0], a[1], a[2] * 1.25, a[0]))
		_boite(self, Vector3(a[0], 1.0, a[1]), Vector3(0.45, 2.0, 0.45), "6b4a32", true)
	_semer("Tree_Juniper_Regular", arbres, ["Bark", "Bark", "Foliage1"])
	_semer("Tree_Juniper_Dead", [_pose(-20, -28, 1.3)] as Array[Transform3D], ["Bark"])
	var buissons: Array[Transform3D] = []
	for p in [[-1, -2], [0, -1.4], [0.8, -2.6], [2.5, -5], [5, -8], [1, -11], [8, -6], [-9, -18], [-15, -16], [6, -15]]:
		buissons.append(_pose(p[0], p[1], 2.2 if p[1] > -4 else 1.7, p[0] * 2.0))
	_semer("Plant_JelloBush_Slim", buissons, ["JelloBush"])
