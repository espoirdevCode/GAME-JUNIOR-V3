# Un taxi de Brazzaville : vert, toit blanc. Il roule le long de la route (axe x).
extends Node3D

const MODELE := preload("res://assets/ville/taxi/taxi.glb")
const PEINTURE := preload("res://assets/ville/taxi/taxi.png")
const LONGUEUR := 4.4

var vitesse := 0.0  # 0 : garé ; négatif : il roule vers -x
var bornes := 45.0


func _ready() -> void:
	var modele: Node3D = MODELE.instantiate()
	var matiere := StandardMaterial3D.new()
	matiere.albedo_texture = PEINTURE
	matiere.roughness = 0.45
	var boite := AABB()
	var premier := true
	for m: MeshInstance3D in modele.find_children("*", "MeshInstance3D", true, false):
		m.material_override = matiere
		var t := m.transform
		var parent := m.get_parent()
		while parent != modele:
			t = (parent as Node3D).transform * t
			parent = parent.get_parent()
		var b := t * m.mesh.get_aabb()
		boite = b if premier else boite.merge(b)
		premier = false
	# Le grand côté du modèle devient l'axe x, quel que soit son sens d'origine.
	var en_z := boite.size.z > boite.size.x
	var echelle := LONGUEUR / maxf(boite.size.x, boite.size.z)
	var pivot := Node3D.new()
	pivot.rotation.y = PI / 2 if en_z else 0.0
	add_child(pivot)
	modele.scale = Vector3.ONE * echelle
	var centre := boite.get_center() * echelle
	modele.position = Vector3(-centre.x, -boite.position.y * echelle, -centre.z)
	pivot.add_child(modele)
	var corps := AnimatableBody3D.new()
	corps.name = "CollisionTaxi"
	corps.sync_to_physics = false
	var forme := CollisionShape3D.new()
	var bloc := BoxShape3D.new()
	bloc.size = Vector3(LONGUEUR, 1.4, 1.8)
	forme.shape = bloc
	forme.position.y = 0.7
	corps.add_child(forme)
	add_child(corps)
	if vitesse < 0.0:
		rotation.y = PI


func _physics_process(delta: float) -> void:
	if vitesse == 0.0:
		return
	position.x += vitesse * delta
	if absf(position.x) > bornes:
		position.x = -signf(vitesse) * bornes
