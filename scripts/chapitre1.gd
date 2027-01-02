# Chapitre 1 : « Le réveil ». De la chambre à la rue, avec cinématiques.
# Deux zones : l'intérieur (à l'origine) et la parcelle (décalée de DEHORS).
extends "res://scripts/decor.gd"

const Junior = preload("res://scripts/junior.gd")
const Fabrique = preload("res://scripts/characters/character_factory.gd")
const PhysicsFactory = preload("res://scripts/physics/physics_factory.gd")
const Objets = preload("res://scripts/world/house_objects.gd")
const Interactif = preload("res://scripts/world/interactable.gd")
const BoutonTactile = preload("res://scripts/ui/touch_button.gd")

const Interieur = preload("res://scripts/world/interieur.gd")
const Exterieur = preload("res://scripts/world/exterieur.gd")
const Pnj = preload("res://scripts/characters/pnj.gd")
const Cinema = preload("res://scripts/story/cinema.gd")
const PLACE_TELE := Vector3(4.45, 0.1, 1.9)  # sur le canapé, face à la télé
const Ville = preload("res://scripts/world/ville.gd")
const Sons = preload("res://scripts/story/sons.gd")
const Chemin = preload("res://scripts/world/chemin.gd")
const Jauges = preload("res://scripts/story/jauges.gd")
const Choix = preload("res://scripts/story/choix.gd")
const Dispute = preload("res://scripts/story/dispute.gd")
const Suivi = preload("res://scripts/story/suivi.gd")
const Quartier = preload("res://scripts/world/quartier.gd")
const Actions = preload("res://scripts/story/actions.gd")
const HABITANTS := Quartier.HABITANTS

const DEHORS := Vector3(0, 0, 300)  # hors de portée de la caméra intérieure
const SEUIL := Vector3(-3.8, 0, -4)  # porte vue de l'intérieur

# Positions des personnages, objets et lieux de l'histoire.
const POINTS := {
	"Chemise": Vector3(6.9, 0.62, -2.0),
	"Maman": Vector3(-1.4, 0, -2.55),  # dans la cuisine, devant le plan de travail
	"Seau": DEHORS + Vector3(0.7, 0.16, 3.8),  # vide, au pied du perron
	"Robinet": DEHORS + Exterieur.ROBINET,
	"Douche": DEHORS + Exterieur.DOUCHE,
	"Sarah": DEHORS + Vector3(3.0, 0, 9.0),
	"Papa": DEHORS + Vector3(0.2, 0, 19.5),
	"Rue": DEHORS + Vector3(2.3, 0, Exterieur.RUE_Z),
}
const TRAJET_SARAH: Array[Vector3] = [DEHORS + Vector3(3.0, 0, 9.0), DEHORS + Vector3(6.0, 0, 13.5),
	DEHORS + Vector3(1.0, 0, 15.0), DEHORS + Vector3(-2.5, 0, 9.5)]
# [objectif, cible, répliques, geste]. Un PNJ pour cible : conversation filmée.
# Sinon, Junior agit et murmure : le joueur garde la main.
# Dans une conversation, un dictionnaire à la place d'une réplique est un choix.
const ETAPES := [
	["Va voir Maman à la cuisine", "Maman", [
		"Maman : Te voilà enfin ! Va chercher de l’eau dehors pour te laver !",
		{"question": "Junior (tout bas) : Encore la corvée d’eau…", "options": [
			{"texte": "C’est relou, mais je dois obéir.", "famille": 10, "reputation": -5, "suite": [
				"Junior : Maintenant, Maman ?!",
				"Maman : Non, l’année prochaine ! Le seau est devant la porte, vite !"]},
			{"texte": "Non, pas cette fois !", "famille": -20, "reputation": 10, "dispute": true},
		]}], ""],
	["Prends le seau vide, dehors", "Seau", [
		"Junior (tout bas) : Vide, évidemment…"], "prendre"],
	["Remplis le seau au robinet", "Robinet", [
		"Junior (tout bas) : Allez, coule ! Je vais être en retard !"], "remplir"],
	["Va te laver à la douche", "Douche", [
		"Junior (tout bas) : Aïe aïe aïe ! Elle est glacée !"], "laver"],
	["Mets ta chemise, dans la chambre", "Chemise", [
		"Junior (tout bas) : Voilà. Propre… et beau, en plus !"], "habiller"],
	["Retourne voir Maman", "Maman", [
		"Maman : Ah ! Là, tu ressembles à un élève !",
		"Junior : J’ai toujours été beau, Maman !",
		"Maman : C’est ça ! Ta sœur t’attend dans la cour !",
		"Maman : Et après, va au portail : ton père veut te voir !"], ""],
	["Retrouve Sarah dans la cour", "Sarah", [
		"Sarah : Grand frère ! Regarde mon dessin, c’est nous quatre !",
		"Junior : Wouah ! Mais pourquoi je suis aussi grand ?",
		"Sarah : Parce que tu es mon grand frère ! Tu m’aides ce soir ?",
		{"question": "Junior (tout bas) : Ce soir, les autres jouent au foot…", "options": [
			{"texte": "Oui, je vais l’aider.", "famille": 15, "reputation": -5, "suite": [
				"Junior : Oui, promis !"]},
			{"texte": "Non, j’ai mieux à faire.", "famille": -20, "reputation": 10, "suite": [
				"Junior : Non, pas ce soir. Débrouille-toi !",
				"Sarah : Tu deviens méchant… Avant, tu m’aidais toujours."]},
		]}], "recevoir"],
	["Parle à Papa au portail", "Papa", [
		"Papa : Junior ! Approche. Tiens, pour le transport.",
		"Junior : Merci, Papa !",
		"Papa : Cette année, ta place, il faudra la mériter !",
		"Papa : Et choisis bien tes amis."], "recevoir"],
	["Sors dans la rue, direction l’école", "Rue", [], ""],
]
const ETAPE_PAPA := 6  # Papa n'arrive au portail qu'après la demande de Maman
# Ce que Sarah lance quand Junior s'approche en dehors de son étape.
const APPELS := ["Grand frère ! Regarde-moi !", "Tu joues avec moi ?", "Maman te cherche !", "J’ai fait un dessin… après !"]

var _junior: CharacterBody3D
var _etape := 0
var _ligne := -1  # -1 : aucun dialogue ouvert
var _objectif: Label
var _dialogue: Label
var _fleche: Label3D


var _objets := {}
var _main: BoneAttachment3D
var _main_gauche: BoneAttachment3D  # celle qui porte le seau
var _cinema := true
var _joystick_touch_index := -1  # -1 : libre, -2 : souris, sinon index du doigt
var _maison: Objets
var _interieur: Interieur
var _exterieur: Node3D
var _mise_en_scene: Cinema
var _dehors := false
var _transition := false
var _pnj := {}  # nom -> comportement
var _bulle: Label3D
var _appel := 0
var _commandes: Array[Control] = []  # masquées pendant les scènes
var _bouton_action: Button
var _termine := false
var _message := ""
var _message_fin := 0
var _sons: Sons
var _suivante := false  # le joueur veut la réplique suivante
var _jauges: Jauges
var _choix: Choix
var _dispute: Dispute
var _suivi: Suivi
var _actions: Actions


func _ready() -> void:
	_ciel_et_lumiere()
	_sons = Sons.new()
	add_child(_sons)
	meteo._eclairs.tonnerre.connect(_sons.jouer.bind("tonnerre_loin"))
	_interieur = Interieur.new(self)
	_interieur.construire()
	_exterieur = Exterieur.new()
	_exterieur.position = DEHORS
	_exterieur.hide()
	add_child(_exterieur)
	_maison = Objets.new(self)
	_maison.construire()
	_personnages()
	_entree_maison()
	_mise_en_scene = Cinema.new()
	add_child(_mise_en_scene)
	_mise_en_scene.bouton_passer(BoutonTactile.new())
	_aide()
	_jauges = Jauges.new()
	add_child(_jauges)
	_choix = Choix.new()
	add_child(_choix)
	_dispute = Dispute.new(self)
	add_child(_dispute)
	_suivi = Suivi.new(self)
	add_child(_suivi)
	_actions = Actions.new(self)
	add_child(_actions)
	_jauges.hide()  # elles apparaissent après l'ouverture
	_cinematique()


func _chaise(place: Vector3, angle: float) -> void:
	# Une chaise est un véritable corps physique : ses formes de collision
	# correspondent aux éléments visibles et suivent son orientation.
	var chaise := RigidBody3D.new()
	chaise.name = "Chaise"
	chaise.position = place
	chaise.rotation.y = angle
	chaise.mass = 4.0
	chaise.gravity_scale = 1.0
	chaise.linear_damp = 2.0
	chaise.angular_damp = 5.0
	chaise.axis_lock_angular_x = true
	chaise.axis_lock_angular_z = true
	chaise.continuous_cd = true
	chaise.collision_layer = 1
	chaise.collision_mask = 1
	var materiau := PhysicsMaterial.new()
	materiau.friction = 0.65
	materiau.bounce = 0.0
	chaise.physics_material_override = materiau
	chaise.add_to_group("chaise")
	add_child(chaise)

	var siege := Vector3(0.45, 0.07, 0.45)
	var dossier := Vector3(0.45, 0.6, 0.06)
	PhysicsFactory.ajouter_boite(chaise, siege, Vector3(0, 0.42, 0))
	PhysicsFactory.ajouter_boite(chaise, dossier, Vector3(0, 0.75, -0.2))

	for x in [-0.18, 0.18]:
		for z in [-0.18, 0.18]:
			PhysicsFactory.ajouter_boite(
				chaise,
				Vector3(0.06, 0.4, 0.06),
				Vector3(x, 0.2, z)
			)

	var modele: Node3D = (load(Interieur.MEUBLES % "dining_chair") as PackedScene).instantiate()
	chaise.add_child(modele)


func _objet(taille: Vector3, couleur: Color, place: Vector3) -> Node3D:
	var objet := Node3D.new()
	objet.position = place
	add_child(objet)
	_visuel(objet, Vector3.ZERO, taille, couleur)
	return objet


func _personnages() -> void:
	_junior = Junior.new()
	add_child(_junior)
	_main = Fabrique.main_droite(_junior.body)
	_main_gauche = Fabrique.main_droite(_junior.body)
	_main_gauche.bone_name = "LeftHand"
	Fabrique.porter_haut(_junior.body, false)  # la chemise est sur le lit
	_objets["Chemise"] = _objet(Vector3(0.45, 0.08, 0.35), Color("282b4e"), POINTS["Chemise"])
	_objets["Seau"] = _seau(POINTS["Seau"])
	_bulle = Label3D.new()
	_bulle.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_bulle.font_size = 40
	_bulle.outline_size = 12
	_bulle.hide()
	add_child(_bulle)
	for nom: String in ["Maman", "Sarah", "Papa"]:
		var modele := Fabrique.creer(nom)
		modele.position = POINTS[nom]
		if nom in ["Papa", "Maman"]:
			modele.rotation.y = PI  # Papa regarde la maison, Maman sa cuisine
		# L'enveloppe physique est indépendante du squelette et de ses os.
		var corps := AnimatableBody3D.new()
		corps.name = "CollisionBody"
		corps.sync_to_physics = false
		PhysicsFactory.ajouter_capsule(corps, 0.24, 1.65, Vector3(0, 0.825, 0))
		modele.add_child(corps)
		add_child(modele)
		var comportement := Pnj.new()
		comportement.junior = _junior
		if nom == "Sarah":
			comportement.trajet = TRAJET_SARAH
		modele.add_child(comportement)
		_pnj[nom] = comportement
		var etiquette := Label3D.new()
		etiquette.text = nom
		etiquette.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		etiquette.position = Vector3(0, 2.0 if nom != "Sarah" else 2.15, 0)
		modele.add_child(etiquette)
	_pnj["Sarah"].approche.connect(_sarah_parle)
	_presenter_papa(false)
	Quartier.peupler(_exterieur, _junior, _saluer)
	var ville := Ville.new()
	ville.name = "Ville"
	ville.parcelle = _exterieur
	_exterieur.add_child(ville)


# Un vrai seau : évasé, ouvert, avec son anse.
func _seau(place: Vector3) -> Node3D:
	var seau := Node3D.new()
	seau.position = place
	add_child(seau)
	var forme := CylinderMesh.new()
	forme.top_radius = 0.18
	forme.bottom_radius = 0.13
	forme.height = 0.3
	forme.cap_top = false
	_visuel(seau, Vector3.ZERO, Vector3.ZERO, Color("3a6ea5"), forme)
	((seau.get_child(0) as MeshInstance3D).material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	var eau := CylinderMesh.new()
	eau.top_radius = 0.165
	eau.bottom_radius = 0.165
	eau.height = 0.02
	_visuel(seau, Vector3(0, 0.1, 0), Vector3.ZERO, Color("7ec8e8"), eau)
	(seau.get_child(1) as Node3D).hide()  # vide
	for i in 8:  # anse en arc, d'un bord à l'autre
		var a := PI * i / 8.0
		var b := PI * (i + 1) / 8.0
		var p := Vector3(cos(a) * 0.18, 0.15 + sin(a) * 0.16, 0)
		var q := Vector3(cos(b) * 0.18, 0.15 + sin(b) * 0.16, 0)
		_visuel(seau, (p + q) / 2.0, Vector3(p.distance_to(q) + 0.01, 0.02, 0.02), Color("2a2a2a"))
		(seau.get_child(seau.get_child_count() - 1) as Node3D).rotation.z = atan2(q.y - p.y, q.x - p.x)
	return seau


func _presenter_papa(present: bool) -> void:
	var papa: Node3D = _pnj["Papa"].get_parent()
	papa.visible = present
	(_pnj["Papa"] as Node).set_physics_process(present)
	for forme: CollisionShape3D in papa.get_node("CollisionBody").find_children("*", "CollisionShape3D", true, false):
		forme.disabled = not present


# Sarah s'arrête et parle dès que Junior s'approche.
func _sarah_parle() -> void:
	if _cinema or _ligne >= 0:
		return
	if _etape < ETAPES.size() and ETAPES[_etape][1] == "Sarah" and not _junior.est_occupe():
		_interagir()
		return
	var texte: String = APPELS[_appel % APPELS.size()]
	_appel += 1
	_bulle.text = texte
	_bulle.show()
	annoncer("Sarah : " + texte)


func _entree_maison() -> void:
	Interactif.creer(self, DEHORS + Vector3(0, 0, 0.5),
		func() -> String: return "E : rentrer dans la maison", rentrer, 1.4)


# Passage d'une zone à l'autre.
func _changer_de_zone(dehors: bool) -> void:
	_dehors = dehors
	_exterieur.visible = dehors
	meteo.abri = not dehors  # pas de pluie dans la maison
	_junior.camera_libre = dehors
	_junior.lacet = PI if dehors else 0.0
	(_junior.get_node("Camera3D") as Camera3D).far = 220.0
	_junior.velocity = Vector3.ZERO
	if dehors:
		_junior.global_position = DEHORS + Vector3(-0.4, 0.34, 0.8)
		_junior.body.rotation.y = 0.0
	else:
		_junior.global_position = SEUIL + Vector3(0, 0.02, 0.8)
		_junior.body.rotation.y = 0.0
	_junior.placer_camera()
	_suivi.transporter()


func sortir() -> void:
	await _traverser(true)


func rentrer() -> void:
	await _traverser(false)


func _traverser(dehors: bool) -> void:
	if _transition or _dehors == dehors:
		return
	_transition = true
	_bloquer(true)
	_sons.jouer("porte")
	await _mise_en_scene.fondu(1.0, 0.35)
	_changer_de_zone(dehors)
	if dehors:
		# Junior descend le perron avant de rendre la main au joueur.
		var marche: Tween = _junior.marcher_vers(DEHORS + Vector3(-0.4, 0, 6.2), 3.0)
		while marche.is_running():
			_junior.placer_camera()
			_mise_en_scene.voile(maxf(0.0, 1.0 - marche.get_total_elapsed_time() / 0.5))
			await get_tree().process_frame
	await _mise_en_scene.fondu(0.0, 0.35)
	_mise_en_scene.voile(0.0)
	_bloquer(false)
	_junior.placer_camera()
	_transition = false


func _prendre(objet: Node3D) -> void:
	objet.reparent(_main)
	objet.position = Vector3.ZERO


func _debut_scene() -> void:
	_message_fin = 0
	_cinema = true
	_joystick_touch_index = -1
	_junior.set_touch_direction(Vector2.ZERO)
	_bloquer(true)
	for commande in _commandes:
		commande.hide()
	_fleche.hide()
	_bulle.hide()
	_bouton_action.hide()
	_mise_en_scene.debut()


func _fin_scene() -> void:
	_sons.taire()
	_mise_en_scene.fin()
	_dialogue.text = ""
	_junior.placer_camera()
	(_junior.get_node("Camera3D") as Camera3D).make_current()
	_cinema = false
	for commande in _commandes:
		commande.show()
	_bouton_action.show()
	_bloquer(false)
	_fleche.show()


# Ouverture : l'aube sur la parcelle, puis le réveil dans la chambre.
func _cinematique() -> void:
	_debut_scene()
	var m := _mise_en_scene
	var anim: AnimationPlayer = _junior.animator
	_junior.position = Objets.LIT
	_junior.jouer("death", 0.0)  # fin de l'animation : allongé
	anim.seek(anim.current_animation_length, true)
	anim.pause()
	_objectif.text = ""
	_exterieur.show()
	m.voile(1.0)
	m.titre("LE PRIX D’UNE PLACE", "Brazzaville, les années 1980 — Le réveil")
	m.cadrer(DEHORS + Vector3(5, 13, 36), DEHORS + Vector3(0, 2, 0))
	await m.fondu(0.0, 1.5)
	await m.plan(DEHORS + Vector3(5, 13, 36), DEHORS + Vector3(3, 7, 25), DEHORS + Vector3(0, 2, 0), 4.0)
	m.titre("", "")
	_sons.jouer("coq")
	await m.plan(DEHORS + Vector3(-13, 2.2, 14), DEHORS + Vector3(-6, 2.0, 13), DEHORS + Vector3(-1, 2.0, 0), 3.0)
	await m.fondu(1.0, 0.6)
	_exterieur.hide()
	m.cadrer(Vector3(0.9, 1.9, 0.6), Vector3(-1.4, 1.2, -2.55))
	await m.fondu(0.0, 0.6)
	var duree := _dire("Maman : Junior, réveille-toi ! Tu dois aller à l’école !!!")
	await m.plan(Vector3(0.9, 1.9, 0.6), Vector3(0.3, 1.7, -0.2), Vector3(-1.4, 1.2, -2.55), duree)
	anim.play_backwards("jeu/death")
	duree = _dire("Junior : Je suis déjà réveillé !!!")
	await m.plan(Vector3(5.8, 2.2, -1.1), Vector3(6.0, 2.0, -1.4), Vector3(7.4, 0.7, -2.8), duree)
	_junior.position = Vector3(6.2, 0, -1.5)
	_junior.body.rotation.y = 0.0
	_junior.jouer("idle")
	_fin_scene()
	_jauges.show()


func _saluer(texte: String) -> void:
	if not _cinema and _ligne < 0:
		annoncer(texte)


# Affiche une réplique, joue sa voix et renvoie le temps qu'il lui faut.
func _dire(texte: String) -> float:
	_montrer(texte)
	var voix := _sons.dire(texte)
	# Sans fichier de voix, le temps de lire la phrase.
	return voix + 0.35 if voix > 0.0 else maxf(1.8, 0.8 + texte.length() * 0.055)


# Les murmures de Junior (lui seul les entend) ont leur propre couleur.
func _montrer(texte: String) -> void:
	_dialogue.text = texte
	_dialogue.add_theme_color_override("font_color", Color("ffe9a8") if _murmure(texte) else Color.WHITE)


func _murmure(texte: String) -> bool:
	return texte.begins_with("Junior (tout bas)")


# L'orage éclate dans la cour : surprise, puis course jusqu'à la maison.
func _orage() -> void:
	_debut_scene()
	_objectif.text = ""
	var m := _mise_en_scene
	var sarah: Node3D = _pnj["Sarah"].get_parent()
	var lecteur: AnimationPlayer = sarah.get_node("Animation")
	_pnj["Sarah"].set_physics_process(false)
	var milieu := (sarah.global_position + _junior.global_position) / 2.0
	var recul := milieu + Vector3(0, 2.0, 6.5)
	meteo.changer_meteo("orage", 9.0)
	lecteur.play("jeu/idle")
	await m.plan(recul, recul + Vector3(0, -0.4, -1.0), milieu + Vector3(0, 3.0, 0), _dire("Sarah : Grand frère ! Regarde le ciel, il est tout noir !"))
	await m.plan(recul, recul, milieu + Vector3(0, 1.3, 0), _dire("Junior : Quoi ?! Il faisait beau il y a deux minutes !"))
	meteo._eclairs.frapper()
	_sons.jouer("tonnerre_proche")
	_junior.jouer("hit")
	lecteur.play("jeu/hit")
	await m.plan(milieu + Vector3(1.5, 1.6, 3.0), milieu + Vector3(1.0, 1.5, 2.5), milieu + Vector3(0, 1.0, 0), _dire("Sarah : Aaah ! Tu as entendu ça ?!"))
	_junior.jouer("idle")
	lecteur.play("jeu/idle")
	await m.plan(recul, recul, milieu + Vector3(0, 1.3, 0), _dire("Junior : C’est l’orage ! Il arrive sur nous !"))
	await m.plan(DEHORS + Vector3(2.5, 2.0, 10), DEHORS + Vector3(1.5, 2.0, 8), DEHORS + Vector3(-0.4, 1.5, 0), _dire("Maman : Les enfants ! Rentrez vite, il va pleuvoir !!!"))
	meteo._eclairs.frapper()
	_sons.jouer("tonnerre_proche")
	await m.plan(recul, recul, milieu + Vector3(0, 1.3, 0), _dire("Sarah : Ça y est, ça tombe !"))
	var perron := DEHORS + Vector3(-0.4, 0, 6.2)
	await _courir(sarah, lecteur, perron, ["Junior : Cours, Sarah ! À la maison !", "Sarah : Attends-moi !"])
	await m.fondu(1.0, 0.4)
	_changer_de_zone(false)
	_sons.jouer("porte")
	_junior.global_position = Vector3(-1.2, 0.02, 0.8)
	sarah.global_position = Vector3(-0.2, 0, 0.9)
	for enfant: Node3D in [_junior.body, sarah]:
		var vers: Vector3 = POINTS["Maman"] - enfant.global_position
		enfant.global_rotation.y = atan2(vers.x, vers.z)
	_junior.jouer("idle")
	lecteur.play("jeu/idle")
	m.cadrer(Vector3(0.6, 2.3, 3.2), Vector3(-1.5, 1.0, -0.6))
	await m.fondu(0.0, 0.4)
	await m.attendre(_dire("Maman : Regardez-moi ça ! Trempés comme des poissons !"))
	await m.attendre(_dire("Junior : Mais on a couru, Maman !"))
	meteo.changer_meteo("nuageux", 8.0)
	await m.fondu(1.0, 0.4)
	# Sarah reste à la maison, devant la télé ; Junior reprend la main.
	await _sarah_regarde_la_tele(sarah, lecteur)
	_fin_scene()
	_suivi.activer()


# Sarah contourne les meubles jusqu'au canapé, s'assoit et la télé s'allume.
func _sarah_regarde_la_tele(sarah: Node3D, lecteur: AnimationPlayer) -> void:
	var m := _mise_en_scene
	m.cadrer(Vector3(0.5, 2.6, 3.9), Vector3(3.6, 0.6, 1.6))
	await m.fondu(0.0, 0.4)
	var corps: CollisionObject3D = sarah.get_node("CollisionBody")
	# D'abord le bout libre de la table basse, puis de côté entre table et canapé.
	var trajet := Chemin.trouver(get_world_3d(), sarah.global_position, Vector3(4.25, 0, 3.1), [corps.get_rid()])
	trajet.append(Vector3(4.28, 0, 1.9))
	await _suivre(sarah, lecteur, trajet, 1.6)
	sarah.global_position = PLACE_TELE
	sarah.global_rotation.y = -PI / 2
	lecteur.play("jeu/sit")
	await m.attendre(2.3)
	lecteur.play("jeu/sit_idle")
	_allumer_tele()
	await m.plan(Vector3(2.0, 1.9, 4.0), Vector3(2.6, 1.7, 3.6), Vector3(4.4, 0.7, 1.7), 1.5)
	await m.plan(Vector3(-2.2, 1.7, 2.9), Vector3(-2.8, 1.5, 2.4), Vector3(-5.1, 0.9, 1.3), 2.0)
	await m.fondu(1.0, 0.4)


func _suivre(perso: Node3D, lecteur: AnimationPlayer, trajet: Array[Vector3], vitesse: float) -> void:
	lecteur.play("jeu/walk")
	for point in trajet:
		while perso.global_position.distance_to(point) > 0.02 and not _mise_en_scene.passer:
			var ecart := point - perso.global_position
			perso.global_rotation.y = atan2(ecart.x, ecart.z)
			perso.global_position = perso.global_position.move_toward(point, vitesse * get_process_delta_time())
			await get_tree().process_frame


# Écran lumineux posé devant le téléviseur, avec une lueur qui varie.
func _allumer_tele() -> void:
	var ecran := MeshInstance3D.new()
	ecran.name = "EcranTele"
	var plan := QuadMesh.new()
	plan.size = Vector2(1.1, 0.6)
	ecran.mesh = plan
	var matiere := StandardMaterial3D.new()
	matiere.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	matiere.albedo_color = Color("5fa8e8")
	ecran.material_override = matiere
	ecran.position = Vector3(-5.05, 0.93, 1.3)
	ecran.rotation.y = PI / 2
	add_child(ecran)
	var lueur := OmniLight3D.new()
	lueur.light_color = Color("8fc4ff")
	lueur.omni_range = 3.0
	lueur.position = Vector3(0, 0, 0.3)
	ecran.add_child(lueur)
	var images := ecran.create_tween().set_loops()
	for teinte in ["7fd08a", "e8b25f", "5fa8e8", "d97fb0"]:
		images.tween_property(matiere, "albedo_color", Color(teinte), 0.9)


# Les deux enfants courent jusqu'au perron puis à la porte, suivis par la caméra.
func _courir(sarah: Node3D, lecteur: AnimationPlayer, perron: Vector3, repliques: Array) -> void:
	var porte := DEHORS + Vector3(-0.4, 0.34, 0.8)
	_junior.jouer("run")
	lecteur.play("jeu/run")
	var exclus: Array[RID] = [_junior.get_rid(), (sarah.get_node("CollisionBody") as CollisionObject3D).get_rid()]
	var coureurs := [[_junior, _junior.body, 3.6], [sarah, sarah, 3.3]]
	for c: Array in coureurs:
		var depart: Vector3 = (c[0] as Node3D).global_position
		var trajet := Chemin.trouver(get_world_3d(), depart, Vector3(perron.x, depart.y, perron.z), exclus)
		trajet.append(porte)  # du perron, tout droit vers la porte
		c.append(trajet)
	var temps := 0.0
	var dite := -1
	while not _mise_en_scene.passer:
		var delta := get_process_delta_time()
		temps += delta
		var replique := int(temps / 1.8)
		if replique != dite and replique < repliques.size():
			dite = replique
			_dire(repliques[dite])
		var arrives := true
		for c: Array in coureurs:
			var noeud: Node3D = c[0]
			if noeud.global_position.distance_to(porte) < 0.1:
				continue
			arrives = false
			var trajet: Array[Vector3] = c[3]
			while trajet.size() > 1 and noeud.global_position.distance_to(trajet[0]) < 0.1:
				trajet.remove_at(0)
			var ecart := trajet[0] - noeud.global_position
			noeud.global_position = noeud.global_position.move_toward(trajet[0], c[2] * delta)
			(c[1] as Node3D).global_rotation.y = atan2(ecart.x, ecart.z)
		var suivi := _junior.global_position
		_mise_en_scene.cadrer(suivi + Vector3(3.0, 2.2, 4.5), suivi + Vector3(0, 1.0, -1.0))
		if arrives and temps >= 3.6:
			break
		await get_tree().process_frame


# Champ-contrechamp : la caméra regarde celui qui parle par-dessus l'épaule de l'autre.
func _cadrer_replique(replique: String) -> void:
	var cible: String = ETAPES[_etape][1]
	if not _pnj.has(cible):
		return
	var autre: Node3D = _pnj[cible].get_parent()
	var junior_parle := replique.begins_with("Junior")
	var parleur: Vector3 = _junior.global_position if junior_parle else autre.global_position
	var ecoute: Vector3 = autre.global_position if junior_parle else _junior.global_position
	var axe := (ecoute - parleur) * Vector3(1, 0, 1)
	axe = axe.normalized() if axe.length() > 0.1 else Vector3.BACK
	var cote := axe.cross(Vector3.UP)
	if cote.z < 0.0:
		cote = -cote
	var haut := 1.0 if (cible == "Sarah" and not junior_parle) else 1.45
	var place := ecoute + axe * 0.9 + cote * 0.8 + Vector3(0, 1.75, 0)
	if not _dehors:  # rester dans la pièce
		place.x = clampf(place.x, -5.2, 5.2 if parleur.x < 5.5 else 9.7)
		place.z = clampf(place.z, -3.7, 3.8)
	_mise_en_scene.cadrer(place, parleur + Vector3(0, haut, 0))


# Fin du chapitre : Junior part sur la route, la caméra s'élève sur le quartier.
func _final() -> void:
	_termine = true
	_suivi.arreter()
	_debut_scene()
	_objectif.text = ""
	_bouton_action.hide()
	var m := _mise_en_scene
	meteo.changer_meteo("nuageux", 10.0)
	_junior.global_position = DEHORS + Vector3(2.3, 0, Exterieur.RUE_Z + 1.5)
	_junior.marcher_vers(_junior.global_position + Vector3(13, 0, 0), 11.0)
	_dire("Junior (tout bas) : Choisir mes amis… Je ne suis plus un bébé !")
	await m.plan(DEHORS + Vector3(-4, 1.8, 27.5), DEHORS + Vector3(0, 2.0, 28.5), DEHORS + Vector3(6, 1.2, 26.5), 5.0)
	_dialogue.text = ""
	await m.plan(DEHORS + Vector3(2, 3, 31), DEHORS + Vector3(14, 17, 40), DEHORS + Vector3(2, 1, 8), 6.0)
	m.cadrer(DEHORS + Vector3(14, 17, 40), DEHORS + Vector3(2, 1, 8))
	m.titre("Fin du chapitre 1", "« Choisis bien tes amis. »")
	await m.fondu(0.55, 1.5)
	m.voile(0.55)
	_dialogue.text = ""
	var rejouer := BoutonTactile.new()
	rejouer.text = "Rejouer le chapitre"
	rejouer.custom_minimum_size = Vector2(240, 64)
	rejouer.pressed.connect(func() -> void: get_tree().reload_current_scene())
	_objectif.get_parent().add_child(rejouer)
	rejouer.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 100)
	Jauges.report = [_jauges.famille, _jauges.reputation]
	var suivant := BoutonTactile.new()
	suivant.text = "Chapitre 2 ▶"
	suivant.custom_minimum_size = Vector2(240, 64)
	suivant.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/chapitre2.tscn"))
	_objectif.get_parent().add_child(suivant)
	suivant.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 180)
	_mise_en_scene._bouton.hide()
	# Le chapitre suivant s'ouvre tout seul.
	await get_tree().create_timer(8.0).timeout
	get_tree().change_scene_to_file("res://scenes/chapitre2.tscn")


func _aide() -> void:
	var calque := CanvasLayer.new()
	calque.layer = 1
	add_child(calque)
	_objectif = _texte(calque, Control.PRESET_TOP_WIDE)
	_dialogue = _texte(calque, Control.PRESET_BOTTOM_WIDE)
	var boutons := VBoxContainer.new()  # pour le téléphone, sous le pouce droit
	calque.add_child(boutons)
	for b in [["Action (E)", _interagir], ["S’asseoir (C)", _bouton_asseoir], ["Sauter", _bouton_sauter]]:
		var bouton := BoutonTactile.new()
		bouton.text = b[0]
		bouton.focus_mode = Control.FOCUS_NONE
		bouton.custom_minimum_size = Vector2(140, 64)
		bouton.pressed.connect(b[1])
		boutons.add_child(bouton)
		if _bouton_action == null:
			_bouton_action = bouton
		else:
			_commandes.append(bouton)
	boutons.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 24)
	boutons.position.y -= 70  # au-dessus de la ligne de dialogue
	_fleche = Label3D.new()
	_fleche.text = "▼"
	_fleche.font_size = 96
	_fleche.modulate = Color.YELLOW
	_fleche.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(_fleche)
	_manette(calque)
	_commandes.append(calque.get_node("JoystickZone"))


# Pendant une conversation, un toucher ou un clic passe à la réplique suivante.
# Ce n'est jamais obligatoire : les répliques s'enchaînent toutes seules.
func _input(event: InputEvent) -> void:
	if _ligne >= 0 and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_suivante = true


# Faire glisser le doigt (ou la souris, bouton droit) tourne la caméra dehors.
func _unhandled_input(event: InputEvent) -> void:
	if _cinema or not _dehors:
		return
	var ecran := get_viewport().get_visible_rect().size
	if event is InputEventScreenDrag and event.index != _joystick_touch_index and event.position.x > ecran.x * 0.35:
		_junior.lacet -= event.relative.x * 0.006
	elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION \
			and event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
		_junior.lacet -= event.relative.x * 0.006


func _bouton_asseoir() -> void:
	if not _cinema and _ligne < 0:
		_junior._asseoir()


func _bouton_sauter() -> void:
	if not _cinema and _ligne < 0 and not _junior.est_occupe():
		_junior.request_touch_jump()


func annoncer(texte: String) -> void:
	_sons.dire(texte)
	_message = texte
	_message_fin = Time.get_ticks_msec() + 2500


# Joystick : souris pour les tests PC, événements tactiles natifs sur mobile.
func _manette(calque: CanvasLayer) -> void:
	var zone := Panel.new()
	zone.name = "JoystickZone"
	zone.mouse_filter = Control.MOUSE_FILTER_STOP
	var style := StyleBoxFlat.new()
	style.bg_color = Color(1, 1, 1, 0.2)
	style.set_corner_radius_all(90)
	zone.add_theme_stylebox_override("panel", style)
	calque.add_child(zone)
	zone.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	zone.offset_left = 30
	zone.offset_right = 210
	zone.offset_top = -270
	zone.offset_bottom = -90
	zone.gui_input.connect(_gerer_entree_manette.bind(zone))


func _gerer_entree_manette(event: InputEvent, zone: Control) -> void:
	if event is InputEventScreenTouch:
		var toucher := event as InputEventScreenTouch
		if toucher.pressed:
			if _joystick_touch_index == -1:
				_joystick_touch_index = toucher.index
				_maj_direction_manette(toucher.position, zone)
		elif toucher.index == _joystick_touch_index:
			_joystick_touch_index = -1
			_junior.set_touch_direction(Vector2.ZERO)

	elif event is InputEventScreenDrag:
		var glisser := event as InputEventScreenDrag
		if glisser.index == _joystick_touch_index:
			_maj_direction_manette(glisser.position, zone)

	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if _joystick_touch_index == -1:
				_joystick_touch_index = -2
				_maj_direction_manette(event.position, zone)
		elif _joystick_touch_index == -2:
			_joystick_touch_index = -1
			_junior.set_touch_direction(Vector2.ZERO)

	elif event is InputEventMouseMotion and _joystick_touch_index == -2:
		if (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			_maj_direction_manette(event.position, zone)


func _maj_direction_manette(position_vue: Vector2, zone: Control) -> void:
	# Le signal gui_input transmet déjà la position dans les coordonnées
	# locales du Control (souris comme événements tactiles).
	var position_locale := position_vue
	var centre := zone.size * 0.5
	var rayon := minf(zone.size.x, zone.size.y) * 0.39
	if rayon <= 0.0:
		return
	var poussee := (position_locale - centre) / rayon
	_junior.set_touch_direction(poussee)
	_junior.course_tactile = poussee.length() > 1.35  # tirer le doigt plus loin : courir


func _texte(calque: CanvasLayer, place: Control.LayoutPreset) -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 26)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 8)
	calque.add_child(label)
	label.set_anchors_and_offsets_preset(place, Control.PRESET_MODE_MINSIZE, 24)
	if place == Control.PRESET_BOTTOM_WIDE:
		label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	return label


func _position_cible(nom: String) -> Vector3:
	if _pnj.has(nom):
		return (_pnj[nom].get_parent() as Node3D).global_position
	return POINTS[nom]


func _pres_de_la_cible() -> bool:
	var ecart: Vector3 = _junior.position - _position_cible(ETAPES[_etape][1])
	var portee := 2.0 if ETAPES[_etape][1] == "Sarah" else 1.6
	return Vector2(ecart.x, ecart.z).length() < portee


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed or event.echo:
		return
	if event.physical_keycode == KEY_ENTER:
		if _cinema:
			_mise_en_scene.passer = true
		elif _ligne >= 0:
			_suivante = true
		else:
			_interagir()
	elif event.physical_keycode == KEY_F2:
		Fabrique.alterner_animations(get_tree())
	elif event.physical_keycode == KEY_E:
		_interagir()


func _interagir() -> void:
	if _cinema or _transition or _ligne >= 0 or _actions.occupe:
		return
	if _junior.action == "sleep":
		_junior.se_lever()
		return
	if _junior.est_occupe():
		return
	var repliques: Array = ETAPES[_etape][2] if _etape < ETAPES.size() else []
	# L'histoire passe avant les objets du décor.
	if repliques.is_empty() or not _pres_de_la_cible():
		var objet := Interactif.proche(get_tree(), _junior.global_position)
		if objet != null:
			(objet.get("action") as Callable).call()
		elif _maison.porte_le_gobelet:
			_maison.deposer_gobelet(_junior, _junior.body)
		return
	var cible: String = ETAPES[_etape][1]
	if _pnj.has(cible):
		_converser(cible, repliques)
	elif ETAPES[_etape][3] == "laver":
		_se_laver()
	elif ETAPES[_etape][3] == "remplir":
		_actions.remplir()
	else:
		_geste(ETAPES[_etape][1], ETAPES[_etape][3])
		_murmurer(repliques[0])
		_etape += 1


# Junior pense tout haut sans s'arrêter.
func _murmurer(texte: String) -> void:
	_message = texte
	_message_fin = Time.get_ticks_msec() + int(_dire(texte) * 1000.0)


func _converser(cible: String, repliques: Array) -> void:
	_ligne = 0
	_message_fin = 0
	_bloquer(true)
	_bulle.hide()
	_fleche.hide()
	_pnj[cible].en_dialogue = true
	_joystick_touch_index = -1  # le doigt resté sur le joystick n'avance plus Junior
	_junior.set_touch_direction(Vector2.ZERO)
	var vers := _position_cible(cible) - _junior.global_position
	_junior.body.rotation.y = atan2(vers.x, vers.z)
	_mise_en_scene.debut()
	_mise_en_scene._bouton.hide()
	for commande in _commandes:
		commande.hide()
	_bouton_action.hide()
	_geste(cible, ETAPES[_etape][3])
	var file: Array = repliques.duplicate()
	while not file.is_empty():
		var element: Variant = file.pop_front()
		if element is Dictionary:
			var option: Dictionary = await _choisir(element)
			if option.get("dispute", false):
				if not await _dispute.jouer():
					_cinema = true  # partie terminée : plus rien ne répond
					return
			else:
				file = option["suite"] + file
			continue
		_suivante = false
		var reste := _dire(element)
		_cadrer_replique(element)
		while reste > 0.0 and not _suivante:
			await get_tree().process_frame
			reste -= get_process_delta_time()
		_ligne += 1
	_ligne = -1
	_pnj[cible].en_dialogue = false
	_mise_en_scene.fin()
	_junior.placer_camera()
	(_junior.get_node("Camera3D") as Camera3D).make_current()
	for commande in _commandes:
		commande.show()
	_bouton_action.show()
	_etape += 1
	if _etape == ETAPE_PAPA:
		_presenter_papa(true)
	_dialogue.text = ""
	_sons.taire()
	_bloquer(false)
	if cible == "Sarah":
		_orage()


# Junior hésite : le joueur décide, et les jauges bougent.
func _choisir(choix: Dictionary) -> Dictionary:
	_dialogue.text = ""
	_sons.dire(choix["question"])
	var reponses: Array = choix["options"].map(func(o: Dictionary) -> String: return o["texte"])
	var option: Dictionary = choix["options"][await _choix.demander(choix["question"], reponses)]
	_jauges.changer(option["famille"], option["reputation"])
	return option


# La porte de la douche s'ouvre, Junior entre avec son seau, et ressort propre.
func _se_laver() -> void:
	_debut_scene()
	var m := _mise_en_scene
	var douche := DEHORS + Exterieur.DOUCHE
	m.cadrer(douche + Vector3(2.2, 2.0, -3.6), douche + Vector3(0, 1.0, 0.6))
	_exterieur.ouvrir_douche(true)
	_junior.global_position = douche + Vector3(0, 0, -0.2)
	var marche: Tween = _junior.marcher_vers(douche + Vector3(0, 0.05, 1.3), 1.4)
	await m.attendre(1.4)
	marche.kill()
	_junior.global_position = douche + Vector3(0, 0.05, 1.3)
	_junior.jouer("idle")
	_exterieur.ouvrir_douche(false)
	await m.attendre(0.6)
	_sons.jouer("pluie_boucle", -4.0)  # bruit d'eau provisoire
	await m.attendre(_dire(ETAPES[_etape][2][0]))
	await m.fondu(1.0, 0.4)
	for son in _sons.get_children():
		if son is AudioStreamPlayer and (son as AudioStreamPlayer).stream == Sons.charger("sons", "pluie_boucle"):
			(son as AudioStreamPlayer).stop()
	(_objets["Seau"].get_child(1) as Node3D).hide()
	_junior.porte_seau = false
	_junior.jouer("idle")
	_objets["Seau"].reparent(self)
	_objets["Seau"].top_level = false
	_objets["Seau"].global_transform = Transform3D(Basis.IDENTITY, douche + Vector3(0.75, 0.16, -0.3))
	_junior.global_position = douche + Vector3(0, 0.02, -0.3)
	_junior.body.rotation.y = PI
	_etape += 1
	_fin_scene()


# Le geste qui accompagne chaque étape.
func _geste(cible: String, geste: String) -> void:
	match geste:
		"prendre":
			_junior.play_action("pickup")
			await get_tree().create_timer(0.4).timeout
			_objets[cible].reparent(_main_gauche)
			_objets[cible].top_level = true  # le seau reste droit dans la main
			_junior.porte_seau = true
		"habiller":
			_junior.play_action("pickup")
			await get_tree().create_timer(0.4).timeout
			_objets["Chemise"].hide()
			Fabrique.porter_haut(_junior.body, true)
		"recevoir":  # Sarah donne le dessin, Papa donne le billet.
			_actions.recevoir(cible)


# Junior ne bouge pas pendant qu'on parle.
func _bloquer(oui: bool) -> void:
	_junior.velocity = Vector3.ZERO
	_junior.set_physics_process(not oui)
	_junior.set_process_unhandled_key_input(not oui)
	_junior.action = ""
	if oui:
		_junior.jouer("idle")


func _process(_delta: float) -> void:
	_interieur.decouper(get_viewport().get_camera_3d(), _junior)
	if _objets["Seau"].top_level:  # pendu à la main, anse en haut
		var main := _main_gauche.global_position
		var ecart: Vector3 = _junior.body.global_basis.x.normalized() * 0.05  # loin de la jambe
		main.y = maxf(main.y - 0.3, _junior.global_position.y + 0.16)  # jamais sous le sol
		_objets["Seau"].global_transform = Transform3D(Basis.IDENTITY, Vector3(main.x, main.y, main.z) + ecart)
	_sons.actualiser(_exterieur.visible, meteo.valeurs["pluie"], _maison.radio_allumee,
		_junior.animator.assigned_animation, _maison.porte_ouverte)
	if _bulle.visible:
		var sarah: Node3D = _pnj["Sarah"].get_parent()
		_bulle.global_position = sarah.global_position + Vector3(0, 1.7, 0)
		if Time.get_ticks_msec() >= _message_fin:
			_bulle.hide()
	if _cinema or _transition:
		return
	# Franchir la porte ouverte fait sortir.
	if not _dehors and _maison.porte_ouverte and _junior.position.z < SEUIL.z + 0.05:
		sortir()
		return
	if _etape >= ETAPES.size():
		return
	var cible: String = ETAPES[_etape][1]
	var place := _position_cible(cible)
	var cible_dehors := place.z > DEHORS.z / 2
	if cible_dehors != _dehors:  # la flèche montre d'abord la porte
		place = DEHORS + Vector3(0, 0, 0.5) if _dehors else SEUIL + Vector3(0, 0, 0.4)
	# Porte de la chambre fermée entre Junior et son but : la flèche la montre.
	if not _dehors and not _maison.chambre_ouverte and (_junior.position.x > 5.5) != (place.x > 5.5):
		place = Objets.PORTE_CHAMBRE
	_fleche.position = place + Vector3(0, 2.3, 0)
	_fleche.visible = _ligne < 0
	_objectif.text = "Objectif : " + ETAPES[_etape][0]
	if cible == "Rue" and _dehors and _junior.position.z > DEHORS.z + Exterieur.RUE_Z - 1.0:
		_etape += 1
		_final()
		return
	if _ligne >= 0:
		return
	_montrer(_invite())


# Ce que Junior peut faire là où il est.
func _invite() -> String:
	if Time.get_ticks_msec() < _message_fin:
		return _message
	if _junior.action == "sleep":
		return "E : se lever"
	if _junior.action in ["sit", "ground"]:
		return "C : se relever"
	if _junior.est_occupe() or _actions.occupe:
		return ""
	if _etape < ETAPES.size() and not (ETAPES[_etape][2] as Array).is_empty() and _pres_de_la_cible():
		return ("E : parler à " + ETAPES[_etape][1]) if _pnj.has(ETAPES[_etape][1]) else "E : " + (ETAPES[_etape][0] as String).to_lower()
	var objet := Interactif.proche(get_tree(), _junior.global_position)
	if objet != null:
		return (objet.get("invite") as Callable).call()
	if _junior.chaise_proche() != null:
		return "C : s’asseoir sur la chaise"
	return "E : poser le gobelet" if _maison.porte_le_gobelet else ""
