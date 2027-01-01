# La maison vue de l'intérieur : murs, sols et meubles (packs low poly).
extends RefCounted

const PhysicsFactory = preload("res://scripts/physics/physics_factory.gd")
const MEUBLES := "res://assets/environment/meubles/%s.glb"
const CHEVET := "res://assets/environment/chambre/bed_table.fbx"
const TEXTURE := "res://assets/environment/maison/textures/%s.jpg"

var _c: Node3D  # le chapitre
var _meubles_parents: Array[Node3D] = []
var _cloison: Node3D  # entre les deux chambres, abaissée quand elle cache Junior


func _init(chapitre: Node3D) -> void:
	_c = chapitre


func construire() -> void:
	_murs()
	_chambre_enfants()
	_chambre_parents()
	_cuisine()
	_salon()
	var lampe := OmniLight3D.new()  # lueur chaude, sans ombres
	lampe.position = Vector3(0, 2.6, -0.5)
	lampe.omni_range = 9.0
	lampe.light_energy = 0.55
	lampe.light_color = Color("ffd9a8")
	_c.add_child(lampe)


func _murs() -> void:
	_pan(Vector3(0, -0.2, 0), Vector3(11, 0.2, 8), "c99a72", "bois", 2.0)
	# Mur du fond, ouvert à l'emplacement de la porte (x de -4,35 à -3,25).
	_pan(Vector3(-4.925, 0, -4), Vector3(1.15, 2.8, 0.2), "e7c58e", "crepi", 2.5)
	_pan(Vector3(1.125, 0, -4), Vector3(8.75, 2.8, 0.2), "e7c58e", "crepi", 2.5)
	_pan(Vector3(-3.8, 2.1, -4), Vector3(1.1, 0.7, 0.2), "e7c58e", "crepi", 2.5)
	_pan(Vector3(-5.5, 0, 0), Vector3(0.2, 2.8, 8), "d8a86f", "crepi", 2.5)
	# L'aile des chambres, à droite : sol, fond, pignon.
	_pan(Vector3(7.75, -0.2, 0), Vector3(4.5, 0.2, 8), "c99a72", "bois", 2.0)
	_pan(Vector3(7.75, 0, -4), Vector3(4.5, 2.8, 0.2), "e7c58e", "crepi", 2.5)
	_pan(Vector3(10, 0, 0), Vector3(0.2, 2.8, 8), "d8a86f", "crepi", 2.5)
	# Mur du salon percé de deux portes : enfants (z -2,2) et parents (z 0).
	for pan in [[-3.35, 1.3], [-1.1, 1.2], [2.25, 3.5]]:
		_pan(Vector3(5.5, 0, pan[0]), Vector3(0.2, 2.8, pan[1]), "d8a86f", "crepi", 2.5)
	for z in [-2.2, 0.0]:
		_pan(Vector3(5.5, 2.1, z), Vector3(0.2, 0.7, 1.0), "d8a86f", "crepi", 2.5)
	_cloison = _pan(Vector3(7.75, 0, -0.9), Vector3(4.3, 2.8, 0.15), "e7c58e", "crepi", 2.5)
	# La chambre des parents reste fermée aussi côté caméra.
	_pan(Vector3(7.75, 0, 3.9), Vector3(4.5, 2.8, 0.15), "e7c58e", "crepi", 2.5)
	_pan(Vector3(2.1, 0, -3.5), Vector3(0.12, 1.9, 1.0), "b98a5c", "crepi", 2.5)  # cloison
	var devant := StaticBody3D.new()  # mur invisible côté caméra
	devant.position = Vector3(0, 1.4, 4)
	_c.add_child(devant)
	PhysicsFactory.ajouter_boite(devant, Vector3(11, 2.8, 0.2))
	# Fenêtre à volets.
	_c._visuel(_c, Vector3(1.0, 1.65, -3.89), Vector3(1.2, 0.9, 0.04), Color("a8d8f0"))
	for dx in [-0.78, 0.78]:
		_c._visuel(_c, Vector3(1.0 + dx, 1.65, -3.86), Vector3(0.34, 0.98, 0.04), Color("2f7a68"))
	_c._visuel(_c, Vector3(1.0, 1.65, -3.86), Vector3(0.05, 0.9, 0.04), Color("5a4636"))


# Junior et Sarah partagent la chambre : deux lits, un chevet entre les deux.
func _chambre_enfants() -> void:
	for x in [7.2, 9.3]:
		meuble("bed", Vector3(x, 0, -2.85), 0.0, Vector3(0.7, 0.95, 1.0))
		_solide(Vector3(x, 0.25, -2.85), Vector3(1.15, 0.5, 2.1))
	_c._visuel(_c, Vector3(9.3, 0.56, -2.4), Vector3(0.9, 0.04, 1.2), Color("d6548a"))  # pagne de Sarah
	_chevet(Vector3(8.25, 0, -3.62))
	meuble("table_lamp", Vector3(8.25, 0.62, -3.62), 0.0)
	meuble("rug", Vector3(6.6, 0.005, -1.7), 0.0, Vector3(0.7, 1.0, 0.6))
	meuble("picture_frame", Vector3(8.25, 1.6, -3.87), 0.0, Vector3(1.3, 1.3, 1.0))
	_lampe(Vector3(7.8, 2.4, -2.2))


func _chambre_parents() -> void:
	_meubles_parents.append(meuble("bed", Vector3(8.6, 0, 1.6), -PI / 2, Vector3(1.1, 0.95, 1.0)))
	_meubles_parents.append(meuble("wardrobe", Vector3(7.5, 0, -0.45), 0.0, Vector3.ONE, true))
	_lampe(Vector3(7.8, 2.4, 1.5))


func _lampe(place: Vector3) -> void:
	var lampe := OmniLight3D.new()
	lampe.position = place
	lampe.omni_range = 4.0
	lampe.light_energy = 0.45
	lampe.light_color = Color("ffd9a8")
	_c.add_child(lampe)


# La cloison entre la caméra et Junior s'abaisse : on ne le perd jamais de vue.
func decouper(camera: Camera3D, junior: Node3D) -> void:
	var cache := junior.global_position.x > 5.4 and junior.global_position.z < -0.9 \
		and junior.global_position.z > -6.0 and camera.global_position.z > -0.9
	var visuel := _cloison.get_child(_cloison.get_child_count() - 1) as MeshInstance3D
	var part := 0.12 if cache else 1.0
	visuel.scale.y = part
	visuel.position.y = -1.4 * (1.0 - part)
	for objet in _meubles_parents:
		objet.visible = not cache


func _cuisine() -> void:
	meuble("kitchen_counter", Vector3(-1.9, 0, -3.56), 0.0, Vector3.ONE, true)
	meuble("stove", Vector3(-0.9, 0, -3.56), 0.0, Vector3.ONE, true)
	meuble("fridge", Vector3(-0.15, 0, -3.52), 0.0, Vector3.ONE, true)
	meuble("wall_clock", Vector3(-2.6, 2.0, -3.87), 0.0, Vector3(1.4, 1.4, 1.0))
	meuble("dining_table", Vector3(0.2, 0, -0.6), 0.0, Vector3(0.875, 0.97, 0.89))
	_solide(Vector3(0.2, 0.375, -0.6), Vector3(1.4, 0.75, 0.8))
	_c._visuel(_c, Vector3(0.5, 0.87, -0.6), Vector3(0.4, 0.24, 0.18), Color("333333"))  # radio
	_c._chaise(Vector3(-1, 0, -0.6), PI / 2)
	_c._chaise(Vector3(1.4, 0, -0.6), -PI / 2)


func _salon() -> void:
	# L'ancien coin du lit devient un coin de repos.
	meuble("armchair", Vector3(4.6, 0, -3.3), -0.6, Vector3.ONE, true)
	meuble("picture_frame", Vector3(3.8, 1.5, -3.87), 0.0, Vector3(1.3, 1.3, 1.0))
	meuble("sofa", Vector3(4.95, 0, 1.9), -PI / 2, Vector3.ONE, true)
	meuble("coffee_table", Vector3(3.75, 0, 1.9), PI / 2, Vector3.ONE, true)
	meuble("rug", Vector3(3.9, 0.008, 1.9), PI / 2, Vector3(1.0, 1.0, 1.0))
	meuble("tv_stand", Vector3(-5.15, 0, 1.3), PI / 2, Vector3.ONE, true)
	meuble("bookshelf", Vector3(-5.22, 0, -2.5), PI / 2, Vector3.ONE, true)
	meuble("potted_plant", Vector3(5.05, 0, 3.4), 0.0, Vector3.ONE, true)
	meuble("potted_plant", Vector3(-5.05, 0, 3.4), 1.0, Vector3.ONE, true)


func meuble(nom: String, place: Vector3, angle: float, echelle := Vector3.ONE, solide := false) -> Node3D:
	var objet: Node3D = (load(MEUBLES % nom) as PackedScene).instantiate()
	objet.name = nom
	objet.position = place
	objet.rotation.y = angle
	objet.scale = echelle
	_c.add_child(objet)
	if solide:
		var volume := AABB()
		var premier := true
		for maillage: MeshInstance3D in objet.find_children("*", "MeshInstance3D", true, false):
			var boite := objet.global_transform.affine_inverse() * maillage.global_transform * maillage.get_aabb()
			volume = boite if premier else volume.merge(boite)
			premier = false
		var corps := StaticBody3D.new()
		corps.position = place
		corps.rotation.y = angle
		_c.add_child(corps)
		PhysicsFactory.ajouter_boite(corps, volume.size * echelle, volume.get_center() * echelle)
	return objet


func _chevet(place: Vector3) -> void:
	var chevet: Node3D = (load(CHEVET) as PackedScene).instantiate()
	chevet.position = place
	_c.add_child(chevet)
	var bois := StandardMaterial3D.new()
	bois.albedo_color = Color("9a6a3c")
	for maillage: MeshInstance3D in chevet.find_children("*", "MeshInstance3D", true, false):
		maillage.material_override = bois
	_solide(place + Vector3(0, 0.31, 0), Vector3(0.44, 0.62, 0.38))


func _solide(centre: Vector3, taille: Vector3) -> void:
	var corps := StaticBody3D.new()
	corps.position = centre
	_c.add_child(corps)
	PhysicsFactory.ajouter_boite(corps, taille)


# Mur ou sol texturé, solide, posé sur sa base.
func _pan(base: Vector3, taille: Vector3, couleur: String, texture: String, motif: float) -> StaticBody3D:
	var matiere := StandardMaterial3D.new()
	matiere.albedo_color = Color(couleur)
	matiere.albedo_texture = load(TEXTURE % texture)
	matiere.uv1_triplanar = true
	matiere.uv1_world_triplanar = true
	matiere.uv1_scale = Vector3.ONE / motif
	var corps := StaticBody3D.new()
	corps.position = base + Vector3(0, taille.y / 2, 0)
	_c.add_child(corps)
	PhysicsFactory.ajouter_boite(corps, taille)
	var visuel := MeshInstance3D.new()
	var boite := BoxMesh.new()
	boite.size = taille
	visuel.mesh = boite
	visuel.material_override = matiere
	corps.add_child(visuel)
	return corps
