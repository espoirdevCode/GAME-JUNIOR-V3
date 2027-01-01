# La parcelle de Junior et la rue : maison, clôture, cour, végétation, voisins.
# Toutes les positions sont locales ; l'origine est le pas de la porte d'entrée.
extends Node3D

const PhysicsFactory = preload("res://scripts/physics/physics_factory.gd")
const Vegetation = preload("res://scripts/world/vegetation.gd")
const Eau = preload("res://scripts/world/eau.gd")
const MAISONS := [Vector3(-26, 0, 36), Vector3(-13, 0, 37), Vector3(2, 0, 37.5), Vector3(17, 0, 36), Vector3(30, 0, 37),
	Vector3(-27, 0, 10), Vector3(-27, 0, -10), Vector3(29, 0, 8), Vector3(29, 0, -12), Vector3(-6, 0, -28), Vector3(12, 0, -28)]
const MAISON := "res://assets/environment/maison/maison.scn"
const TEXTURE := "res://assets/environment/maison/textures/%s.jpg"

const ROBINET := Vector3(-5.0, 0, 6.0)
const RUE_Z := 25.0
const DOUCHE := Vector3(-8.2, 0, 12.0)  # devant la porte de la douche

var _porte_douche: Node3D
var _porte_toilettes: Node3D
var vegetation: Vegetation
var eau_robinet: Eau

var _matieres := {}


func _ready() -> void:
	add_child((load(MAISON) as PackedScene).instantiate())
	_collisions_maison()
	_sol_et_rue()
	_cloture()
	_cour()
	_sanitaires()
	_vegetation()
	_voisins()
	vegetation.construire.call_deferred()  # après les arbres plantés par la ville


func _collisions_maison() -> void:
	_solide(Vector3(-2.2, 1.6, -5.0), Vector3(6.2, 3.2, 10.0))  # corps principal
	_solide(Vector3(3.6, 1.6, -3.25), Vector3(5.4, 3.2, 9.8))  # aile droite
	_solide(Vector3(3.8, 0.5, -9.3), Vector3(5.8, 1.0, 2.3))  # terrasse arrière
	_solide(Vector3(-0.75, 0.16, 1.1), Vector3(3.3, 0.32, 2.2))  # terrasse d'entrée
	_solide(Vector3(-1.9, 1.6, 1.35), Vector3(0.4, 3.2, 0.4), 2)  # pilier
	# Marche : une rampe invisible, que la capsule sait monter.
	var rampe := StaticBody3D.new()
	rampe.position = Vector3(-0.75, 0.16, 2.6)
	rampe.rotation.x = atan(0.32 / 0.8)
	add_child(rampe)
	PhysicsFactory.ajouter_boite(rampe, Vector3(3.3, 0.04, 0.87))


func _sol_et_rue() -> void:
	var sol := StaticBody3D.new()
	sol.position = Vector3(0, -0.5, 5)
	add_child(sol)
	PhysicsFactory.ajouter_boite(sol, Vector3(80, 1.0, 80))
	_plan(Vector3(0, -0.06, 10), Vector2(160, 160), _matiere("e3a578", "sable", 3.0))  # latérite
	_plan(Vector3(0, 0.015, 27), Vector2(90, 6), _matiere("b4724a", "sable", 3.0))  # la rue
	for x in [-30.0, -12.0, 14.0, 32.0]:  # poteaux électriques
		_cylindre(Vector3(x, 3.0, 30.4), 0.12, 6.0, _matiere("5a4636"))
		_boite(Vector3(x, 5.8, 30.4), Vector3(1.0, 0.08, 0.08), _matiere("3a2a20"))


func _cloture() -> void:
	var mur := _matiere("d9b98a", "crepi", 2.0)
	var chapeau := _matiere("8a3f2a")
	# [centre, taille] ; le portail reste ouvert entre x = 0,3 et x = 4,3.
	for pan in [[Vector3(-8.85, 0, 23), Vector3(18.3, 1.5, 0.2)], [Vector3(12.15, 0, 23), Vector3(15.7, 1.5, 0.2)],
			[Vector3(-18, 0, 1.5), Vector3(0.2, 1.5, 43)], [Vector3(20, 0, 1.5), Vector3(0.2, 1.5, 43)],
			[Vector3(1, 0, -20), Vector3(38, 1.5, 0.2)]]:
		var taille: Vector3 = pan[1]
		var centre: Vector3 = pan[0] + Vector3(0, taille.y / 2, 0)
		_boite(centre, taille, mur)
		_boite(pan[0] + Vector3(0, taille.y + 0.05, 0), Vector3(taille.x + 0.1, 0.1, taille.z + 0.1), chapeau)
		_solide(centre, taille)
	for x in [0.3, 4.3]:  # piliers et vantaux du portail, ouverts vers la cour
		_boite(Vector3(x, 1.0, 23), Vector3(0.45, 2.0, 0.45), mur)
		_solide(Vector3(x, 1.0, 23), Vector3(0.45, 2.0, 0.45))
		for i in 7:
			_boite(Vector3(x, 0.8, 22.6 - i * 0.28), Vector3(0.05, 1.5, 0.05), _matiere("2f5d8a"))
		for y in [0.3, 1.45]:
			_boite(Vector3(x, y, 21.76), Vector3(0.06, 0.07, 1.8), _matiere("2f5d8a"))


func _cour() -> void:
	# Robinet de cour.
	_boite(ROBINET + Vector3(-0.45, 0.5, 0), Vector3(0.22, 1.0, 0.22), _matiere("b8b0a4", "crepi", 1.0))
	_boite(ROBINET + Vector3(-0.22, 0.82, 0), Vector3(0.3, 0.05, 0.05), _matiere("8a8f96"))
	_boite(ROBINET + Vector3(0, 0.02, 0), Vector3(1.0, 0.05, 0.8), _matiere("9a948a", "crepi", 1.0))
	_solide(ROBINET + Vector3(-0.45, 0.5, 0), Vector3(0.22, 1.0, 0.22), 2)
	eau_robinet = Eau.new(0.75)
	eau_robinet.position = ROBINET + Vector3(-0.09, 0.8, 0)
	add_child(eau_robinet)
	# Corde à linge.
	for z in [3.0, 8.0]:
		_cylindre(Vector3(-11, 0.95, z), 0.05, 1.9, _matiere("5a4636"))
		_solide(Vector3(-11, 0.95, z), Vector3(0.12, 1.9, 0.12), 2)
	_boite(Vector3(-11, 1.85, 5.5), Vector3(0.015, 0.015, 5.0), _matiere("222222"))
	var linge := ["d6548a", "e8c21f", "9fd3e6", "f5f1e3", "4f7a5d"]
	for i in linge.size():
		_boite(Vector3(-11, 1.45, 3.6 + i * 0.95), Vector3(0.03, 0.75, 0.6), _matiere(linge[i]))
	# Banc sous l'arbre.
	_boite(Vector3(8.5, 0.45, 11), Vector3(0.45, 0.08, 1.8), _matiere("9a6a3c", "bois", 1.0))
	for z in [10.3, 11.7]:
		_boite(Vector3(8.5, 0.22, z), Vector3(0.4, 0.44, 0.1), _matiere("6b4a32"))
	_solide(Vector3(8.5, 0.25, 11), Vector3(0.45, 0.5, 1.8))
	# Foyer à charbon et marmite de Maman.
	_cylindre(Vector3(9, 0.2, 3), 0.28, 0.4, _matiere("3b3b3b"))
	_cylindre(Vector3(9, 0.55, 3), 0.34, 0.3, _matiere("8a8f96"))
	_solide(Vector3(9, 0.35, 3), Vector3(0.7, 0.7, 0.7))


# Petit bâtiment à toit plat : deux pièces carrées jumelles, portes côte à côte.
# Douche à gauche (x -8,2), toilettes à droite ; murs blanc gris, carreaux bleus.
func _sanitaires() -> void:
	var mur := _matiere("d8d9d6", "crepi", 2.0)
	var porte := _matiere("5c7486")
	var carreau := _matiere("3f78b5")
	var joint := _matiere("a9c6e3")
	var avant := DOUCHE.z + 0.6  # façade, tournée vers la maison
	var centre := DOUCHE.x - 0.85
	_boite(Vector3(centre, 2.46, avant + 0.85), Vector3(3.7, 0.14, 2.0), mur)  # toit plat
	_boite(Vector3(centre, 1.2, avant + 1.7), Vector3(3.5, 2.4, 0.12), mur)
	for x in [-1.7, 0.0, 1.7]:
		_boite(Vector3(centre + x, 1.2, avant + 0.85), Vector3(0.12, 2.4, 1.7), mur)
	for x in [DOUCHE.x, DOUCHE.x - 1.7]:
		_boite(Vector3(x, 0.03, avant + 0.85), Vector3(1.58, 0.05, 1.58), carreau)
		_boite(Vector3(x, 0.75, avant + 1.62), Vector3(1.58, 1.4, 0.03), carreau)
		for cote in [-0.77, 0.77]:
			_boite(Vector3(x + cote, 0.75, avant + 0.85), Vector3(0.03, 1.4, 1.58), carreau)
		for i in range(-2, 3):  # joints des carreaux
			_boite(Vector3(x + i * 0.32, 0.058, avant + 0.85), Vector3(0.015, 0.004, 1.58), joint)
			_boite(Vector3(x, 0.058, avant + 0.85 + i * 0.32), Vector3(1.58, 0.004, 0.015), joint)
		for cote in [-0.65, 0.65]:  # façade de part et d'autre de la porte
			_boite(Vector3(x + cote, 1.2, avant), Vector3(0.4, 2.4, 0.12), mur)
		_boite(Vector3(x, 2.22, avant), Vector3(0.9, 0.36, 0.12), mur)
		var charniere := Node3D.new()
		charniere.position = Vector3(x - 0.45, 0, avant)
		add_child(charniere)
		var battant := MeshInstance3D.new()
		var boite := BoxMesh.new()
		boite.size = Vector3(0.9, 2.0, 0.06)
		battant.mesh = boite
		battant.material_override = porte
		battant.position = Vector3(0.45, 1.02, 0)
		charniere.add_child(battant)
		if x == DOUCHE.x:
			_porte_douche = charniere
		else:
			_porte_toilettes = charniere
	_solide(Vector3(centre, 1.25, avant + 0.85), Vector3(3.55, 2.5, 1.8))


func ouvrir_douche(ouverte: bool) -> void:
	create_tween().tween_property(_porte_douche, "rotation:y", 1.7 if ouverte else 0.0, 0.5)


func ouvrir_toilettes(ouverte: bool) -> void:
	create_tween().tween_property(_porte_toilettes, "rotation:y", 1.7 if ouverte else 0.0, 0.5)


func _vegetation() -> void:
	vegetation = Vegetation.new()
	vegetation.name = "Vegetation"
	add_child(vegetation)
	for place in [Vector3(12, 0, 6), Vector3(-12, 0, 8), Vector3(-3, 0, -15.5), Vector3(15, 0, -15), Vector3(-14, 0, -8)]:
		_manguier(place)
	for place in [Vector3(-9, 0, 19), Vector3(12, 0, 19), Vector3(17, 0, 2), Vector3(-15, 0, 18)]:
		_palmier(place)
	for place in [Vector3(-15, 0, -16), Vector3(-13.5, 0, -16.5), Vector3(17, 0, -8), Vector3(16.5, 0, -6.3), Vector3(-16, 0, 13)]:
		_bananier(place)
	# La cour : haies le long de la clôture, massifs au pied des arbres, herbe.
	for bande in [Rect2(-17.7, -19.6, 1.2, 42), Rect2(18.5, -19.6, 1.2, 42), Rect2(-17.5, -19.7, 36.5, 1.2),
			Rect2(-17.5, 21.6, 15, 1.1), Rect2(5, 21.6, 14, 1.1)]:
		var metres := int(maxf(bande.size.x, bande.size.y))
		vegetation.semer("buisson", bande, metres / 3)
		vegetation.semer("fleur", bande, metres / 4)
		vegetation.semer("herbe", bande, metres)
	for centre in [Vector2(-11.5, 8), Vector2(11.7, 6), Vector2(-3, -15.5), Vector2(15, -15)]:
		var massif := Rect2(centre - Vector2.ONE * 1.6, Vector2.ONE * 3.2)
		vegetation.semer("plante", massif, 5)
		vegetation.semer("fleur", massif, 5)
		vegetation.semer("herbe", massif, 10)
	vegetation.semer("herbe", Rect2(-17, -19, 35, 41), 220)
	_alentours()


# Autour de la parcelle : plus de terre nue jusqu'à l'horizon.
func _alentours() -> void:
	var maisons: Array[Rect2] = [Rect2(-19, -21, 40, 45)]  # la parcelle, déjà plantée
	for p: Vector3 in MAISONS:
		maisons.append(Rect2(p.x - 4.8, p.z - 4.8, 9.6, 9.6))
	# Le long de la rue et des ruelles.
	for bande in [Rect2(-60, 31.8, 120, 2), Rect2(-60, 22, 40, 1.4), Rect2(22, 22, 40, 1.4),
			Rect2(-24.5, 31, 2.4, 12), Rect2(12.2, 31, 2.4, 12), Rect2(-95, 41.5, 190, 2.2)]:
		vegetation.semer("herbe", bande, int(bande.size.x * bande.size.y / 3.0), maisons)
		vegetation.semer("buisson", bande, int(bande.size.x / 6.0), maisons)
	# Les terrains vagues : arbres (avec leur tronc solide), buissons et herbe.
	for zone in [Rect2(-96, -32, 75, 53), Rect2(23, -32, 73, 53), Rect2(-20, -32, 42, 9),
			Rect2(-96, 32, 190, 10), Rect2(-96, 58, 30, 70), Rect2(48, 58, 48, 22), Rect2(-60, 96, 150, 38)]:
		var hectare: float = zone.size.x * zone.size.y
		for place in vegetation.semer("arbre", zone, int(hectare / 220.0), maisons):
			_tronc(place, 2.8, 0.45)
		for place in vegetation.semer("palmier", zone, int(hectare / 700.0), maisons):
			_tronc(place, 4.8, 0.35)
		vegetation.semer("buisson", zone, int(hectare / 130.0), maisons)
		vegetation.semer("herbe", zone, int(hectare / 22.0), maisons)


func _tronc(place: Vector3, hauteur: float, largeur: float) -> void:
	_solide(place + Vector3(0, hauteur / 2.0, 0), Vector3(largeur, hauteur, largeur), 2)


func _manguier(place: Vector3) -> void:
	vegetation.planter("arbre", place)
	_tronc(place, 2.8, 0.45)


func _palmier(place: Vector3) -> void:
	vegetation.planter("palmier", place)
	_tronc(place, 4.8, 0.35)


func _bananier(place: Vector3) -> void:
	vegetation.planter("petit_palmier", place)
	_tronc(place, 1.8, 0.3)


# Les maisons des voisins : soubassement, véranda, volets, toit débordant et,
# côté rue, un muret avec son ouverture.
func _voisins() -> void:
	var teintes := ["c9a06a", "8fb0b8", "d8c8a0", "b87a5a", "a8b890"]
	var socle := _matiere("8a7a68", "crepi", 2.0)
	var bois := _matiere("4a2d18")
	var cadre := _matiere("efe6d2")
	var volet := _matiere("2f5d8a")
	var poteau := _matiere("6b4a32")
	for i in MAISONS.size():
		var p: Vector3 = MAISONS[i]
		var face := -1.0 if p.z > 30 else 1.0  # côté de la façade
		var mur := _matiere(teintes[i % teintes.size()], "crepi", 2.5)
		var tole := _matiere("9aa4a8" if i % 3 else "9a5a40")
		_boite(p + Vector3(0, 0.2, 0), Vector3(7.2, 0.4, 5.2), socle)
		_boite(p + Vector3(0, 1.7, 0), Vector3(7, 2.6, 5), mur)
		_solide(p + Vector3(0, 1.5, 0), Vector3(7.2, 3.0, 5.2))
		var toit := PrismMesh.new()
		toit.size = Vector3(6.2, 1.5, 8.0)
		_maillage(toit, p + Vector3(0, 3.75, 0), tole).rotation.y = PI / 2
		var z := face * 2.5
		_boite(p + Vector3(-1.2, 1.45, z + face * 0.02), Vector3(1.15, 2.2, 0.04), cadre)
		_boite(p + Vector3(-1.2, 1.42, z + face * 0.05), Vector3(0.95, 2.05, 0.04), bois)
		for x in [1.4, -2.9]:
			_boite(p + Vector3(x, 1.75, z + face * 0.02), Vector3(1.0, 0.95, 0.04), cadre)
			_boite(p + Vector3(x, 1.75, z + face * 0.05), Vector3(0.82, 0.77, 0.03), _matiere("24303a"))
			for cote in [-0.68, 0.68]:
				_boite(p + Vector3(x + cote, 1.75, z + face * 0.06), Vector3(0.3, 0.95, 0.04), volet)
		_boite(p + Vector3(0, 0.42, z + face * 0.8), Vector3(7.2, 0.08, 1.6), socle)
		_boite(p + Vector3(0, 2.75, z + face * 0.85), Vector3(7.4, 0.08, 1.8), tole)
		for x in [-3.4, -0.2, 3.4]:
			_boite(p + Vector3(x, 1.55, z + face * 1.5), Vector3(0.12, 2.3, 0.12), poteau)
		if face < 0 and absf(p.x) < 32:
			for pan in [[-2.7, 2.2], [2.4, 2.8]]:
				var centre := Vector3(p.x + pan[0], 0.45, 31.7)
				_boite(centre, Vector3(pan[1], 0.9, 0.18), mur)
				_boite(centre + Vector3(0, 0.5, 0), Vector3(pan[1] + 0.1, 0.1, 0.26), socle)
				_solide(centre, Vector3(pan[1], 0.9, 0.18))
		vegetation.planter("buisson", p + Vector3(3.2, 0, face * 4.3))


func _plan(place: Vector3, taille: Vector2, matiere: Material) -> void:
	var plan := PlaneMesh.new()
	plan.size = taille
	_maillage(plan, place, matiere).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _boite(place: Vector3, taille: Vector3, matiere: Material) -> void:
	var boite := BoxMesh.new()
	boite.size = taille
	_maillage(boite, place, matiere)


func _cylindre(place: Vector3, rayon: float, hauteur: float, matiere: Material) -> void:
	var cylindre := CylinderMesh.new()
	cylindre.top_radius = rayon * 0.85
	cylindre.bottom_radius = rayon
	cylindre.height = hauteur
	cylindre.radial_segments = 8
	cylindre.rings = 1
	_maillage(cylindre, place, matiere)


func _maillage(maillage: Mesh, place: Vector3, matiere: Material) -> MeshInstance3D:
	var visuel := MeshInstance3D.new()
	visuel.mesh = maillage
	visuel.material_override = matiere
	visuel.position = place
	add_child(visuel)
	return visuel


func _solide(centre: Vector3, taille: Vector3, couche := 1) -> void:
	var corps := StaticBody3D.new()
	corps.collision_layer = couche
	corps.position = centre
	add_child(corps)
	PhysicsFactory.ajouter_boite(corps, taille)


func _matiere(couleur: String, texture := "", motif := 1.0) -> StandardMaterial3D:
	var cle := couleur + texture
	if not _matieres.has(cle):
		var matiere := StandardMaterial3D.new()
		matiere.albedo_color = Color(couleur)
		matiere.roughness = 0.95
		if texture != "":
			matiere.albedo_texture = load(TEXTURE % texture)
			matiere.uv1_triplanar = true
			matiere.uv1_world_triplanar = true
			matiere.uv1_scale = Vector3.ONE / motif
		_matieres[cle] = matiere
	return _matieres[cle]
