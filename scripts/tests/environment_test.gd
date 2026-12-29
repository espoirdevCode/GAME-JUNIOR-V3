# Scène de test isolée : ciel Sky3D + météo. 1-5 : météo, A : auto,
# flèches gauche/droite : heure, Espace : pause du temps. Boutons tactiles.
extends Node3D

const Ciel3D = preload("res://addons/sky_3d/src/Sky3D.gd")
const Meteo = preload("res://scripts/environment/weather_controller.gd")

var ciel
var meteo
var _infos := Label.new()


func _ready() -> void:
	ciel = Ciel3D.new()
	add_child(ciel)
	# Réglages économes (cible : Intel HD 620, Android).
	ciel.sky_radiance_size = 1  # Sky.RADIANCE_SIZE_64
	ciel.detailed_reflections = false
	ciel.update_interval = 0.1
	ciel.minutes_per_day = 10.0
	ciel.current_time = 8.0
	# Brazzaville : position du soleil et fuseau.
	ciel.tod.latitude = deg_to_rad(-4.27)
	ciel.tod.longitude = deg_to_rad(15.27)
	ciel.tod.utc = 1.0
	meteo = Meteo.new()
	meteo.ciel = ciel
	add_child(meteo)
	_decor()
	_interface()


func _decor() -> void:
	_bloc(Vector3(0, -0.1, 0), Vector3(40, 0.2, 40), Color("9a6a48"))
	_bloc(Vector3(-3, 1.4, -6), Vector3(5, 2.8, 3), Color("d9a566"))
	_bloc(Vector3(4, 0.75, -4), Vector3(1.5, 1.5, 1.5), Color("7a4a24"))
	var camera := Camera3D.new()
	camera.position = Vector3(0, 2.5, 6)
	camera.rotation_degrees.x = 8
	add_child(camera)


func _bloc(place: Vector3, taille: Vector3, couleur: Color) -> void:
	var visuel := MeshInstance3D.new()
	var boite := BoxMesh.new()
	boite.size = taille
	var matiere := StandardMaterial3D.new()
	matiere.albedo_color = couleur
	boite.material = matiere
	visuel.mesh = boite
	visuel.position = place
	add_child(visuel)


func _interface() -> void:
	var calque := CanvasLayer.new()
	add_child(calque)
	var colonne := VBoxContainer.new()
	colonne.position = Vector2(16, 16)
	calque.add_child(colonne)
	colonne.add_child(_infos)
	var ligne := HBoxContainer.new()
	colonne.add_child(ligne)
	for nom: String in Meteo.PROFILS:
		_bouton(ligne, nom.capitalize(), meteo.changer_meteo.bind(nom))
	var ligne2 := HBoxContainer.new()
	colonne.add_child(ligne2)
	_bouton(ligne2, "-1 h", _avancer.bind(-1.0))
	_bouton(ligne2, "+1 h", _avancer.bind(1.0))
	_bouton(ligne2, "Auto", func(): meteo.automatique = not meteo.automatique)


func _bouton(parent: Control, texte: String, action: Callable) -> void:
	var bouton := Button.new()
	bouton.text = texte
	bouton.focus_mode = Control.FOCUS_NONE
	bouton.custom_minimum_size = Vector2(120, 56)
	bouton.pressed.connect(action)
	parent.add_child(bouton)


func _avancer(heures: float) -> void:
	ciel.current_time = fposmod(ciel.current_time + heures, 23.999)


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed or event.echo:
		return
	var rang: int = event.physical_keycode - KEY_1
	if rang >= 0 and rang < Meteo.PROFILS.size():
		meteo.changer_meteo(Meteo.PROFILS.keys()[rang])
	elif event.physical_keycode == KEY_LEFT:
		_avancer(-1.0)
	elif event.physical_keycode == KEY_RIGHT:
		_avancer(1.0)
	elif event.physical_keycode == KEY_A:
		meteo.automatique = not meteo.automatique
	elif event.physical_keycode == KEY_SPACE:
		ciel.game_time_enabled = not ciel.game_time_enabled


func _process(_delta: float) -> void:
	_infos.text = "%02d:%02d  |  %s%s  |  %d FPS" % [int(ciel.current_time), int(fmod(ciel.current_time, 1.0) * 60),
		meteo.meteo, "  (auto)" if meteo.automatique else "", Engine.get_frames_per_second()]
