# Junior a refusé d'aller chercher l'eau : Maman appelle Papa et Sarah.
# S'excuser : l'histoire continue. Se défendre : la partie est terminée.
extends Node

const BoutonTactile = preload("res://scripts/ui/touch_button.gd")

const PLACES := {
	"Junior": Vector3(-1.2, 0.02, -1.25),
	"Maman": Vector3(-1.5, 0, -2.55),
	"Papa": Vector3(-2.7, 0, -1.7),
	"Sarah": Vector3(0.1, 0, -1.9),
}
const DEBUT := [
	"Junior : Non, pas cette fois, Maman !!!",
	"Maman : Pardon ?!!! Tu deviens impoli, Junior !",
	"Maman : Papa ! Sarah ! Venez voir ça !!!",
]
const GRONDE := [
	"Maman : Sarah, ne suis surtout pas l’exemple de ton frère !",
	"Sarah : Oui, Maman…",
	"Papa : Junior !!! C’est comme ça qu’on parle à ta mère ?!",
]
const CHOIX := {
	"question": "Junior (tout bas) : Aïe… Papa est vraiment fâché.",
	"options": [
		{"texte": "S’excuser.", "famille": 10, "reputation": -5, "suite": [
			"Junior : Pardon, Maman… J’y vais tout de suite.",
			"Papa : Et que ça ne se reproduise plus !",
			"Maman : Allez, file ! Le seau est devant la porte !"]},
		{"texte": "Se défendre !", "famille": -30, "reputation": 5, "fin": true, "suite": [
			"Junior : Mais c’est toujours moi ! Toujours moi !!!",
			"Papa : Tu oses me répondre ?!!!"]},
	],
}

var _chapitre: Node3D


func _init(chapitre: Node3D) -> void:
	_chapitre = chapitre


# Renvoie false si la partie est terminée.
func jouer() -> bool:
	var m = _chapitre._mise_en_scene
	var sarah: Node3D = _chapitre._pnj["Sarah"].get_parent()
	var sarah_avant := sarah.global_transform
	for ligne: String in DEBUT:
		await _dire(ligne)
	await m.fondu(1.0, 0.3)
	_chapitre._presenter_papa(true)
	for nom: String in PLACES:
		if nom != "Junior":
			_chapitre._pnj[nom].set_physics_process(false)
			_animer(nom, "idle")
		_corps(nom).global_position = PLACES[nom]
	for nom: String in PLACES:
		_regarder(nom, "Maman" if nom == "Junior" else "Junior")
	m.cadrer(Vector3(0.7, 2.3, 1.6), Vector3(-1.4, 0.9, -2.0))
	await m.fondu(0.0, 0.3)
	for ligne: String in GRONDE:
		await _dire(ligne)

	var option: Dictionary = await _chapitre._choisir(CHOIX)
	for ligne: String in option["suite"]:
		await _dire(ligne)
	if option.get("fin", false):
		await _fin_de_partie()
		return false

	await m.fondu(1.0, 0.3)
	_chapitre._presenter_papa(false)
	var papa := _corps("Papa")
	papa.global_position = _chapitre.POINTS["Papa"]
	papa.rotation.y = PI
	sarah.global_transform = sarah_avant
	for nom: String in ["Maman", "Sarah"]:
		_chapitre._pnj[nom].set_physics_process(true)
	m.cadrer(Vector3(0.7, 2.3, 1.6), Vector3(-1.4, 0.9, -2.0))
	await m.fondu(0.0, 0.3)
	return true


func _corps(nom: String) -> Node3D:
	return _chapitre._junior if nom == "Junior" else _chapitre._pnj[nom].get_parent()


func _regarder(nom: String, cible: String) -> void:
	var vers := _corps(cible).global_position - _corps(nom).global_position
	var modele: Node3D = _chapitre._junior.body if nom == "Junior" else _corps(nom)
	modele.global_rotation.y = atan2(vers.x, vers.z)


func _animer(nom: String, animation: String) -> void:
	if nom == "Junior":
		_chapitre._junior.jouer(animation)
	else:
		(_corps(nom).get_node("Animation") as AnimationPlayer).play("jeu/" + animation)


# Celui qui parle fait le geste de parler.
func _dire(ligne: String) -> void:
	var qui := ligne.get_slice(" ", 0)
	_animer(qui, "talk")
	await _chapitre._mise_en_scene.attendre(_chapitre._dire(ligne))
	_animer(qui, "idle")


# Sobre : on ne montre rien, l'écran devient noir.
func _fin_de_partie() -> void:
	var m = _chapitre._mise_en_scene
	await m.fondu(1.0, 0.8)
	m.voile(1.0)
	_chapitre._sons.taire()
	_chapitre._dialogue.text = ""
	_chapitre._objectif.text = ""
	_chapitre._jauges.hide()
	m.titre("Partie terminée", "La colère a tout emporté. Junior n’est pas allé à l’école.")
	var rejouer := BoutonTactile.new()
	rejouer.text = "Rejouer la partie"
	rejouer.custom_minimum_size = Vector2(240, 64)
	rejouer.pressed.connect(func() -> void: get_tree().reload_current_scene())
	_chapitre._objectif.get_parent().add_child(rejouer)
	rejouer.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 100)
