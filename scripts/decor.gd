# Outils de décor communs aux chapitres.
extends Node3D

const Ciel3D = preload("res://addons/sky_3d/src/Sky3D.gd")
const Meteo = preload("res://scripts/environment/weather_controller.gd")

var ciel  # Sky3D : seul propriétaire du WorldEnvironment, du soleil et de la lune
var meteo: Node3D


func _ciel_et_lumiere(heure := 7.4) -> void:
	ciel = Ciel3D.new()
	add_child(ciel)
	# Réglages économes (cible : Intel HD 620, Android).
	ciel.sky_radiance_size = Sky.RADIANCE_SIZE_64
	ciel.detailed_reflections = false
	ciel.update_interval = 0.1
	ciel.minutes_per_day = 240.0  # une heure de jeu toutes les 10 minutes
	ciel.current_time = heure
	ciel.tod.latitude = deg_to_rad(-4.27)  # Brazzaville
	ciel.tod.longitude = deg_to_rad(15.27)
	ciel.tod.utc = 1.0
	ciel.sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	ciel.sun.directional_shadow_max_distance = 24.0
	ciel.moon.shadow_enabled = false
	# Ambiance : ciel et teinte neutre mêlés, sinon l'aube noircit les ombres.
	ciel.sky_contribution = 0.35
	ciel.ambient_energy = 1.0
	ciel.tonemap_exposure = 0.85
	ciel.environment.ambient_light_color = Color("c9c4c0")
	meteo = Meteo.new()
	meteo.ciel = ciel
	add_child(meteo)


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
