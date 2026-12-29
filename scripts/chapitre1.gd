# Chapitre 1 : « Le réveil ». Réutilise le décor de niveau.gd.
extends "res://scripts/decor.gd"

const Junior = preload("res://scripts/junior.gd")
const Fabrique = preload("res://scripts/characters/character_factory.gd")
const PhysicsFactory = preload("res://scripts/physics/physics_factory.gd")
const Objets = preload("res://scripts/world/house_objects.gd")
const Interactif = preload("res://scripts/world/interactable.gd")
const BoutonTactile = preload("res://scripts/ui/touch_button.gd")

# Positions des personnages et des objets.
const POINTS := {
	"Chemise": [Vector3(3.2, 0.66, -1.9), Color("9fd3e6")],
	"Maman": [Vector3(-2.5, 0, -2), Color("e8c21f")],
	"Seau": [Vector3(-4, 0.2, 2), Color("3a6ea5")],
	"Sarah": [Vector3(2.8, 0, 1.8), Color("d6548a")],
	"Papa": [Vector3(-0.3, 0, -2.8), Color("4f5d3a")],
}
# [objectif, cible, répliques]
const ETAPES := [
	["Mets ta chemise", "Chemise", ["Maman : Junior ! Debout, ou je viens avec le seau d’eau !", "Junior : Je suis debout !"]],
	["Va voir Maman", "Maman", ["Maman : Ta chemise est à l’envers, monsieur le savant.", "Junior : C’est la mode, Maman.", "Maman : La mode va aller me chercher de l’eau."]],
	["Prends le seau", "Seau", ["Junior : Toujours moi…"]],
	["Rapporte l’eau à Maman", "Maman", ["Maman : Merci, mon fils. Va voir ta sœur, elle t’attend."]],
	["Parle à Sarah", "Sarah", ["Sarah : Grand frère, regarde ! C’est nous quatre.", "Junior : Pourquoi je suis si grand ?", "Sarah : Parce que tu es mon grand frère. Tu m’aides ce soir ?", "Junior : Promis."]],
	["Parle à Papa avant de partir", "Papa", ["Papa : Tiens, pour le transport.", "Junior : Merci, Papa.", "Papa : Choisis bien tes amis."]],
]

var _junior: CharacterBody3D
var _etape := 0
var _ligne := -1  # -1 : aucun dialogue ouvert
var _objectif: Label
var _dialogue: Label
var _fleche: Label3D


var _objets := {}
var _main: BoneAttachment3D
var _cinema := true
var _passer := false
var _camera: Camera3D
var _joystick_touch_index := -1  # -1 : libre, -2 : souris, sinon index du doigt
var _maison: Objets
var _message := ""
var _message_fin := 0


func _ready() -> void:
	_ciel_et_lumiere()
	_maison_interieur()
	_maison = Objets.new(self)
	_maison.construire()
	_personnages()
	_aide()
	_cinematique()


func _maison_interieur() -> void:
	_bloc(Vector3(0, -0.2, 0), Vector3(11, 0.2, 8), Color("8a5a3c"))
	# Mur du fond, ouvert à l'emplacement de la porte (x de -4,35 à -3,25).
	_bloc(Vector3(-4.925, 0, -4), Vector3(1.15, 2.8, 0.2), Color("d9a566"))
	_bloc(Vector3(1.125, 0, -4), Vector3(8.75, 2.8, 0.2), Color("d9a566"))
	_bloc(Vector3(-3.8, 2.1, -4), Vector3(1.1, 0.7, 0.2), Color("d9a566"))
	for x in [-5.5, 5.5]:
		_bloc(Vector3(x, 0, 0), Vector3(0.2, 2.8, 8), Color("c98f5a"))
	var devant := StaticBody3D.new()  # mur invisible côté caméra
	devant.position = Vector3(0, 1.4, 4)
	add_child(devant)
	_forme(devant, Vector3(11, 2.8, 0.2))
	_bloc(Vector3(3.8, 0, -2.7), Vector3(2, 0.5, 2.2), Color("6b4a32"))  # lit
	_visuel(self, Vector3(3.8, 0.56, -2.7), Vector3(1.9, 0.12, 2.1), Color("e9e2d0"))
	_visuel(self, Vector3(1.6, 1.6, -3.88), Vector3(1.2, 0.9, 0.05), Color("8cc4e8"))  # fenêtre
	_bloc(Vector3(0.2, 0, -0.6), Vector3(1.4, 0.75, 0.8), Color("7a4a24"))  # table
	_visuel(self, Vector3(0.5, 0.87, -0.6), Vector3(0.4, 0.24, 0.18), Color("333333"))  # radio
	_chaise(Vector3(-1, 0, -0.6), PI / 2)
	_chaise(Vector3(1.4, 0, -0.6), -PI / 2)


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

	_visuel(chaise, Vector3(0, 0.42, 0), siege, Color("a9713d"))
	_visuel(chaise, Vector3(0, 0.75, -0.2), dossier, Color("a9713d"))
	for x in [-0.18, 0.18]:
		for z in [-0.18, 0.18]:
			_visuel(chaise, Vector3(x, 0.2, z), Vector3(0.06, 0.4, 0.06), Color("6b4a32"))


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
	for nom: String in POINTS:
		var base: Vector3 = POINTS[nom][0]
		var couleur: Color = POINTS[nom][1]
		if nom == "Chemise":
			_objets[nom] = _objet(Vector3(0.45, 0.08, 0.35), couleur, base)
		elif nom == "Seau":
			_objets[nom] = _objet(Vector3(0.28, 0.32, 0.28), couleur, base)
		else:
			var pnj := Fabrique.creer(nom)
			pnj.position = base

			# Les PNJ restent animés par leur AnimationPlayer, mais leur
			# enveloppe physique est indépendante du squelette et de ses os.
			# La forme hérite de l'échelle du modèle (Maman/Papa/Sarah).
			var corps := StaticBody3D.new()
			corps.name = "CollisionBody"
			corps.collision_layer = 1
			corps.collision_mask = 1
			PhysicsFactory.ajouter_capsule(corps, 0.24, 1.65, Vector3(0, 0.825, 0))
			pnj.add_child(corps)

			add_child(pnj)
			var lecteur: AnimationPlayer = pnj.find_children("*", "AnimationPlayer", true, false)[0]
			lecteur.play("jeu/idle")
			var etiquette := Label3D.new()
			etiquette.text = nom
			etiquette.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			etiquette.position = base + Vector3(0, 2.0 if nom != "Sarah" else 1.4, 0)
			add_child(etiquette)


func _prendre(objet: Node3D) -> void:
	objet.reparent(_main)
	objet.position = Vector3.ZERO


func _attendre(secondes: float) -> void:
	var fin := Time.get_ticks_msec() + int(secondes * 1000)
	while Time.get_ticks_msec() < fin and not _passer:
		await get_tree().process_frame


func _plan(de: Vector3, vers: Vector3, regard: Vector3, replique: String, duree: float) -> void:
	_dialogue.text = replique
	_camera.position = de
	_camera.look_at(regard)
	create_tween().tween_property(_camera, "position", vers, duree)
	await _attendre(duree)


func _cinematique() -> void:
	_bloquer(true)
	_fleche.hide()
	_camera = Camera3D.new()
	add_child(_camera)
	_camera.make_current()
	var anim: AnimationPlayer = _junior.animator
	_junior.position = Vector3(3.8, 0.62, -2.4)
	_junior.jouer("death", 0.0)  # fin de l'animation : allongé
	anim.seek(anim.current_animation_length, true)
	anim.pause()
	_objectif.text = "Brazzaville, 6 h du matin   (Entrée : passer)"
	await _plan(Vector3(-4, 2.6, 3.5), Vector3(-2, 2.2, 2.5), Vector3(0, 0.8, -1.5), "Le coq chante. La maison s’éveille.", 4.0)
	await _plan(Vector3(-0.5, 1.6, 0), Vector3(-1.2, 1.5, -0.4), Vector3(-2.5, 1.2, -2), "Maman : Junior ! Debout, ou je viens avec le seau d’eau !", 4.0)
	anim.play_backwards("jeu/death")
	await _plan(Vector3(1.2, 1.8, -0.2), Vector3(2, 1.7, -0.8), Vector3(3.8, 0.9, -2.4), "Junior : Je suis debout, je suis debout…", 3.5)
	_junior.position = Vector3(2.6, 0, -1.2)
	_junior.body.rotation.y = 0.0
	_junior.jouer("idle")
	_cinema = false
	_dialogue.text = ""
	(_junior.get_node("Camera3D") as Camera3D).make_current()
	_bloquer(false)
	_fleche.show()


func _aide() -> void:
	var calque := CanvasLayer.new()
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
	boutons.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 24)
	boutons.position.y -= 70  # au-dessus de la ligne de dialogue
	_fleche = Label3D.new()
	_fleche.text = "▼"
	_fleche.font_size = 96
	_fleche.modulate = Color.YELLOW
	_fleche.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(_fleche)
	_manette(calque)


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


func _pres_de_la_cible() -> bool:
	var ecart: Vector3 = _junior.position - POINTS[ETAPES[_etape][1]][0]
	return Vector2(ecart.x, ecart.z).length() < 1.6


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed or event.echo:
		return
	if _cinema and event.physical_keycode == KEY_ENTER:
		_passer = true
	elif event.physical_keycode in [KEY_E, KEY_ENTER]:
		_interagir()


func _interagir() -> void:
	if _cinema:
		return
	if _junior.action == "sleep":
		_junior.se_lever()
		return
	if _junior.est_occupe():
		return
	# L'histoire passe avant les objets du décor.
	if _ligne < 0 and (_etape >= ETAPES.size() or not _pres_de_la_cible()):
		var objet := Interactif.proche(get_tree(), _junior.global_position)
		if objet != null:
			(objet.get("action") as Callable).call()
		elif _maison.porte_le_gobelet:
			_maison.deposer_gobelet(_junior, _junior.body)
		return
	var repliques: Array = ETAPES[_etape][2]
	_ligne += 1
	if _ligne == 0:
		_bloquer(true)
		_geste(_etape)
	if _ligne < repliques.size():
		_dialogue.text = repliques[_ligne] + "  ▶"
		return
	_ligne = -1
	if _etape == 0:
		_objets["Chemise"].hide()  # Junior l'a enfilée
		Fabrique.porter_haut(_junior.body, true)
	_etape += 1
	_dialogue.text = ""
	_bloquer(false)


# Le geste qui accompagne chaque étape.
func _geste(etape: int) -> void:
	if etape in [0, 2]:
		_junior.play_action("pickup")
		await get_tree().create_timer(0.4).timeout
		_prendre(_objets[ETAPES[etape][1]])
	elif etape == 3:
		_junior.play_action("interact")
		await get_tree().create_timer(0.4).timeout
		_objets["Seau"].reparent(self)
		_objets["Seau"].position = POINTS["Maman"][0] + Vector3(0.45, 0.16, 0)
	elif etape in [4, 5]:
		# Sarah donne le dessin, Papa donne le billet.
		var cadeau := _objet(Vector3(0.22, 0.01, 0.16), Color("f5f1e3") if etape == 4 else Color("6fae6a"), Vector3.ZERO)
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
	if _cinema:
		return
	if _etape >= ETAPES.size():
		_fleche.hide()
		_objectif.text = "Fin du chapitre 1\n« Choisis bien tes amis. »"
	else:
		_fleche.position = POINTS[ETAPES[_etape][1]][0] + Vector3(0, 2.2, 0)
		_objectif.text = "Objectif : " + ETAPES[_etape][0]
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
	if _etape < ETAPES.size() and _pres_de_la_cible():
		return "Appuie sur E"
	var objet := Interactif.proche(get_tree(), _junior.global_position)
	if objet != null:
		return (objet.get("invite") as Callable).call()
	if _junior.chaise_proche() != null:
		return "C : s’asseoir sur la chaise"
	return "E : poser le gobelet" if _maison.porte_le_gobelet else ""
