# Outils de décor communs aux chapitres.
extends Node3D

func _ciel_et_lumiere() -> void:
	var monde := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("8cb8db")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("a6a6a6")
	monde.environment = e
	add_child(monde)
	var soleil := DirectionalLight3D.new()
	soleil.rotation_degrees = Vector3(-50, -30, 0)
	soleil.shadow_enabled = true
	# Une seule carte d'ombre sur la courte distance utile : bien moins coûteux sur mobile.
	soleil.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	soleil.directional_shadow_max_distance = 18.0
	add_child(soleil)


# Un bloc solide posé sur sa base.
func _bloc(base: Vector3, taille: Vector3, couleur: Color, parent: Node3D = self) -> void:
	var corps := StaticBody3D.new()
	corps.position = base + Vector3(0, taille.y / 2, 0)
	parent.add_child(corps)
	_forme(corps, taille)
	_visuel(corps, Vector3.ZERO, taille, couleur)


func _forme(corps: StaticBody3D, taille: Vector3, position_locale := Vector3.ZERO) -> void:
	var collision := CollisionShape3D.new()
	var boite := BoxShape3D.new()
	boite.size = taille
	collision.shape = boite
	collision.position = position_locale
	corps.add_child(collision)


func _visuel(parent: Node3D, position_locale: Vector3, taille: Vector3, couleur: Color, mesh: PrimitiveMesh = null) -> void:
	var visuel := MeshInstance3D.new()
	if mesh == null:
		mesh = BoxMesh.new()
		mesh.size = taille
	visuel.mesh = mesh
	var matiere := StandardMaterial3D.new()
	matiere.albedo_color = couleur
	visuel.material_override = matiere
	visuel.position = position_locale
	parent.add_child(visuel)


