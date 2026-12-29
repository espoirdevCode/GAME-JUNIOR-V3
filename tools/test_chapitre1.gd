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
	chapitre._passer = true
	await _images(30)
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

	# Parcours complet des six étapes.
	for etape in chapitre.ETAPES.size():
		junior.global_position = chapitre.POINTS[chapitre.ETAPES[etape][1]][0] * Vector3(1, 0, 1) + Vector3(0.9, 0.05, 0.3)
		await _images(3)
		for i in chapitre.ETAPES[etape][2].size() + 1:
			chapitre._interagir()
			await _images(40)
		await create_timer(2.6).timeout
		_verifier(chapitre._etape == etape + 1, "étape : " + chapitre.ETAPES[etape][0])
		if etape == 0:
			var tenue: ShaderMaterial = junior.body.get_meta("tenue")
			_verifier(tenue.get_shader_parameter("haut_porte") == true, "Junior porte sa chemise")
		if etape == 2:
			_verifier(chapitre._objets["Seau"].get_parent() == chapitre._main, "le seau est dans la main droite")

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
	var maman: Vector3 = chapitre.POINTS["Maman"][0]
	await _pousser(junior, maman + Vector3(0, 0.05, 1.2), Vector2.UP, 180)
	_verifier(junior.global_position.z > maman.z + 0.3, "Maman n'est pas traversée")
	await _pousser(junior, Vector3(3.8, 0.05, 0), Vector2.UP, 180)
	_verifier(junior.global_position.z > -1.7 or junior.global_position.y > 0.4, "le lit n'est pas traversé")

	print("Échecs : ", _echecs)
	quit(1 if _echecs > 0 else 0)


func _pousser(junior: CharacterBody3D, depart: Vector3, direction: Vector2, duree: int) -> void:
	junior.global_position = depart
	junior.velocity = Vector3.ZERO
	await _images(3)
	junior.set_touch_direction(direction)
	await _images(duree)
	junior.set_touch_direction(Vector2.ZERO)
