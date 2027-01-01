# Joue le chapitre 1 et vérifie les personnages, les interactions et les collisions.
extends SceneTree

const Animations = preload("res://scripts/characters/character_animation.gd")

var _echecs := 0


func _init() -> void:
	_lancer.call_deferred()


func _verifier(condition: bool, message: String) -> void:
	print(("OK     " if condition else "ECHEC  ") + message)
	if not condition:
		_echecs += 1


func _images(n: int) -> void:
	for i in n:
		await physics_frame


func _lancer() -> void:
	var chapitre: Node3D = load("res://scenes/chapitre1.tscn").instantiate()
	root.add_child(chapitre)
	await _images(5)
	chapitre._mise_en_scene.passer = true
	await _images(40)
	var junior: CharacterBody3D = chapitre._junior
	_verifier(not chapitre._cinema, "la cinématique se termine")

	var lib: AnimationLibrary = Animations.librairie()
	_verifier(lib.get_animation_list().size() == Animations.ALIAS.size() + 1, "toutes les animations sont présentes")
	for nom in ["Junior", "Maman", "Papa", "Sarah"]:
		var perso: Node3D = junior.body if nom == "Junior" else chapitre.get_node(nom)
		var sq: Skeleton3D = perso.get_node("%GeneralSkeleton")
		var lecteur: AnimationPlayer = perso.get_node("Animation")
		var pistes_perdues := 0
		for a in lib.get_animation_list():
			var anim := lib.get_animation(a)
			for t in anim.get_track_count():
				if sq.find_bone(String(anim.track_get_path(t).get_concatenated_subnames())) < 0:
					pistes_perdues += 1
		_verifier(pistes_perdues == 0, "%s : aucune piste sans os (%d)" % [nom, pistes_perdues])
		var bras := sq.find_bone("RightUpperArm")
		var avant := sq.get_bone_pose_rotation(bras)
		var courante := lecteur.current_animation
		lecteur.play("jeu/walk", 0.0)
		lecteur.seek(0.4, true)
		_verifier(not sq.get_bone_pose_rotation(bras).is_equal_approx(avant), nom + " : le squelette bouge")
		var main := sq.get_bone_global_pose(sq.find_bone("RightHand")).origin
		var tete := sq.get_bone_global_pose(sq.find_bone("Head")).origin
		var pied := sq.get_bone_global_pose(sq.find_bone("RightFoot")).origin
		_verifier(tete.y > main.y and main.y > pied.y and pied.y < 0.35, nom + " : debout et à l'endroit")
		lecteur.play(courante)

	var attente: Animation = junior.animator.get_animation("jeu/idle")
	for lecteur: AnimationPlayer in get_nodes_in_group("personnages_animes"):
		_verifier(lecteur.get_animation("jeu/idle") == attente, String(lecteur.get_parent().name) + " : même attente que Junior")
	await _quartier(chapitre)
	var plantes := 0
	for lot: MultiMeshInstance3D in chapitre._exterieur.vegetation.get_children():
		plantes += lot.multimesh.instance_count
	_verifier(plantes > 500, "la végétation est plantée (%d éléments)" % plantes)
	var env: Environment = chapitre.ciel.environment
	_verifier(env.fog_enabled and env.fog_depth_end < chapitre.meteo._brume.mesh.get_aabb().size.x / 2.0,
		"le brouillard noie tout avant la ceinture de brume (%.0f m)" % env.fog_depth_end)

	await _histoire(chapitre, junior)
	chapitre.queue_free()
	await _images(5)

	# Les objets et la physique de la maison, sur un chapitre neuf.
	chapitre = load("res://scenes/chapitre1.tscn").instantiate()
	root.add_child(chapitre)
	await _images(5)
	chapitre._mise_en_scene.passer = true
	await _images(40)
	junior = chapitre._junior
	chapitre._etape = chapitre.ETAPES.size()  # histoire finie : maison libre

	# Assise sur une chaise puis relevé.
	var chaise: RigidBody3D = get_nodes_in_group("chaise")[0]
	# Approche par le côté : devant la chaise, il y a la table.
	junior.global_position = chaise.global_position + chaise.global_basis.x * 0.7 + Vector3(0, 0.02, 0)
	await _images(30)
	var depart := junior.global_position
	for i in 3:
		junior._asseoir()
		await create_timer(3.5).timeout
		_verifier(junior.animator.assigned_animation == "jeu/sit_idle", "Junior s'assoit (%d)" % i)
		var sq: Skeleton3D = junior.body.get_node("%GeneralSkeleton")
		var bassin := sq.global_transform * sq.get_bone_global_pose(sq.find_bone("Hips")).origin
		_verifier(Vector2(bassin.x - chaise.global_position.x, bassin.z - chaise.global_position.z).length() < 0.15, "le bassin est sur le siège")
		junior._asseoir()
		await create_timer(3.0).timeout
		_verifier(junior.action == "" and junior.global_position.distance_to(depart) < 0.1, "Junior se relève au même endroit")

	# La chaise arrête le joueur.
	await _pousser(junior, chaise.global_position + chaise.global_basis.x * 1.2 + Vector3(0, 0.02, 0), Vector2(-chaise.global_basis.x.x, -chaise.global_basis.x.z), 120)
	_verifier(junior.global_position.distance_to(chaise.global_position) > 0.35, "la chaise n'est pas traversée (%.2f)" % junior.global_position.distance_to(chaise.global_position))

	# Le joueur ne traverse ni les murs ni les personnages.
	await _pousser(junior, Vector3(-4, 0.05, 1), Vector2.LEFT, 240)
	_verifier(junior.global_position.x > -5.4, "mur gauche solide (x=%.2f)" % junior.global_position.x)
	var maman: Vector3 = chapitre.POINTS["Maman"]
	await _pousser(junior, maman + Vector3(0, 0.05, 1.2), Vector2.UP, 180)
	_verifier(junior.global_position.z > maman.z + 0.3, "Maman n'est pas traversée")
	await _pousser(junior, Vector3(7.2, 0.05, -1.3), Vector2.UP, 180)
	_verifier(junior.global_position.z > -1.7 or junior.global_position.y > 0.4, "le lit n'est pas traversé")

	var objets_maison: RefCounted = chapitre._maison
	await _pousser(junior, Vector3(6.3, 0.05, -2.2), Vector2.LEFT, 150)
	_verifier(junior.global_position.x > 5.6, "la porte fermée de la chambre arrête Junior")
	await _placer(junior, Vector3(6.0, 0.05, -2.2))
	chapitre._interagir()
	await _images(60)
	await _pousser(junior, Vector3(6.3, 0.05, -2.2), Vector2.LEFT, 150)
	_verifier(objets_maison.chambre_ouverte and junior.global_position.x < 5.0, "porte ouverte : on sort de la chambre")
	await _pousser(junior, Vector3(4.7, 0.05, 0.0), Vector2.RIGHT, 150)
	_verifier(junior.global_position.x < 5.4, "la chambre des parents reste fermée")

	await _objets(chapitre, junior)
	await _tactile(chapitre, junior)
	chapitre.queue_free()
	await _images(5)
	await _choix_du_seau([1, 0])
	await _choix_du_seau([1, 1])
	await _suivre_sarah()

	print("Échecs : ", _echecs)
	quit(1 if _echecs > 0 else 0)


func _quartier(chapitre: Node3D) -> void:
	var depart := {}
	for h: Array in chapitre.HABITANTS:
		var modele: Node3D = chapitre._exterieur.get_node(NodePath(h[0]))
		depart[h[0]] = modele.position
		var lecteur: AnimationPlayer = modele.get_node("Animation")
		if h[3].is_empty():
			_verifier(lecteur.assigned_animation == "jeu/" + h[5], "%s est occupé (%s)" % [h[0], h[5]])
	await _images(600)
	for h: Array in chapitre.HABITANTS:
		var ecart: float = (chapitre._exterieur.get_node(NodePath(h[0])) as Node3D).position.distance_to(depart[h[0]])
		if h[3].is_empty():
			_verifier(ecart < 0.05, h[0] + " reste à sa place")
		else:
			_verifier(ecart > 3.0, "%s se déplace (%.1f m)" % [h[0], ecart])


func _neuf() -> Node3D:
	var chapitre: Node3D = load("res://scenes/chapitre1.tscn").instantiate()
	root.add_child(chapitre)
	await _images(5)
	chapitre._mise_en_scene.passer = true
	await _images(40)
	return chapitre


# Refuser le seau, puis s'excuser (0) ou se défendre (1).
func _choix_du_seau(reponses: Array) -> void:
	var excuse: bool = reponses[1] == 0
	var chapitre := await _neuf()
	var junior: CharacterBody3D = chapitre._junior
	var papa: Node3D = chapitre._pnj["Papa"].get_parent()
	await _aller(chapitre, junior, "Maman")
	chapitre._interagir()
	var vu_papa := false
	for i in 6000:
		if chapitre._choix.ouvert and not reponses.is_empty():
			chapitre._choix.repondre(reponses.pop_front())
		vu_papa = vu_papa or papa.visible
		if reponses.is_empty() and chapitre._ligne < 0:
			break
		var fini := false
		for bouton: Button in chapitre.find_children("*", "Button", true, false):
			fini = fini or bouton.text == "Rejouer la partie"
		if fini:
			break
		await physics_frame
	_verifier(vu_papa, "refus : Maman appelle Papa")
	if excuse:
		_verifier(chapitre._etape == 1 and not chapitre._cinema and not papa.visible, "excuses : l'histoire continue, Papa repart")
		_verifier(chapitre._jauges.famille == 40 and chapitre._jauges.reputation == 55, "excuses : jauges")
		_verifier(junior.is_physics_processing(), "excuses : Junior peut bouger")
	else:
		var rejouer := false
		for bouton: Button in chapitre.find_children("*", "Button", true, false):
			rejouer = rejouer or bouton.text == "Rejouer la partie"
		_verifier(rejouer and chapitre._cinema and chapitre._etape == 0, "se défendre : partie terminée avec « Rejouer la partie »")
		chapitre._interagir()
		_verifier(chapitre._ligne >= 0 or chapitre._etape == 0, "plus rien ne répond après la fin")
	chapitre.queue_free()
	await _images(5)


func _suivre_sarah() -> void:
	var chapitre := await _neuf()
	var junior: CharacterBody3D = chapitre._junior
	var sarah: Node3D = chapitre._pnj["Sarah"].get_parent()
	chapitre._etape = chapitre.ETAPES.size()
	chapitre._pnj["Sarah"].set_physics_process(false)
	sarah.global_position = chapitre.PLACE_TELE
	chapitre._suivi.activer()
	chapitre._maison.porte_ouverte = false
	await _placer(junior, Vector3(4.3, 0.05, 3.1))
	chapitre._jauges.changer(-20, 0)
	chapitre._suivi._demander()
	_verifier(not chapitre._suivi.suit, "Famille basse : Sarah refuse de suivre")
	chapitre._jauges.changer(40, 0)
	chapitre._suivi._demander()
	_verifier(chapitre._suivi.suit, "Famille haute : Sarah accepte de suivre")
	await _marcher(junior, Vector3(1.8, 0, 2.6))
	await _marcher(junior, Vector3(-2.5, 0, 2.2))
	await _images(240)
	var ecart := sarah.global_position.distance_to(junior.global_position)
	_verifier(ecart < 1.8, "Sarah suit Junior dans la maison (%.2f m)" % ecart)
	await chapitre.sortir()
	await _images(120)
	_verifier(sarah.global_position.distance_to(junior.global_position) < 2.5, "Sarah suit Junior dehors")
	chapitre._suivi._demander()
	var la := sarah.global_position
	await _marcher(junior, chapitre.DEHORS + Vector3(3.0, 0, 9.0))
	_verifier(sarah.global_position.distance_to(la) < 0.05, "Sarah reste quand on le lui demande")
	chapitre.queue_free()
	await _images(5)


func _pousser(junior: CharacterBody3D, depart: Vector3, direction: Vector2, duree: int) -> void:
	junior.global_position = depart
	junior.velocity = Vector3.ZERO
	await _images(3)
	junior.set_touch_direction(direction)
	await _images(duree)
	junior.set_touch_direction(Vector2.ZERO)


func _placer(junior: CharacterBody3D, place: Vector3) -> void:
	junior.global_position = place
	junior.velocity = Vector3.ZERO
	await _images(20)


func _objets(chapitre: Node3D, junior: CharacterBody3D) -> void:
	var maison: RefCounted = chapitre._maison
	for cas in [["porte", Vector3(-3.8, 0.02, -3.1), "porte_ouverte"], ["tiroir", Vector3(-4.3, 0.02, -0.8), "tiroir_ouvert"]]:
		await _placer(junior, cas[1])
		chapitre._interagir()
		await _images(60)
		_verifier(maison.get(cas[2]) == true, cas[0] + " : ouvert ou allumé")
		chapitre._interagir()
		await _images(60)
		_verifier(maison.get(cas[2]) == false, cas[0] + " : refermé ou éteint")

	await _placer(junior, Vector3(0.6, 0.02, 0.3))
	chapitre._interagir()
	_verifier(maison.radio_allumee, "radio : allumée")
	chapitre._interagir()
	await _images(30)
	_verifier(junior.action == "dance", "Junior danse")
	chapitre._interagir()
	_verifier(not maison.radio_allumee and junior.action == "", "radio éteinte, la danse s'arrête")

	await _actions(chapitre, junior)

	await _placer(junior, Vector3(-0.2, 0.02, 0.3))
	chapitre._interagir()
	await _images(10)
	_verifier(maison.gobelet.get_parent() == chapitre._main, "gobelet ramassé")
	await _placer(junior, Vector3(1.5, 0.02, 1.5))
	chapitre._interagir()
	await _images(10)
	_verifier(maison.gobelet.get_parent() == chapitre and maison.gobelet.global_position.y < 0.2, "gobelet posé au sol")
	chapitre._interagir()
	await _images(10)
	_verifier(maison.porte_le_gobelet, "gobelet repris là où il a été posé")

	await _placer(junior, Vector3(6.35, 0.02, -2.9))
	var depart := junior.global_position
	chapitre._interagir()
	await create_timer(3.5).timeout
	_verifier(junior.action == "sleep" and junior.global_position.y > 0.5, "Junior s'allonge sur le lit")
	chapitre._interagir()
	await create_timer(3.0).timeout
	_verifier(junior.action == "" and junior.global_position.distance_to(depart) < 0.1, "Junior se relève du lit")

	# Saut puis atterrissage.
	await _placer(junior, Vector3(1.5, 0.02, 2.0))
	junior.request_touch_jump()
	var vues := {}
	for i in 90:
		await physics_frame
		vues[junior.animator.assigned_animation] = true
	_verifier(vues.has("jeu/jump_start") and vues.has("jeu/jump_land"), "saut : élan et atterrissage " + str(vues.keys()))

	# Une chaise cède quand on la pousse.
	var chaise: RigidBody3D = get_nodes_in_group("chaise")[0]
	var avant := chaise.global_position
	var axe := chaise.global_basis.x
	await _pousser(junior, avant + axe * 0.8 + Vector3(0, 0.02, 0), Vector2(-axe.x, -axe.z), 150)
	_verifier(chaise.global_position.distance_to(avant) > 0.1, "la chaise se pousse (%.2f m)" % chaise.global_position.distance_to(avant))


func _actions(chapitre: Node3D, junior: CharacterBody3D) -> void:
	# Courir dans un mur : « Aïe ».
	var chocs: Array = []
	junior.choc.connect(func(o: Node) -> void: chocs.append(o))
	junior.course_tactile = true
	await _placer(junior, Vector3(-3.0, 0.05, 1.0))
	junior.course_tactile = true
	junior.set_touch_direction(Vector2.LEFT)
	await _images(80)
	junior.set_touch_direction(Vector2.ZERO)
	_verifier(chocs.size() == 1, "courir dans un mur : Junior se cogne (%d)" % chocs.size())
	await create_timer(2.5).timeout
	await _pousser(junior, Vector3(-4, 0.05, 1), Vector2.LEFT, 90)
	_verifier(chocs.size() == 1, "marcher dans un mur : rien")

	chapitre._changer_de_zone(true)
	await _placer(junior, chapitre.DEHORS + chapitre.Exterieur.ROBINET + Vector3(0.8, 0.05, 0.3))
	chapitre._interagir()
	await create_timer(1.3).timeout
	_verifier(chapitre._exterieur.eau_robinet.coule, "se laver les mains : l'eau coule")
	await create_timer(2.5).timeout
	_verifier(not chapitre._actions.occupe and junior.is_physics_processing(), "Junior repart après s'être lavé les mains")
	var porte: Vector3 = chapitre.DEHORS + chapitre.Exterieur.DOUCHE + Vector3(-1.7, 0.05, -0.4)
	await _placer(junior, porte)
	chapitre._interagir()
	_verifier(chapitre._cinema, "toilettes : la scène démarre")
	await create_timer(9.0).timeout
	_verifier(not chapitre._cinema and junior.global_position.distance_to(porte) < 0.6, "Junior ressort des toilettes")
	chapitre._changer_de_zone(false)


func _doigt(index: int, place: Vector2, appuye: bool) -> void:
	var toucher := InputEventScreenTouch.new()
	toucher.index = index
	toucher.position = root.get_final_transform() * place
	toucher.pressed = appuye
	Input.parse_input_event(toucher)
	Input.flush_buffered_events()


func _tactile(chapitre: Node3D, junior: CharacterBody3D) -> void:
	await _placer(junior, Vector3(1.5, 0.02, 2.0))
	var joystick: Control = chapitre.find_child("JoystickZone", true, false)
	var centre := joystick.get_global_rect().get_center()
	_doigt(0, centre + Vector2(60, 0), true)
	await _images(30)
	_verifier(junior.touch_direction.x > 0.5 and junior.global_position.x > 1.6, "tactile : le joystick déplace Junior")
	var saut: Button = null
	for bouton: Button in chapitre.find_children("*", "Button", true, false):
		if bouton.text == "Sauter":
			saut = bouton
	_doigt(1, saut.get_global_rect().get_center(), true)
	await _images(10)
	_verifier(junior.global_position.y > 0.1, "tactile : sauter avec un 2e doigt pendant qu'on marche")
	_doigt(1, saut.get_global_rect().get_center(), false)
	_doigt(0, centre, false)
	await _images(60)
	_verifier(junior.touch_direction == Vector2.ZERO, "tactile : relâcher arrête Junior")


# Une seule pression : les répliques doivent ensuite s'enchaîner toutes seules.
func _dialoguer(chapitre: Node3D, etape: int, reponses: Array = []) -> void:
	chapitre._interagir()
	for i in 3600:
		if chapitre._etape > etape and chapitre._ligne < 0:
			break
		if chapitre._choix.ouvert and not reponses.is_empty():
			chapitre._choix.repondre(reponses.pop_front())
		await physics_frame
	await create_timer(2.6).timeout


func _aller(chapitre: Node3D, junior: CharacterBody3D, nom: String) -> void:
	var place: Vector3 = chapitre._position_cible(nom)
	await _placer(junior, place * Vector3(1, 0, 1) + Vector3(0.9, 0.05, 0.3))


# Marche réellement (sans téléportation) jusqu'à un point, quelle que soit la caméra.
func _marcher(junior: CharacterBody3D, but: Vector3, images := 900) -> bool:
	for i in images:
		var ecart := but - junior.global_position
		ecart.y = 0.0
		if ecart.length() < 0.35:
			junior.set_touch_direction(Vector2.ZERO)
			return true
		var local := ecart.normalized().rotated(Vector3.UP, -junior.lacet)
		junior.set_touch_direction(Vector2(local.x, local.z))
		await physics_frame
	junior.set_touch_direction(Vector2.ZERO)
	return false


func _histoire(chapitre: Node3D, junior: CharacterBody3D) -> void:
	var dehors: Vector3 = chapitre.DEHORS
	var sarah: Node3D = chapitre._pnj["Sarah"].get_parent()

	var papa: Node3D = chapitre._pnj["Papa"].get_parent()
	_verifier(not papa.visible, "Papa absent au réveil")
	await _aller(chapitre, junior, "Maman")
	await _dialoguer(chapitre, 0, [0])
	_verifier(chapitre._etape == 1, "Maman envoie chercher l'eau (une seule pression)")
	_verifier(chapitre._jauges.famille == 60 and chapitre._jauges.reputation == 45, "obéir : Famille monte, Réputation baisse")

	# Sortie par la porte, à pied.
	await _placer(junior, Vector3(-3.8, 0.02, -3.1))
	chapitre._interagir()
	await _images(60)
	await _marcher(junior, Vector3(-3.8, 0, -4.4), 150)
	await create_timer(5.0).timeout
	_verifier(chapitre._dehors and chapitre._exterieur.visible, "franchir la porte mène dehors")
	_verifier(junior.global_position.distance_to(dehors + Vector3(-0.4, 0, 6.2)) < 0.3, "Junior descend le perron")

	# Collisions dehors.
	await _placer(junior, dehors + Vector3(3.0, 0.05, 4.5))
	await _pousser(junior, dehors + Vector3(3.0, 0.05, 4.5), Vector2.DOWN, 240)  # caméra retournée : vers -Z
	_verifier(junior.global_position.z > dehors.z + 1.8, "le mur de la maison est solide (z=%.2f)" % (junior.global_position.z - dehors.z))
	var camera: Camera3D = junior.get_node("Camera3D")
	_verifier(camera.global_position.z > junior.global_position.z - 4.3, "caméra attachée à Junior")
	await _pousser(junior, dehors + Vector3(18, 0.05, 10), Vector2.LEFT, 240)  # vers +X
	_verifier(junior.global_position.x < dehors.x + 20, "la clôture est solide (x=%.2f)" % junior.global_position.x)

	# Perron : monter à pied jusqu'à la porte et rentrer.
	await _placer(junior, dehors + Vector3(-0.4, 0.05, 5))
	_verifier(await _marcher(junior, dehors + Vector3(-0.1, 0, 0.8)), "Junior remonte le perron")
	_verifier(junior.global_position.y > 0.25, "il est sur la terrasse (y=%.2f)" % junior.global_position.y)
	chapitre._interagir()
	await create_timer(2.0).timeout
	_verifier(not chapitre._dehors, "retour dans la maison")
	await chapitre.sortir()
	await _images(20)

	var fabrique = load("res://scripts/characters/character_factory.gd")
	await _aller(chapitre, junior, "Seau")
	chapitre._interagir()
	_verifier(chapitre._ligne < 0 and junior.is_physics_processing(), "un murmure ne bloque pas Junior")
	await create_timer(1.5).timeout
	_verifier(chapitre._objets["Seau"].get_parent() == chapitre._main_gauche, "le seau est dans la main gauche")
	junior.set_touch_direction(Vector2(1, 0))
	await _images(30)
	_verifier(junior.animator.assigned_animation == "seau/porter", "marche de porteur avec le seau")
	junior.set_touch_direction(Vector2.ZERO)
	await _images(30)
	_verifier(junior.animator.assigned_animation == "seau/porter_idle", "attente de porteur à l'arrêt")
	_verifier(await _marcher(junior, dehors + chapitre.Exterieur.ROBINET + Vector3(0.7, 0, 0.6)), "chemin libre jusqu'au robinet")
	chapitre._interagir()
	await create_timer(2.2).timeout
	_verifier(chapitre._exterieur.eau_robinet.coule, "l'eau coule du robinet")
	await create_timer(3.0).timeout
	_verifier(not chapitre._exterieur.eau_robinet.coule and junior.porte_seau and junior.is_physics_processing(), "robinet fermé, seau repris")
	_verifier(chapitre._etape == 3 and chapitre._objets["Seau"].get_child(1).visible, "le seau est rempli")
	_verifier(await _marcher(junior, dehors + chapitre.Exterieur.DOUCHE + Vector3(0.2, 0, -0.5), 1500), "chemin libre jusqu'à la douche")
	chapitre._interagir()
	await create_timer(9.0).timeout
	_verifier(chapitre._etape == 4 and not chapitre._cinema and not chapitre._objets["Seau"].get_child(1).visible, "Junior s'est lavé")
	await chapitre.rentrer()
	await _aller(chapitre, junior, "Chemise")
	chapitre._interagir()
	await create_timer(1.0).timeout
	_verifier(chapitre._etape == 5 and fabrique.haut_porte(junior.body), "Junior porte sa chemise")
	await _aller(chapitre, junior, "Maman")
	await _dialoguer(chapitre, 5)
	_verifier(chapitre._etape == 6 and papa.visible, "Papa arrive après la demande de Maman")

	await chapitre.sortir()
	await _placer(junior, sarah.global_position + Vector3(0, 0.05, -1.5))
	await _images(30)
	_verifier(chapitre._ligne >= 0, "Sarah engage la conversation d'elle-même")
	_verifier(chapitre._mise_en_scene.camera.current, "dialogue filmé en champ-contrechamp")
	for i in 3600:
		if chapitre._etape > 6:
			break
		if chapitre._choix.ouvert:
			chapitre._interagir()  # E ne choisit pas à la place du joueur
			_verifier(chapitre._choix.ouvert, "le choix attend le joueur")
			chapitre._choix.repondre(0)
		await physics_frame
	# Après le dessin, l'orage : la scène est jouée en entier, sans « Passer ».
	_verifier(chapitre._etape == 7 and chapitre._cinema and chapitre.meteo.meteo == "orage", "l'orage éclate")
	var pluie_max := 0.0
	var course := false
	var traversee := false
	var table_basse := Rect2(3.5, 1.45, 0.5, 0.9)
	var table_repas := Rect2(-0.5, -1.0, 1.4, 0.8)
	for i in 3600:
		if not chapitre._cinema:
			break
		pluie_max = maxf(pluie_max, chapitre.meteo.valeurs["pluie"])
		course = course or junior.animator.assigned_animation == "jeu/run"
		var ou := Vector2(sarah.global_position.x, sarah.global_position.z)
		traversee = traversee or table_basse.has_point(ou) or table_repas.has_point(ou)
		await physics_frame
	_verifier(not chapitre._cinema and camera.current, "dessin reçu, caméra rendue au joueur")
	var au_salon: Node3D = chapitre._pnj["Sarah"].get_parent()
	_verifier(au_salon.global_position.distance_to(chapitre.PLACE_TELE) < 0.1
		and au_salon.get_node("Animation").assigned_animation == "jeu/sit_idle", "Sarah est assise au salon")
	_verifier(chapitre.has_node("EcranTele"), "la télé est allumée")
	_verifier(not traversee, "Sarah contourne les tables")
	_verifier(pluie_max > 0.8, "il pleut fort (%.2f)" % pluie_max)
	_verifier(course, "les enfants courent")
	_verifier(chapitre._exterieur.has_node("Ville"), "la ville entoure la parcelle")
	chapitre._changer_de_zone(true)
	junior.global_position = chapitre.DEHORS + Vector3(9.5, 0.05, 29)
	junior.lacet = 0.0
	junior.set_touch_direction(Vector2(0, 1))
	for i in 900:
		if junior.global_position.z - chapitre.DEHORS.z > 49.0:
			break
		await physics_frame
	junior.set_touch_direction(Vector2.ZERO)
	_verifier(junior.global_position.z - chapitre.DEHORS.z > 49.0 and junior.global_position.y > -0.5,
		"Junior marche de la rue au boulevard (z = %.1f)" % (junior.global_position.z - chapitre.DEHORS.z))
	chapitre._changer_de_zone(false)
	junior.global_position = Vector3(-1.2, 0.02, 0.8)
	for habitant in chapitre.HABITANTS:
		_verifier(chapitre._exterieur.has_node(NodePath(habitant[0])), "habitant présent : " + habitant[0])
	_verifier(not chapitre._dehors and chapitre.meteo.abri, "ils sont à l'abri dans la maison")
	var textes: Array = chapitre._dispute.DEBUT + chapitre._dispute.GRONDE
	var a_lire: Array = [chapitre._dispute.CHOIX]
	for etape in chapitre.ETAPES:
		a_lire.append_array(etape[2])
	while not a_lire.is_empty():
		var element: Variant = a_lire.pop_front()
		if element is String:
			textes.append(element)
			continue
		textes.append(element["question"])
		for option: Dictionary in element["options"]:
			a_lire.append_array(option.get("suite", []))
	for replique: String in textes:
		_verifier(chapitre.Sons.VOIX.has(replique), "réplique avec fichier de voix prévu : " + replique)
	await chapitre.sortir()

	_verifier(await _marcher(junior, dehors + Vector3(1.0, 0, 18.6), 1500), "chemin libre jusqu'à Papa")
	await _dialoguer(chapitre, 7)
	_verifier(chapitre._etape == 8, "Papa a parlé")

	# Le portail puis la rue, à pied : la cinématique de fin se lance.
	_verifier(await _marcher(junior, dehors + Vector3(2.3, 0, 22), 900), "le portail est franchissable")
	await _marcher(junior, dehors + Vector3(2.3, 0, 25), 300)
	await _images(10)
	_verifier(chapitre._termine and chapitre._cinema, "la cinématique de fin démarre")
	chapitre._mise_en_scene.passer = true
	await _images(60)
	var rejouer := false
	for bouton: Button in chapitre.find_children("*", "Button", true, false):
		rejouer = rejouer or bouton.text == "Rejouer le chapitre"
	_verifier(rejouer, "écran de fin avec « Rejouer »")
