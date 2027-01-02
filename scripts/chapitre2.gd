# Chapitre 2 : « La place ». Le lycée, Kevin et sa bande, Patrick.
# Junior résiste à Kevin, puis commence à regretter de l'avoir repoussé.
extends "res://scripts/decor.gd"

const Junior = preload("res://scripts/junior.gd")
const Fabrique = preload("res://scripts/characters/character_factory.gd")
const PhysicsFactory = preload("res://scripts/physics/physics_factory.gd")
const Pnj = preload("res://scripts/characters/pnj.gd")
const Cinema = preload("res://scripts/story/cinema.gd")
const Jauges = preload("res://scripts/story/jauges.gd")
const Choix = preload("res://scripts/story/choix.gd")
const Sons = preload("res://scripts/story/sons.gd")
const Interface = preload("res://scripts/story/interface.gd")
const Lycee = preload("res://scripts/world/lycee.gd")
const Taxi = preload("res://scripts/world/taxi.gd")
const BoutonTactile = preload("res://scripts/ui/touch_button.gd")

const DEPART := Vector3(-7, 0.05, 12.6)
const PRES_DU_MAT := Vector3(-1, 0, -15.5)
const RECREATION := Vector3(2.5, 0, -2)
const REPONSES := ["Ça va. Tu as fait l’exercice ?", "Doucement… Et toi ?", "Le prof n’a pas rigolé aujourd’hui !"]
const MOQUERIES := ["Élève : Bébé à sa maman !!!", "Élève : Tiens, l’intello est tout seul !"]

var etape := ""  # lue par les tests
var termine := false

var _junior: CharacterBody3D
var _ui: Interface
var _mise_en_scene: Cinema
var _jauges: Jauges
var _choix: Choix
var _sons: Sons
var _lycee: Lycee
var _fleche: Label3D
var _acteurs := {}  # nom -> comportement
var _eleves: Array[Node3D] = []  # ceux des deux salles
var _causeurs: Array[Node3D] = []  # assis sur la table après les cours
var _tour := 0.0
var _guide := ""
var _cible := Vector3.INF
var _portee := 1.8
var _automatique := false  # l'arrivée suffit, sans E
var _occupe := true  # scène ou dialogue en cours
var _suivante := false
var _moqueur := 0
var _prochaine_moquerie := 0

signal _atteint


func _ready() -> void:
	_ciel_et_lumiere(7.8)
	_sons = Sons.new()
	add_child(_sons)
	_lycee = Lycee.new()
	_lycee.construire(self)
	_personnages()
	_circulation()
	_mise_en_scene = Cinema.new()
	add_child(_mise_en_scene)
	_mise_en_scene.bouton_passer(BoutonTactile.new())
	_ui = Interface.new(_junior)
	add_child(_ui)
	_ui.action.connect(_agir)
	_ui.suite.connect(func() -> void: _suivante = true)
	_jauges = Jauges.new()
	add_child(_jauges)
	_jauges.reprendre()
	_choix = Choix.new()
	add_child(_choix)
	_fleche = Label3D.new()
	_fleche.text = "▼"
	_fleche.font_size = 96
	_fleche.modulate = Color.YELLOW
	_fleche.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_fleche.hide()
	add_child(_fleche)
	_junior.choc.connect(func(_o: Node) -> void: _ui.annoncer("Junior : Aïe !!!"))
	_histoire()


# ---------------------------------------------------------------- personnages

func _personnages() -> void:
	_junior = Junior.new()
	_junior.position = DEPART
	add_child(_junior)
	_junior.camera_libre = true
	(_junior.get_node("Camera3D") as Camera3D).far = 180.0
	# La tenue du lycée technique.
	Fabrique.porter_haut(_junior.body, true)  # sinon le torse nu traverse le haut
	_acteur("Kevin", "Kevin", PRES_DU_MAT + Vector3(0.9, 0, -0.4), -PI / 2)
	_acteur("Patrick", "Patrick", PRES_DU_MAT + Vector3(-0.5, 0, 0), PI / 2)
	_acteur("M. Ngoma", "Professeur", _lycee.m(Vector3(-14.4, Lycee.ETAGE, -9)), PI / 2 + Lycee.ANGLE)
	_acteur("Élève", "Eleve_g", PRES_DU_MAT + Vector3(0.8, 0, 0.9), -PI * 0.7)
	_acteur("Élève 2", "Eleve_g", PRES_DU_MAT + Vector3(1.8, 0, 0.2), -PI / 2)
	# Le cartable de Patrick, dans les bras de Kevin.
	var sac := Node3D.new()
	sac.name = "Cartable"
	sac.position = PRES_DU_MAT + Vector3(0.6, 1.05, -0.4)
	add_child(sac)
	_visuel(sac, Vector3.ZERO, Vector3(0.22, 0.36, 0.34), Color("7a2e2e"))
	# Les classes : deux élèves par banc, bien écartés, calmes (léger pour le téléphone).
	for liste in [_lycee.bancs, _lycee.bancs_bas]:
		for i in liste.size():
			for cote in [-0.42, 0.42]:
				var place: Vector3 = liste[i] + _lycee.tourner(Vector3(0, 0, cote))
				if place.distance_to(_lycee.m(Lycee.PLACE)) < 0.5 or (i + int(cote > 0)) % 3 == 0:
					continue
				if liste == _lycee.bancs_bas and i % 2 == 1:
					continue
				_assis(place, _eleves.size())


func _acteur(nom: String, modele_nom: String, place: Vector3, angle: float) -> void:
	var modele := Fabrique.creer(modele_nom)
	modele.position = place
	modele.rotation.y = angle
	var corps := AnimatableBody3D.new()
	corps.name = "CollisionBody"
	corps.sync_to_physics = false
	PhysicsFactory.ajouter_capsule(corps, 0.24, 1.65, Vector3(0, 0.825, 0))
	modele.add_child(corps)
	add_child(modele)
	var comportement := Pnj.new()
	comportement.junior = _junior
	modele.add_child(comportement)
	_acteurs[nom] = comportement
	if not nom.begins_with("Élève"):
		var etiquette := Label3D.new()
		etiquette.text = nom
		etiquette.font_size = 24
		etiquette.outline_size = 8
		etiquette.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		etiquette.position = Vector3(0, 2.0 / modele.scale.y, 0)
		modele.add_child(etiquette)


func _assis(place: Vector3, numero: int) -> void:
	var eleve := Fabrique.creer("Eleve_f" if numero % 2 else "Eleve_g")
	eleve.position = place + _lycee.tourner(Vector3(-0.3, 0, 0))  # la pose recule le bassin de 0,3 m
	eleve.rotation.y = -PI / 2 + Lycee.ANGLE
	add_child(eleve)
	for maillage: MeshInstance3D in eleve.find_children("*", "MeshInstance3D", true, false):
		maillage.visibility_range_end = 28.0
		maillage.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var anim: AnimationPlayer = eleve.get_node("Animation")
	anim.play("jeu/sit_idle")
	anim.advance(randf())
	anim.active = false
	_eleves.append(eleve)


func _jouer_geste(eleve: Node3D, nom: String) -> void:
	var anim: AnimationPlayer = eleve.get_node("Animation")
	anim.active = true
	anim.play("jeu/" + nom)
	anim.advance(0.0)


# Plus de cours : certains partent, d'autres s'assoient sur la table pour causer.
func _fin_des_cours() -> void:
	var haut := _eleves.filter(func(e: Node3D) -> bool: return e.position.y > 1.0)
	var bas := _eleves.filter(func(e: Node3D) -> bool: return e.position.y <= 1.0)
	for i in range(2):
		var place: Vector3 = _lycee.bancs[0] + _lycee.tourner(Vector3(-0.34, 0.33, -0.42 + 0.84 * i))
		haut[i].position = place
		haut[i].rotation.y = PI / 2 + Lycee.ANGLE
		_jouer_geste(haut[i], "sit_idle")
		_causeurs.append(haut[i])
	for i in range(2, haut.size(), 2):
		haut[i].hide()
	for i in mini(3, bas.size()):
		var eleve: Node3D = bas[i]
		eleve.position = Vector3(-3.0 + i * 2.5, 0, 2.0 + i * 1.5)
		(eleve.get_node("Animation") as AnimationPlayer).active = true
		var marche := Pnj.new()
		marche.junior = _junior
		marche.econome = true
		marche.trajet = [Lycee.PORTAIL + Vector3(i - 1.0, 0, -1), eleve.position]
		eleve.add_child(marche)
		_eleves.erase(eleve)


# E près d'un élève : on se parle, et lui seul fait le geste pendant qu'il répond.
func _bavarder() -> void:
	for eleve: Node3D in _eleves:
		if eleve.visible and eleve.global_position.distance_to(_junior.global_position) < 1.5:
			_occupe = true
			_annoncer("Junior : Ça va ?")
			await get_tree().create_timer(1.4).timeout
			var anim: AnimationPlayer = eleve.get_node("Animation")
			var avant := anim.assigned_animation
			_jouer_geste(eleve, "sit_talk")
			_annoncer("Élève : %s" % REPONSES.pick_random())
			await get_tree().create_timer(2.5).timeout
			anim.play(avant)
			_occupe = false
			return


func _placer(nom: String, place: Vector3, angle: float) -> void:
	var modele: Node3D = _acteurs[nom].get_parent()
	modele.position = place
	modele.rotation.y = angle
	_acteurs[nom]._angle_repos = angle


# Les taxis verts passent sur la route ; un autre est garé devant le portail.
func _circulation() -> void:
	for reglage in [[-20.0, 18.8, 5.0], [15.0, 16.3, -6.0], [10.5, 14.5, 0.0]]:
		var taxi := Taxi.new()
		taxi.vitesse = reglage[2]
		taxi.position = Vector3(reglage[0], 0, reglage[1])
		add_child(taxi)


# ------------------------------------------------------------------- histoire

func _histoire() -> void:
	await _ouverture()
	await _aller("entrer", "Entre au lycée", Lycee.PORTAIL + Vector3(0, 0, -2.5), 2.5, true)
	await _aller("patrick", "Qu’est-ce qui se passe près du mât ?", PRES_DU_MAT, 2.6)
	await _scene_patrick()
	await _aller("classe", "Monte l’escalier : ta salle est à l’étage", _lycee.m(Lycee.PLACE + Vector3(0.5, 0, 0)), 1.6)
	await _scene_classe()
	await _aller("kevin", "Récréation : Kevin t’attend dans la cour", RECREATION, 2.4)
	await _scene_recreation()
	await _aller("sortie", "Les cours sont finis : rentre chez toi", Lycee.PORTAIL + Vector3(0, 0, -2), 2.5, true)
	await _scene_sortie()
	_fin()


# Le joueur marche librement jusqu'au but, puis agit (ou arrive, simplement).
func _aller(nom: String, texte: String, place: Vector3, portee: float, auto := false) -> void:
	etape = nom
	_ui.objectif.text = "Objectif : " + texte
	_cible = place
	_portee = portee
	_automatique = auto
	_fleche.position = place + Vector3(0, 2.6, 0)
	_fleche.show()
	await _atteint
	_cible = Vector3.INF
	_fleche.hide()
	_ui.objectif.text = ""


func _pres() -> bool:
	var ecart := _junior.global_position - _cible
	if absf(ecart.y) > 1.2:  # pas depuis l'autre étage
		return false
	return Vector2(ecart.x, ecart.z).length() < _portee


func _agir() -> void:
	if _occupe or _junior.est_occupe():
		return
	if _cible == Vector3.INF or not _pres():
		_bavarder()
		return
	_atteint.emit()


# La flèche montre le chemin : escalier, porte, puis la place.
func _guider() -> void:
	var p := _lycee.local(_junior.global_position)
	var but := _lycee.local(_cible)
	if but.y > 1.0:  # vers la salle de l'étage
		if p.y <= 1.0:
			but = Lycee.ESCALIER_BAS if p.y < 0.2 else Lycee.ESCALIER_HAUT
		elif p.z > -4.0:
			but = Lycee.PORTE
	elif p.y > 1.0:  # redescendre
		if p.z < -4.0:
			but = Lycee.PORTE
		else:
			but = Lycee.ESCALIER_HAUT if p.x < -3.4 else Lycee.ESCALIER_BAS
	_fleche.position = _lycee.m(but) + Vector3(0, 2.0, 0)


func _process(delta: float) -> void:
	if _cible != Vector3.INF:
		_guider()
	_tour -= delta
	if _tour <= 0.0 and _causeurs.size() == 2:  # l'un parle, l'autre écoute
		_tour = 3.0
		_jouer_geste(_causeurs[0], "sit_talk")
		_jouer_geste(_causeurs[1], "sit_idle")
		_causeurs.reverse()
	_sons.actualiser(true, meteo.valeurs["pluie"], false, _junior.animator.assigned_animation, false)
	var vers_ballon := _lycee.ballon.global_position - _junior.global_position
	vers_ballon.y = 0.0
	if not _occupe and vers_ballon.length() < 0.55 and _junior.velocity.dot(vers_ballon) > 0.5:
		_lycee.ballon.apply_central_impulse(vers_ballon.normalized() * 0.6 + Vector3(0, 0.15, 0))
	if _occupe or _cible == Vector3.INF:
		return
	if _automatique and _pres():
		_atteint.emit()
		return
	# Après son refus, la bande se moque quand Junior passe près d'elle.
	if etape == "sortie" and Time.get_ticks_msec() > _prochaine_moquerie \
			and _junior.global_position.distance_to(_acteurs["Élève"].get_parent().global_position) < 5.0:
		_prochaine_moquerie = Time.get_ticks_msec() + 7000
		_annoncer(MOQUERIES[_moqueur % MOQUERIES.size()])
		_moqueur += 1


func _annoncer(texte: String) -> void:
	_sons.dire(texte)
	_ui.annoncer(texte)


func _debut_scene() -> void:
	_occupe = true
	_junior.set_physics_process(false)
	_junior.velocity = Vector3.ZERO
	_junior.action = ""
	_junior.jouer("idle")
	_ui.montrer_commandes(false)
	_ui.objectif.text = ""
	_mise_en_scene.debut()


func _fin_scene() -> void:
	_sons.taire()
	_mise_en_scene.fin()
	_ui.montrer("")
	(_junior.get_node("Camera3D") as Camera3D).make_current()
	_junior.placer_camera()
	_junior.set_physics_process(true)
	_ui.montrer_commandes(true)
	for nom: String in _acteurs:
		_acteurs[nom].en_dialogue = false
		_acteurs[nom].geste = ""
	_occupe = false


# Une réplique : la caméra va vers celui qui parle, il fait le geste.
func _replique(texte: String, cadrer := true) -> void:
	var qui := texte.get_slice(" : ", 0).get_slice(" (", 0)
	for nom: String in _acteurs:
		_acteurs[nom].geste = "talk" if nom == qui else ""
	_junior.jouer("talk" if qui == "Junior" and not texte.begins_with("Junior (tout bas)")
		and not _junior.animator.assigned_animation.contains("sit") else _attitude())
	if cadrer and (_acteurs.has(qui) or qui == "Junior"):
		_cadrer(qui)
	_ui.montrer(texte)
	var voix := _sons.dire(texte)
	var reste := voix + 0.35 if voix > 0.0 else maxf(1.8, 0.8 + texte.length() * 0.055)
	_suivante = false
	while reste > 0.0 and not _suivante and not _mise_en_scene.passer:
		await get_tree().process_frame
		reste -= get_process_delta_time()
	# « Passer » ne saute que les films d'ouverture et de fin de scène.


func _attitude() -> String:
	return "sit_idle" if _junior.animator.assigned_animation.contains("sit") else "idle"


func _cadrer(qui: String) -> void:
	var parleur: Node3D = _junior if qui == "Junior" else _acteurs[qui].get_parent()
	var autre: Vector3 = _junior.global_position
	if qui == "Junior":
		var proche := INF
		for nom: String in _acteurs:
			var p: Vector3 = _acteurs[nom].get_parent().global_position
			if p.distance_to(autre) < proche and not nom.begins_with("Élève"):
				proche = p.distance_to(autre)
				parleur = _acteurs[nom].get_parent()
		var face := parleur.global_position
		parleur = _junior
		autre = face
	var axe := (autre - parleur.global_position) * Vector3(1, 0, 1)
	axe = axe.normalized() if axe.length() > 0.1 else Vector3.BACK
	var cote := axe.cross(Vector3.UP)
	if cote.z < 0.0:
		cote = -cote
	var haut := 1.1 if qui == "Patrick" else 1.45
	var recul := minf(parleur.global_position.distance_to(autre), 2.5)
	_mise_en_scene.cadrer(parleur.global_position + axe * (recul + 0.7) + cote * 1.1 + Vector3(0, 1.85, 0),
		parleur.global_position + Vector3(0, haut, 0))


func _parler(repliques: Array, cadrer := true) -> void:
	for texte: String in repliques:
		await _replique(texte, cadrer)


# Renvoie le numéro choisi, après avoir appliqué les jauges et joué la suite.
func _decider(question: String, options: Array, cadrer := true) -> int:
	_ui.montrer("")
	var textes := options.map(func(o: Dictionary) -> String: return o["texte"])
	var n: int = await _choix.demander(question, textes)
	_jauges.changer(options[n]["famille"], options[n]["reputation"])
	await _parler(options[n]["suite"], cadrer)
	return n


func _ouverture() -> void:
	_debut_scene()
	var m := _mise_en_scene
	m.titre("Chapitre 2 — La place", "Lycée Technique Thomas Sankara")
	await m.plan(Vector3(14, 9, 30), Vector3(7, 5, 24), Vector3(0, 2, 8), 4.0)
	m.titre("", "")
	await m.plan(Vector3(-2, 2.2, 20), Vector3(-5, 2.0, 16.5), DEPART + Vector3(0, 1.2, 0), 2.5)
	await _replique("Junior (tout bas) : L’argent du taxi… je le garde. On ne sait jamais !", false)
	_junior.body.rotation.y = PI / 2
	_fin_scene()


func _scene_patrick() -> void:
	_debut_scene()
	_junior.body.rotation.y = atan2(PRES_DU_MAT.x - _junior.global_position.x, PRES_DU_MAT.z - _junior.global_position.z)
	await _parler(["Patrick : Rendez-le-moi !!! C’est mon cartable !",
		"Kevin : Saute, petit ! Saute !!!",
		"Junior (tout bas) : Si je bouge, ils vont tous me regarder…"])
	await _decider("Junior (tout bas) : Qu’est-ce que je fais ?", [
		{"texte": "Rendez-lui son cartable !", "famille": 5, "reputation": -10, "suite": [
			"Junior : Rendez-lui son cartable !!!",
			"Kevin : Oh !!! Voilà le défenseur ! Tiens, prends-le, ton truc.",
			"Patrick : Merci… Tu es dans quelle classe ?",
			"Junior : Pas la tienne. Et fais attention à toi !"]},
		{"texte": "Ce n’est pas mon affaire.", "famille": -5, "reputation": 5, "suite": [
			"Junior (tout bas) : Je ne le connais même pas…",
			"Kevin : Toi, au moins, tu sais te taire. C’est bien !",
			"Patrick : C’est pas drôle !!! Rendez-le !"]},
	])
	var sac: Node3D = get_node("Cartable")
	sac.position = PRES_DU_MAT + Vector3(-0.5, 0.8, -0.3)  # Patrick le récupère
	await _parler(["Élève : La cloche !!! En classe !"], false)
	await _mise_en_scene.fondu(1.0, 0.4)
	sac.hide()
	# Patrick n'est pas dans la classe de Junior.
	_placer("Patrick", Vector3(15, 0, -14), 0.0)
	_acteurs["Patrick"].get_parent().hide()
	_placer("Kevin", _lycee.bancs[7] + _lycee.tourner(Vector3(0.9, 0, 0.9)), -PI / 2 + Lycee.ANGLE)
	_placer("Élève", Vector3(-5, 0, -5), PI)
	_placer("Élève 2", Vector3(-4, 0, -6), PI)
	await _mise_en_scene.fondu(0.0, 0.4)
	_fin_scene()


func _scene_classe() -> void:
	_debut_scene()
	_junior.set_physics_process(false)
	_junior.global_position = _lycee.m(Lycee.PLACE)
	_junior.body.rotation.y = -PI / 2 + Lycee.ANGLE
	_junior.body.position = _lycee.tourner(Vector3(-_junior.RECUL, 0, 0))
	_junior.jouer("sit_idle")
	var niveau := Vector3(0, Lycee.ETAGE, 0)
	var vue_classe := _lycee.m(Vector3(-5.4, 2.8, -5.4) + niveau)
	_mise_en_scene.cadrer(vue_classe, _lycee.m(Vector3(-12, 0.8, -9.5) + niveau))
	await _parler(["M. Ngoma : Asseyez-vous !!! Aujourd’hui, interrogation orale.",
		"M. Ngoma : Junior ! Tu commences."], false)
	var questions := [
		["M. Ngoma : La tension électrique, on la mesure en quoi ?", ["En ampères", "En volts", "En ohms"], 1],
		["M. Ngoma : Douze fois douze ?", ["124", "132", "144"], 2],
		["M. Ngoma : Quel fleuve sépare Brazzaville de Kinshasa ?", ["Le Congo", "Le Niari", "La Sangha"], 0],
	]
	var justes := 0
	for q: Array in questions:
		_mise_en_scene.cadrer(vue_classe, _lycee.m(Vector3(-12, 0.8, -9.5) + niveau))
		await _replique(q[0], false)
		var n: int = await _choix.demander(q[0], q[1])
		var bon: bool = n == q[2]
		justes += int(bon)
		_jauges.changer(3 if bon else -2, 0)
		_mise_en_scene.cadrer(_lycee.m(Vector3(-11.5, 1.8, -8.2) + niveau), _lycee.m(Vector3(-14.4, 1.4, -9) + niveau))
		await _replique("M. Ngoma : Très bien !" if bon else "M. Ngoma : Non !!! Révise tes leçons !", false)
	_mise_en_scene.cadrer(vue_classe, _lycee.m(Vector3(-12, 0.8, -9.5) + niveau))
	await _replique("M. Ngoma : La meilleure note, encore une fois !" if justes == 3
		else "M. Ngoma : Tu peux faire mieux, Junior.", false)
	await _parler(["Kevin : Oh !!! Le chouchou du professeur !",
		"Junior (tout bas) : Tais-toi, tais-toi, tais-toi…"])
	await _mise_en_scene.fondu(1.0, 0.4)
	_junior.body.position = Vector3.ZERO
	_junior.jouer("idle")
	_junior.global_position = _lycee.m(Lycee.PLACE + Vector3(0.6, 0.05, 0))
	_junior.body.rotation.y = 0.0
	_placer("Kevin", RECREATION + Vector3(0.5, 0, -0.5), 0.0)
	_placer("Élève", RECREATION + Vector3(1.5, 0, -0.8), -0.4)
	_placer("Élève 2", RECREATION + Vector3(-0.5, 0, -1.2), 0.3)
	_fin_des_cours()
	await _mise_en_scene.fondu(0.0, 0.4)
	_fin_scene()


func _scene_recreation() -> void:
	_debut_scene()
	await _parler(["Kevin : Eh, l’intello ! Tu sais faire autre chose que lire ?",
		"Junior : Je sais faire plein de choses !",
		"Kevin : Alors viens au terrain après les cours. Sauf si Maman t’attend !!!"])
	# Junior résiste : seule la manière change.
	await _decider("Junior (tout bas) : J’ai des leçons ce soir…", [
		{"texte": "Non merci, je dois réviser.", "famille": 10, "reputation": -10, "suite": [
			"Junior : Non merci. J’ai des leçons à réviser.",
			"Kevin : Des leçons !!! Vous entendez ça ?"]},
		{"texte": "Tes bêtises ne m’intéressent pas !", "famille": 5, "reputation": -15, "suite": [
			"Junior : Tes bêtises ne m’intéressent pas !",
			"Kevin : Tu te crois mieux que nous ?! Tu vas le regretter !"]},
	])
	await _parler(["Élève : Bébé à sa maman !!!",
		"Junior (tout bas) : Qu’ils rigolent… Je m’en fiche."])
	await _mise_en_scene.fondu(1.0, 0.4)
	_placer("Kevin", Lycee.TERRAIN + Vector3(-1, 0, 2.5), 0.0)
	_placer("Élève", Lycee.TERRAIN + Vector3(1.5, 0, 1), -1.2)
	_placer("Élève 2", Lycee.TERRAIN + Vector3(-2.5, 0, 0), 1.4)
	await _mise_en_scene.fondu(0.0, 0.4)
	_fin_scene()


func _scene_sortie() -> void:
	_debut_scene()
	_junior.body.rotation.y = atan2(Lycee.TERRAIN.x - _junior.global_position.x, Lycee.TERRAIN.z - _junior.global_position.z)
	_mise_en_scene.cadrer(Vector3(2.5, 2.4, -1), Lycee.TERRAIN + Vector3(-1, 0.9, 1.5))
	await _parler(["Kevin : Passe !!! Passe le ballon !",
		"Élève : Buuut !!! Kevin, tu es le meilleur !",
		"Junior (tout bas) : Ils rigolent bien, quand même…"], false)
	var reste: int = await _decider("Junior (tout bas) : Juste regarder, ce n’est rien…", [
		{"texte": "Je rentre, Maman m’attend.", "famille": 5, "reputation": -5, "suite": [
			"Junior (tout bas) : Non. Je rentre."]},
		{"texte": "Je regarde une minute…", "famille": -10, "reputation": 5, "suite": [
			"Junior (tout bas) : Une minute… Puis une autre…",
			"Junior (tout bas) : Il fait déjà noir ?! Maman va me tuer !!!"]},
	], false)
	if reste == 1:
		ciel.current_time = 18.6  # la nuit tombe
	await _parler(["Junior (tout bas) : Et si j’avais dit oui ?…"])


func _fin() -> void:
	termine = true
	etape = "fin"
	_debut_scene()
	var m := _mise_en_scene
	m.cadrer(Vector3(5, 2.5, 19), Lycee.PORTAIL + Vector3(0, 2.0, 0))
	await m.plan(Vector3(5, 2.5, 19), Vector3(12, 9, 27), Lycee.PORTAIL + Vector3(0, 2.0, 0), 4.0)
	m.cadrer(Vector3(12, 9, 27), Lycee.PORTAIL + Vector3(0, 2.0, 0))
	m.titre("Fin du chapitre 2", "Être invisible, ça commence à faire mal.")
	await m.fondu(0.55, 1.2)
	m.voile(0.55)
	m._bouton.hide()
	var boutons := HBoxContainer.new()
	_ui.add_child(boutons)
	for reglage in [["Rejouer le chapitre 2", "res://scenes/chapitre2.tscn"], ["Chapitre 1", "res://scenes/chapitre1.tscn"]]:
		var bouton := BoutonTactile.new()
		bouton.text = reglage[0]
		bouton.custom_minimum_size = Vector2(240, 64)
		bouton.pressed.connect(func() -> void: get_tree().change_scene_to_file(reglage[1]))
		boutons.add_child(bouton)
	boutons.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 100)
