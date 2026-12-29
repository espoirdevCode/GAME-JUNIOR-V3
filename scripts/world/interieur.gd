# La maison vue de l'intérieur : murs, sols et meubles (packs low poly).
extends RefCounted

const PhysicsFactory = preload("res://scripts/physics/physics_factory.gd")
const MEUBLES := "res://assets/environment/meubles/%s.glb"
const CHEVET := "res://assets/environment/chambre/bed_table.fbx"
const TEXTURE := "res://assets/environment/maison/textures/%s.jpg"

var _c: Node3D  # le chapitre


func _init(chapitre: Node3D) -> void:
	_c = chapitre


func construire() -> void:
	_murs()
	_chambre()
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
	for x in [-5.5, 5.5]:
		_pan(Vector3(x, 0, 0), Vector3(0.2, 2.8, 8), "d8a86f", "crepi", 2.5)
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


func _chambre() -> void:
	meuble("bed", Vector3(3.8, 0, -2.75), 0.0, Vector3(1.2, 0.95, 1.0))
	_solide(Vector3(3.8, 0.25, -2.75), Vector3(2, 0.5, 2.2))
	_chevet(Vector3(2.45, 0, -3.62))
	meuble("table_lamp", Vector3(2.45, 0.62, -3.62), 0.0)
	meuble("wardrobe", Vector3(5.05, 0, -0.5), -PI / 2, Vector3.ONE, true)
	meuble("rug", Vector3(3.6, 0.005, -0.9), 0.0, Vector3(1.0, 1.0, 0.8))
	meuble("picture_frame", Vector3(3.8, 1.5, -3.87), 0.0, Vector3(1.3, 1.3, 1.0))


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
func _pan(base: Vector3, taille: Vector3, couleur: String, texture: String, motif: float) -> void:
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
