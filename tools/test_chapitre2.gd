# Joue le chapitre 2 du début à la fin, en choisissant et en marchant aux buts.
# godot --headless --path . -s tools/test_chapitre2.gd
extends SceneTree

var _echecs := 0


func _init() -> void:
	_jouer.call_deferred()


func _verifier(ok: bool, quoi: String) -> void:
	print(("OK    " if ok else "ECHEC ") + quoi)
	if not ok:
		_echecs += 1


func _jouer() -> void:
	load("res://scripts/story/jauges.gd").report = [70, 40]
	var c: Node3D = load("res://scenes/chapitre2.tscn").instantiate()
	root.add_child(c)
	await process_frame
	_verifier(c._jauges.famille == 70 and c._jauges.reputation == 40, "les jauges viennent du chapitre 1")
	var vues: Array[String] = []
	var limite := Time.get_ticks_msec() + 600000
	while not c.termine and Time.get_ticks_msec() < limite:
		await process_frame
		c._mise_en_scene.passer = true
		c._suivante = true
		if c._choix.ouvert:
			c._choix.repondre(0)
		elif not c._occupe and c._cible != Vector3.INF:
			if not c.etape in vues:
				vues.append(c.etape)
				var nom: String = c.etape
				# La place du but est libre : Junior peut s'y tenir.
				var essai: Vector3 = c._cible + Vector3(0, 0.05, 0.9 if c.etape != "classe" else 0.0)
				c._junior.global_position = essai
				for i in 20:
					await physics_frame
				_verifier(c._junior.global_position.y > -0.1, "Junior tient debout au but « %s »" % nom)
				c._agir()
	_verifier(c.termine, "le chapitre va jusqu'au bout")
	_verifier(vues == ["entrer", "patrick", "classe", "kevin", "sortie"], "toutes les étapes : %s" % str(vues))
	_verifier(c._jauges.famille == 70 + 5 - 1 + 10 + 5, "jauge Famille après les choix (%d)" % c._jauges.famille)
	print("Échecs : ", _echecs)
	quit(1 if _echecs > 0 else 0)
