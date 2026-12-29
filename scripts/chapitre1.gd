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

const DEHORS := Vector3(0, 0, 300)  # hors de portée de la caméra intérieure
const SEUIL := Vector3(-3.8, 0, -4)  # porte vue de l'intérieur

# Positions des personnages, objets et lieux de l'histoire.
const POINTS := {
	"Chemise": Vector3(3.2, 0.66, -1.9),
	"Maman": Vector3(-2.5, 0, -2),
	"Seau": Vector3(-4, 0.2, 2),
	"Robinet": DEHORS + Exterieur.ROBINET,
	"Sarah": DEHORS + Vector3(3.0, 0, 9.0),
	"Papa": DEHORS + Vector3(0.2, 0, 19.5),
	"Rue": DEHORS + Vector3(2.3, 0, Exterieur.RUE_Z),
}
const TRAJET_SARAH: Array[Vector3] = [DEHORS + Vector3(3.0, 0, 9.0), DEHORS + Vector3(6.0, 0, 13.5),
	DEHORS + Vector3(1.0, 0, 15.0), DEHORS + Vector3(-2.5, 0, 9.5)]
# [objectif, cible, répliques]
const ETAPES := [
	["Mets ta chemise", "Chemise", ["Maman : Junior ! Debout, ou je viens avec le seau d’eau !", "Junior : Je suis debout !"]],
	["Va voir Maman", "Maman", ["Maman : Ta chemise est à l’envers, monsieur le savant.", "Junior : C’est la mode, Maman.", "Maman : La mode va aller me chercher de l’eau."]],
	["Prends le seau", "Seau", ["Junior : Toujours moi…"]],
	["Sors remplir le seau au robinet de la cour", "Robinet", ["Junior : Plus vite, l’eau… l’école ne va pas m’attendre."]],
	["Rapporte l’eau à Maman", "Maman", ["Maman : Merci, mon fils.", "Maman : Va voir ta sœur dans la cour, elle t’attend. Et ton père est au portail."]],
	["Retrouve Sarah dans la cour", "Sarah", ["Sarah : Grand frère, regarde ! C’est nous quatre.", "Junior : Pourquoi je suis si grand ?", "Sarah : Parce que tu es mon grand frère. Tu m’aides ce soir ?", "Junior : Promis."]],
	["Parle à Papa au portail", "Papa", ["Papa : Tiens, pour le transport.", "Junior : Merci, Papa.", "Papa : Cette année, ta place se mérite.", "Papa : Et choisis bien tes amis."]],
	["Sors dans la rue, direction l’école", "Rue", []],
]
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


func _ready() -> void:
	_ciel_et_lumiere()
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
	Fabrique.porter_haut(_junior.body, false)  # la chemise est sur le lit
	_objets["Chemise"] = _objet(Vector3(0.45, 0.08, 0.35), Color("9fd3e6"), POINTS["Chemise"])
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
		if nom == "Papa":
			modele.rotation.y = PI  # il regarde la maison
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


func _seau(place: Vector3) -> Node3D:
	var seau := Node3D.new()
	seau.position = place
	add_child(seau)
	var forme := CylinderMesh.new()
	forme.top_radius = 0.17
	forme.bottom_radius = 0.13
	forme.height = 0.3
	forme.cap_top = false
	_visuel(seau, Vector3.ZERO, Vector3.ZERO, Color("3a6ea5"), forme)
	var eau := CylinderMesh.new()
	eau.top_radius = 0.155
	eau.bottom_radius = 0.155
	eau.height = 0.02
	_visuel(seau, Vector3(0, 0.1, 0), Vector3.ZERO, Color("7ec8e8"), eau)
	(seau.get_child(1) as Node3D).hide()  # vide
	return seau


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
	_junior.camera_libre = dehors
	_junior.lacet = PI if dehors else 0.0
	(_junior.get_node("Camera3D") as Camera3D).far = 150.0
	_junior.velocity = Vector3.ZERO
	if dehors:
		_junior.global_position = DEHORS + Vector3(-0.4, 0.34, 0.8)
		_junior.body.rotation.y = 0.0
	else:
		_junior.global_position = SEUIL + Vector3(0, 0.02, 0.8)
		_junior.body.rotation.y = 0.0
	_junior.placer_camera()


func sortir() -> void:
	await _traverser(true)


func rentrer() -> void:
	await _traverser(false)


func _traverser(dehors: bool) -> void:
	if _transition or _dehors == dehors:
		return
	_transition = true
	_bloquer(true)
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
	_cinema = true
	_bloquer(true)
	for commande in _commandes:
		commande.hide()
	_fleche.hide()
	_bulle.hide()
	_bouton_action.hide()
	_mise_en_scene.debut()


func _fin_scene() -> void:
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
	_junior.position = Vector3(3.8, 0.62, -2.4)
	_junior.jouer("death", 0.0)  # fin de l'animation : allongé
	anim.seek(anim.current_animation_length, true)
	anim.pause()
	_objectif.text = ""
	_exterieur.show()
	m.voile(1.0)
	m.titre("LE PRIX D’UNE PLACE", "Chapitre 1 — Le réveil")
	m.cadrer(DEHORS + Vector3(5, 13, 36), DEHORS + Vector3(0, 2, 0))
	await m.fondu(0.0, 1.5)
	await m.plan(DEHORS + Vector3(5, 13, 36), DEHORS + Vector3(3, 7, 25), DEHORS + Vector3(0, 2, 0), 4.5)
	m.titre("", "")
	_dialogue.text = "Brazzaville, 7 heures du matin. Le coq chante."
	await m.plan(DEHORS + Vector3(-13, 2.2, 14), DEHORS + Vector3(-6, 2.0, 13), DEHORS + Vector3(-1, 2.0, 0), 4.0)
	await m.plan(DEHORS + Vector3(2.3, 1.7, 22), DEHORS + Vector3(0.5, 1.8, 9), DEHORS + Vector3(-0.4, 1.4, 0), 4.0)
	await m.fondu(1.0, 0.6)
	_exterieur.hide()
	m.cadrer(Vector3(-4, 2.6, 3.5), Vector3(0, 0.8, -1.5))
	_dialogue.text = "La maison s’éveille."
	await m.fondu(0.0, 0.6)
	await m.plan(Vector3(-4, 2.6, 3.5), Vector3(-2, 2.2, 2.5), Vector3(0, 0.8, -1.5), 3.0)
	_dialogue.text = "Maman : Junior ! Debout, ou je viens avec le seau d’eau !"
	await m.plan(Vector3(-0.5, 1.6, 0), Vector3(-1.2, 1.5, -0.4), Vector3(-2.5, 1.2, -2), 3.5)
	anim.play_backwards("jeu/death")
	_dialogue.text = "Junior : Je suis debout, je suis debout…"
	await m.plan(Vector3(1.2, 1.8, -0.2), Vector3(2, 1.7, -0.8), Vector3(3.8, 0.9, -2.4), 3.0)
	_junior.position = Vector3(2.6, 0, -1.2)
	_junior.body.rotation.y = 0.0
	_junior.jouer("idle")
	_exterieur.hide()
	_fin_scene()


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
		place.x = clampf(place.x, -5.2, 5.2)
		place.z = clampf(place.z, -3.7, 3.8)
	_mise_en_scene.cadrer(place, parleur + Vector3(0, haut, 0))


# Fin du chapitre : Junior part sur la route, la caméra s'élève sur le quartier.
func _final() -> void:
	_termine = true
	_debut_scene()
	_objectif.text = ""
	_bouton_action.hide()
	var m := _mise_en_scene
	meteo.changer_meteo("nuageux", 10.0)
	_junior.global_position = DEHORS + Vector3(2.3, 0, Exterieur.RUE_Z + 1.5)
	_junior.marcher_vers(_junior.global_position + Vector3(13, 0, 0), 11.0)
	_dialogue.text = "Junior : Choisir ses amis… comme si c’était si facile."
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
	_mise_en_scene._bouton.hide()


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
	_junior.set_touch_direction((position_locale - centre) / rayon)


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
	if _cinema and event.physical_keycode == KEY_ENTER:
		_mise_en_scene.passer = true
	elif event.physical_keycode in [KEY_E, KEY_ENTER]:
		_interagir()


func _interagir() -> void:
	if _cinema or _transition:
		return
	if _junior.action == "sleep":
		_junior.se_lever()
		return
	if _junior.est_occupe():
		return
	var repliques: Array = ETAPES[_etape][2] if _etape < ETAPES.size() else []
	# L'histoire passe avant les objets du décor.
	if _ligne < 0 and (repliques.is_empty() or not _pres_de_la_cible()):
		var objet := Interactif.proche(get_tree(), _junior.global_position)
		if objet != null:
			(objet.get("action") as Callable).call()
		elif _maison.porte_le_gobelet:
			_maison.deposer_gobelet(_junior, _junior.body)
		return
	var cible: String = ETAPES[_etape][1]
	_ligne += 1
	if _ligne == 0:
		_bloquer(true)
		_bulle.hide()
		if _pnj.has(cible):
			_pnj[cible].en_dialogue = true
			var vers := _position_cible(cible) - _junior.global_position
			_junior.body.rotation.y = atan2(vers.x, vers.z)
			_mise_en_scene.debut()
			_mise_en_scene._bouton.hide()
			for commande in _commandes:
				commande.hide()
		_geste(_etape)
	if _ligne < repliques.size():
		_dialogue.text = repliques[_ligne] + "  ▶"
		_cadrer_replique(repliques[_ligne])
		return
	_ligne = -1
	if _etape == 0:
		_objets["Chemise"].hide()  # Junior l'a enfilée
		Fabrique.porter_haut(_junior.body, true)
	if _pnj.has(cible):
		_pnj[cible].en_dialogue = false
		_mise_en_scene.fin()
		_junior.placer_camera()
		(_junior.get_node("Camera3D") as Camera3D).make_current()
		for commande in _commandes:
			commande.show()
	_etape += 1
	_dialogue.text = ""
	_bloquer(false)


# Le geste qui accompagne chaque étape.
func _geste(etape: int) -> void:
	var cible: String = ETAPES[etape][1]
	if cible in ["Chemise", "Seau"]:
		_junior.play_action("pickup")
		await get_tree().create_timer(0.4).timeout
		_prendre(_objets[cible])
	elif cible == "Robinet":
		_junior.play_action("fix")
		await get_tree().create_timer(0.8).timeout
		(_objets["Seau"].get_child(1) as Node3D).show()  # plein
	elif etape == 4:
		_junior.play_action("interact")
		await get_tree().create_timer(0.4).timeout
		_objets["Seau"].reparent(self)
		_objets["Seau"].global_transform = Transform3D(Basis.IDENTITY, POINTS["Maman"] + Vector3(0.45, 0.16, 0))
	elif cible in ["Sarah", "Papa"]:
		# Sarah donne le dessin, Papa donne le billet.
		var cadeau := _objet(Vector3(0.22, 0.01, 0.16), Color("f5f1e3") if cible == "Sarah" else Color("6fae6a"), Vector3.ZERO)
		_junior.play_action("interact")
		await get_tree().create_timer(0.4).timeout
		_prendre(cadeau)
		await get_tree().create_timer(2.0).timeout
		cadeau.queue_free()  # rangé dans la poche


# Junior ne bouge pas pendant qu'on parle.
func _bloquer(oui: bool) -> void:
	_junior.velocity = Vector3.ZERO
	_junior.set_physics_process(not oui)
	_junior.set_process_unhandled_key_input(not oui)
	_junior.action = ""
	if oui:
		_junior.jouer("idle")


func _process(_delta: float) -> void:
	if _bulle.visible:
		var sarah: Node3D = _pnj["Sarah"].get_parent()
		_bulle.global_position = sarah.global_position + Vector3(0, 1.7, 0)
		if Time.get_ticks_msec() >= _message_fin:
			_bulle.hide()
	if _cinema or _transition:
		return
	# Franchir la porte ouverte fait sortir.
	if not _dehors and _maison.porte_ouverte and _junior.position.z < SEUIL.z + 0.05:
		if _etape == 0:
			_junior.position.z = SEUIL.z + 0.3
			annoncer("Junior : Pas sans ma chemise !")
		else:
			sortir()
		return
	if _etape >= ETAPES.size():
		return
	var cible: String = ETAPES[_etape][1]
	var place := _position_cible(cible)
	var cible_dehors := place.z > DEHORS.z / 2
	if cible_dehors != _dehors:  # la flèche montre d'abord la porte
		place = DEHORS + Vector3(0, 0, 0.5) if _dehors else SEUIL + Vector3(0, 0, 0.4)
	_fleche.position = place + Vector3(0, 2.3, 0)
	_fleche.visible = _ligne < 0
	_objectif.text = "Objectif : " + ETAPES[_etape][0]
	if cible == "Rue" and _dehors and _junior.position.z > DEHORS.z + Exterieur.RUE_Z - 1.0:
		_etape += 1
		_final()
		return
	if _ligne >= 0:
		return
	_dialogue.text = _invite()


# Ce que Junior peut faire là où il est.
func _invite() -> String:
	if Time.get_ticks_msec() < _message_fin:
		return _message
	if _junior.action == "sleep":
		return "E : se lever"
	if _junior.action in ["sit", "ground"]:
		return "C : se relever"
	if _junior.est_occupe():
		return ""
	if _etape < ETAPES.size() and not (ETAPES[_etape][2] as Array).is_empty() and _pres_de_la_cible():
		return "Appuie sur E"
	var objet := Interactif.proche(get_tree(), _junior.global_position)
	if objet != null:
		return (objet.get("invite") as Callable).call()
	if _junior.chaise_proche() != null:
		return "C : s’asseoir sur la chaise"
	return "E : poser le gobelet" if _maison.porte_le_gobelet else ""
