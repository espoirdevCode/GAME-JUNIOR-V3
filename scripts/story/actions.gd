# Les actions de Junior à la maison : l'eau du robinet, les toilettes, la danse,
# les chocs, et l'objet qu'on lui tend.
extends Node

const Fabrique = preload("res://scripts/characters/character_factory.gd")
const Interactif = preload("res://scripts/world/interactable.gd")

const REACTIONS := {
	"Maman": "Maman : Eh !!! Doucement, tu vas me renverser !",
	"Papa": "Papa : Hé !!! On ne court pas comme ça !",
	"Sarah": "Sarah : Aïe !!! Grand frère, mon pied !",
}
const CHOC_QUELQU_UN := "Junior : Oh ! Pardon, pardon !!!"
const CHOC_MUR := "Junior : Aïe !!! Ma tête !"
const LAVE_MAINS := "Junior (tout bas) : Aaah… ça rafraîchit !"
const SEAU_EN_MAIN := "Junior (tout bas) : D’abord, poser ce seau…"
const AUX_TOILETTES := "Junior (tout bas) : Pff… vite, on étouffe là-dedans !"
const MAMAN_DANSE := "Maman : Junior !!! L’école d’abord, la danse après !"

var occupe := false  # une action courte est en cours

var _c: Node3D  # le chapitre
var _maman_a_vu := false


func _init(chapitre: Node3D) -> void:
	_c = chapitre


func _ready() -> void:
	Interactif.creer(_c, _c.DEHORS + _c.Exterieur.ROBINET,
		func() -> String: return "E : se laver les mains", laver_les_mains, 1.4)
	_c._junior.choc.connect(_sur_choc)


# Junior pose le seau sous le bec, ouvre le robinet, attend, reprend le seau.
func remplir() -> void:
	var junior: CharacterBody3D = _c._junior
	var seau: Node3D = _c._objets["Seau"]
	var eau: Node3D = seau.get_child(1)
	var robinet: Vector3 = _c.DEHORS + _c.Exterieur.ROBINET
	_commencer()
	await junior.marcher_vers(robinet + Vector3(0.55, 0, 0.12), 0.5).finished
	_regarder(robinet)
	junior.porte_seau = false
	junior.play_action("pickup")
	seau.top_level = false
	seau.reparent(_c)
	await _glisser(seau, robinet + Vector3(-0.09, 0.2, 0), 0.4)
	await _pause(0.3)
	junior.play_action("interact")  # il tourne la poignée
	await _pause(0.4)
	_ouvrir(true)
	_c._murmurer(_c.ETAPES[_c._etape][2][0])
	eau.position.y = -0.12
	eau.show()
	var montee := create_tween()
	montee.tween_property(eau, "position:y", 0.1, 1.6)
	await montee.finished
	_ouvrir(false)
	junior.play_action("pickup")
	await _pause(0.4)
	seau.reparent(_c._main_gauche)
	seau.top_level = true
	junior.porte_seau = true
	_c._etape += 1
	_terminer()


func laver_les_mains() -> void:
	var junior: CharacterBody3D = _c._junior
	if junior.porte_seau:
		_c.annoncer(SEAU_EN_MAIN)
		return
	var robinet: Vector3 = _c.DEHORS + _c.Exterieur.ROBINET
	_commencer()
	await junior.marcher_vers(robinet + Vector3(0.35, 0, 0), 0.4).finished
	_regarder(robinet)
	junior.play_action("fix")
	await _pause(0.5)
	_ouvrir(true)
	_c._murmurer(LAVE_MAINS)
	await _pause(2.0)
	_ouvrir(false)
	_terminer()


# La porte s'ouvre, Junior entre, elle se ferme, puis il ressort.
func toilettes() -> void:
	var junior: CharacterBody3D = _c._junior
	if junior.porte_seau:
		_c.annoncer(SEAU_EN_MAIN)
		return
	_c._debut_scene()
	var m = _c._mise_en_scene
	var seuil: Vector3 = _c.DEHORS + _c.Exterieur.DOUCHE + Vector3(-1.7, 0, -0.2)
	var dedans := seuil + Vector3(0, 0.05, 1.5)
	m.cadrer(seuil + Vector3(-2.0, 2.0, -3.4), seuil + Vector3(0, 1.0, 0.8))
	_c._exterieur.ouvrir_toilettes(true)
	junior.global_position = seuil
	var marche: Tween = junior.marcher_vers(dedans, 1.3)
	await m.attendre(1.3)
	marche.kill()
	junior.global_position = dedans
	junior.jouer("idle")
	_c._exterieur.ouvrir_toilettes(false)
	await m.attendre(0.6)
	await m.attendre(_c._dire(AUX_TOILETTES))
	_c._exterieur.ouvrir_toilettes(true)
	await m.attendre(0.5)
	marche = junior.marcher_vers(seuil, 1.3)
	await m.attendre(1.3)
	marche.kill()
	junior.global_position = seuil
	junior.jouer("idle")
	junior.body.rotation.y = PI
	_c._exterieur.ouvrir_toilettes(false)
	_c._fin_scene()


func danser() -> void:
	var junior: CharacterBody3D = _c._junior
	junior.play_action("dance")
	if not _maman_a_vu and _c._etape < _c.ETAPES.size():
		_maman_a_vu = true
		await _pause(1.5)
		if junior.action == "dance":
			_c.annoncer(MAMAN_DANSE)


# Celui qui donne tend la main, puis l'objet passe dans celle de Junior.
func recevoir(cible: String) -> void:
	var pnj = _c._pnj[cible]
	var donneur: Node3D = pnj.get_parent()
	var main := Fabrique.main_droite(donneur)
	var cadeau := _cadeau(cible)
	pnj.geste = "interact"
	await get_tree().process_frame  # la main est placée à l'image suivante
	# Il sort de la main et se présente bien droit, face à la caméra.
	var devant := donneur.global_basis.z.normalized() * 0.4
	var haut := 0.9 if cible == "Sarah" else 1.15
	cadeau.global_position = main.global_position
	var place: Vector3 = donneur.global_position + devant + Vector3(0, haut, 0)
	var oeil := get_viewport().get_camera_3d().global_position - place
	cadeau.global_rotation = Vector3(PI / 2, atan2(oeil.x, oeil.z), 0)
	await _glisser(cadeau, place, 0.5)
	await _pause(0.9)
	_c._junior.play_action("interact")
	await _pause(0.3)
	pnj.geste = ""
	await _glisser(cadeau, _c._main.global_position, 0.35)
	_c._prendre(cadeau)
	await _pause(1.5)
	cadeau.queue_free()  # rangé dans la poche
	main.queue_free()


# Le dessin de Sarah (les quatre de la famille) ou le billet de Papa.
func _cadeau(cible: String) -> Node3D:
	if cible != "Sarah":
		return _c._objet(Vector3(0.18, 0.005, 0.09), Color("6fae6a"), Vector3.ZERO)
	var feuille: Node3D = _c._objet(Vector3(0.3, 0.008, 0.22), Color("f5f1e3"), Vector3.ZERO)
	var bonshommes := [["2f5d8a", 0.13], ["d6548a", 0.12], ["4f7a5d", 0.14], ["e8a33d", 0.08]]
	for i in bonshommes.size():
		var x := -0.105 + i * 0.07
		var haut: float = bonshommes[i][1]
		_c._visuel(feuille, Vector3(x, 0.007, 0.08 - haut / 2.0), Vector3(0.025, 0.004, haut), Color(bonshommes[i][0]))
		_c._visuel(feuille, Vector3(x, 0.007, 0.08 - haut - 0.018), Vector3(0.032, 0.004, 0.032), Color("5a3a28"))
	return feuille


func _sur_choc(obstacle: Node) -> void:
	if _c._cinema or _c._ligne >= 0:
		return
	if obstacle.name != "CollisionBody":
		_c.annoncer(CHOC_MUR)
		return
	var qui := String(obstacle.get_parent().name)
	_c.annoncer(REACTIONS.get(qui, CHOC_QUELQU_UN))


# Le filet d'eau et son bruit (le même que la pluie, en attendant mieux).
func _ouvrir(oui: bool) -> void:
	_c._exterieur.eau_robinet.couler(oui)
	_c._sons.robinet = oui


func _commencer() -> void:
	occupe = true
	_c._bloquer(true)


func _terminer() -> void:
	_c._bloquer(false)
	occupe = false


func _regarder(place: Vector3) -> void:
	var vers: Vector3 = place - _c._junior.global_position
	_c._junior.body.rotation.y = atan2(vers.x, vers.z)


func _glisser(objet: Node3D, vers: Vector3, duree: float) -> void:
	var tween := create_tween()
	tween.tween_property(objet, "global_position", vers, duree)
	await tween.finished


func _pause(secondes: float) -> void:
	await get_tree().create_timer(secondes).timeout
