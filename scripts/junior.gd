extends CharacterBody3D

signal choc(obstacle: Node)  # Junior s'est cogné en courant

const Fabrique = preload("res://scripts/characters/character_factory.gd")
const ACTIONS := {KEY_F: "fight", KEY_T: "talk", KEY_C: "sit", KEY_K: "death", KEY_R: "fix", KEY_G: "pickup", KEY_V: "dance", KEY_X: "roll", KEY_H: "hit", KEY_P: "push", KEY_J: "jab"}

const PORTER := preload("res://assets/Characters/Mixamo/porter_seau.res")
const VITESSE_SEAU := 1.3  # on ne court pas avec un seau
const BRAS := ["LeftShoulder", "LeftUpperArm", "LeftLowerArm", "LeftHand"]
const RECUL := 0.3  # la pose assise recule le bassin de 0,3 m : il tombe sur le siège

@export var walk_speed: float = 1.6
@export var run_speed: float = 4.0
@export var jump_velocity: float = 4.5
@export var acceleration: float = 14.0
@export var rotation_speed: float = 10.0
@export var force_poussee: float = 60.0  # newtons

var touch_direction := Vector2.ZERO
var lacet := 0.0  # orientation de la caméra autour de Junior
var camera_libre := false  # dehors : la caméra évite les murs
var touch_jump_requested := false
var course_tactile := false  # joystick tiré à fond
var _choc_apres := 0  # pas deux « Aïe » coup sur coup
var animator: AnimationPlayer
var porte_seau := false  # change la marche et l'attente
var action := ""  # action en cours (combat, assis...), vide si libre

var body: Node3D
var _forme: CollisionShape3D
var _installe := false  # sur une chaise ou sur le lit
var _place_debout := Vector3.ZERO  # où revenir en se relevant


func _ready() -> void:
	# Junior et les obstacles du monde partagent la couche physique 1.
	# Le masque explicite évite qu'une future configuration de couches
	# désactive silencieusement les collisions du joueur.
	collision_layer = 1
	collision_mask = 1 | 2  # 2 : troncs et poteaux, ignorés par la caméra
	floor_snap_length = 0.3
	var forme := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.25
	capsule.height = 1.65
	forme.shape = capsule
	forme.position.y = 0.825
	add_child(forme)
	_forme = forme
	var camera := Camera3D.new()
	camera.name = "Camera3D"
	camera.position = Vector3(0, 2.5, 4.2)
	camera.rotation.x = -0.314
	add_child(camera)
	body = Fabrique.creer("Junior")
	add_child(body)
	animator = body.find_children("*", "AnimationPlayer", true, false)[0]
	animator.playback_default_blend_time = 0.2
	animator.animation_finished.connect(_on_animation_finished)
	_preparer_seau()
	jouer("idle")


func jouer(nom: String, fondu := -1.0) -> void:
	var clip := _clip(nom)
	if not animator.has_animation(clip):
		return
	animator.clear_queue()
	# Le clip de porteur avance moins vite que la marche du jeu : on l'accélère.
	animator.play(clip, fondu, 1.25 if clip == "seau/porter" else 1.0)


func _clip(nom: String) -> String:
	if porte_seau:
		if nom in ["walk", "run", "sprint"]:
			return "seau/porter"
		if nom == "idle":
			return "seau/porter_idle"
	return "jeu/" + nom


# Marche : ton animation Mixamo. Attente : l'idle habituel, avec le bras gauche
# qui garde la pose du porteur.
func _preparer_seau() -> void:
	var marche: Animation = PORTER.get_animation("porter")
	var attente: Animation = animator.get_animation("jeu/idle").duplicate()
	for t in attente.get_track_count():
		var chemin := attente.track_get_path(t)
		if not String(chemin.get_concatenated_subnames()) in BRAS:
			continue
		var source := marche.find_track(chemin, attente.track_get_type(t))
		if source < 0:
			continue
		while attente.track_get_key_count(t) > 0:
			attente.track_remove_key(t, 0)
		attente.track_insert_key(t, 0.0, marche.track_get_key_value(source, 0))
	var librairie := AnimationLibrary.new()
	librairie.add_animation("porter", marche)
	librairie.add_animation("porter_idle", attente)
	animator.add_animation_library("seau", librairie)


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed or event.echo or not ACTIONS.has(event.physical_keycode):
		return
	var wanted: String = ACTIONS[event.physical_keycode]
	if wanted == "sit":
		_asseoir()
	elif action in ["sit", "ground"]:
		if wanted == "talk" and action == "sit":
			jouer("sit_talk")
	elif action == "" and is_on_floor():
		play_action(wanted)


# Chaise la plus proche (groupe "chaise", son axe Z indique l'avant).
func chaise_proche() -> Node3D:
	for chaise: Node3D in get_tree().get_nodes_in_group("chaise"):
		if Vector2(chaise.global_position.x - global_position.x, chaise.global_position.z - global_position.z).length() < 1.1:
			return chaise
	return null


func _asseoir() -> void:
	if action == "sit":
		play_action("stand")
	elif action == "ground":
		action = ""
	elif action == "" and is_on_floor():
		var chaise := chaise_proche()
		if chaise == null:
			action = "ground"
			jouer("ground", 0.6)
			return
		# Junior se place devant le siège, se tourne, puis s'assoit.
		action = "turn"
		velocity = Vector3.ZERO
		# Sur une chaise, la capsule debout chevaucherait le siège et la table.
		_installer()
		var avant := chaise.global_basis.z
		var tween := create_tween().set_parallel()
		tween.tween_property(self, "global_position", chaise.global_position + avant * RECUL, 0.4)
		tween.tween_property(body, "rotation:y", lerp_angle(body.rotation.y, atan2(avant.x, avant.z), 1.0), 0.4)
		jouer("walk")
		tween.chain().tween_callback(play_action.bind("sit"))


func _installer() -> void:
	_installe = true
	_place_debout = global_position
	_forme.disabled = true
	velocity = Vector3.ZERO


# Vrai tant que Junior n'est pas libre de ses mouvements.
func est_occupe() -> bool:
	return _installe or action in ["sit", "ground", "turn", "stand", "sleep", "wake"]


func se_coucher(place: Vector3) -> void:
	if action != "" or not is_on_floor():
		return
	_installer()
	action = "sleep"
	global_position = place
	body.rotation.y = 0.0
	jouer("death", 0.6)  # la fin de cette animation est la pose allongée


func se_lever() -> void:
	if action != "sleep":
		return
	action = "wake"
	animator.play("jeu/death", 0.0, -1.5, true)


func play_action(animation_name: String) -> void:
	if animator.has_animation("jeu/" + animation_name):
		action = animation_name
		jouer(animation_name)


func _on_animation_finished(finished: StringName) -> void:
	if finished == &"jeu/sit":
		jouer("sit_idle")  # reste assis jusqu'à la touche C
	elif finished == &"jeu/stand" and _installe:
		jouer("walk")
		var tween := create_tween()
		tween.tween_property(self, "global_position", _place_debout, 0.4)
		tween.tween_callback(_se_liberer)
	elif finished == &"jeu/death" and action == "wake":
		global_position = _place_debout
		_se_liberer()
	elif finished != &"jeu/death" and finished != &"jeu/walk":
		action = ""


func _se_liberer() -> void:
	_installe = false
	_forme.disabled = false
	action = ""
	jouer("idle")


func _physics_process(delta: float) -> void:
	if _installe:  # les tweens placent Junior, la physique attend
		touch_jump_requested = false
		if touch_direction.length() > 0.1 or Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down") != Vector2.ZERO \
				or [KEY_W, KEY_A, KEY_S, KEY_D].any(Input.is_physical_key_pressed):
			if action == "sleep":
				se_lever()
			elif animator.assigned_animation == "jeu/sit_idle":
				_asseoir()
		return
	if not is_on_floor():
		velocity += get_gravity() * delta

	var input := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	# Touches physiques : WASD sur QWERTY, ZQSD sur AZERTY.
	var keys := Vector2(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	if keys != Vector2.ZERO:
		input = keys.normalized()
	if touch_direction.length() > 0.1:
		input = touch_direction

	var jump := Input.is_action_just_pressed("ui_accept") or touch_jump_requested
	touch_jump_requested = false
	if porte_seau:
		jump = false

	# Assis, par terre ou couché : bouger suffit pour se relever.
	if input != Vector2.ZERO:
		if action == "sleep":
			se_lever()
		elif action in ["sit", "ground"] and animator.assigned_animation in ["jeu/sit_idle", "jeu/ground"]:
			_asseoir()

	# Bouger ou sauter interrompt combat, discussion et mort (pas le fait d'être assis).
	if action in ["fight", "jab", "talk", "death", "fix", "pickup", "dance", "push", "interact"] and (input != Vector2.ZERO or jump):
		action = ""
	if action != "":
		input = Vector2.ZERO
		jump = false

	if jump and is_on_floor():
		velocity.y = jump_velocity
		jouer("jump_start", 0.1)
		animator.queue("jeu/jump")

	var direction := Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, lacet)
	var speed := run_speed if Input.is_key_pressed(KEY_SHIFT) or course_tactile else walk_speed
	if Input.is_physical_key_pressed(KEY_B):
		speed = run_speed * 1.5
	if Input.is_physical_key_pressed(KEY_CTRL):
		speed = walk_speed * 0.6
	if porte_seau:
		speed = minf(speed, VITESSE_SEAU)
	var target := direction * speed
	velocity.x = move_toward(velocity.x, target.x, acceleration * delta)
	velocity.z = move_toward(velocity.z, target.z, acceleration * delta)
	if direction != Vector3.ZERO:
		body.rotation.y = lerp_angle(body.rotation.y, atan2(direction.x, direction.z), rotation_speed * delta)

	var elan := Vector3(velocity.x, 0, velocity.z)
	move_and_slide()
	_pousser_les_objets()
	_se_cogner(elan)
	placer_camera()
	if action == "":
		_update_motion(Vector2(velocity.x, velocity.z).length())


# En courant droit dans un mur ou quelqu'un : Junior encaisse et s'arrête.
func _se_cogner(elan: Vector3) -> void:
	if action != "" or elan.length() < 3.0 or Time.get_ticks_msec() < _choc_apres:
		return
	for i in get_slide_collision_count():
		var contact := get_slide_collision(i)
		var obstacle := contact.get_collider() as Node
		var normale := contact.get_normal()
		if obstacle is RigidBody3D or absf(normale.y) > 0.5 or normale.dot(elan.normalized()) > -0.75:
			continue
		_choc_apres = Time.get_ticks_msec() + 2000
		velocity = Vector3.ZERO
		play_action("hit" if obstacle.name == "CollisionBody" else "hit_head")
		choc.emit(obstacle)
		return


# Un CharacterBody3D ne pousse pas les corps rigides tout seul.
func _pousser_les_objets() -> void:
	for i in get_slide_collision_count():
		var contact := get_slide_collision(i)
		var objet := contact.get_collider() as RigidBody3D
		if objet != null:
			var direction := -contact.get_normal().slide(Vector3.UP)
			objet.apply_central_force(direction.normalized() * force_poussee)


func _update_motion(speed: float) -> void:
	var wanted := "idle"
	if not is_on_floor():
		if animator.assigned_animation == "jeu/jump_start":
			return
		wanted = "jump"
	elif Input.is_physical_key_pressed(KEY_CTRL):
		wanted = "crouch_walk" if speed > 0.15 else "crouch"
	elif speed > 4.6:
		wanted = "sprint"
	elif speed > 2.4:
		wanted = "run"
	elif speed > 0.15:
		wanted = "walk"
	elif animator.assigned_animation in ["jeu/jump_start", "jeu/jump"]:
		wanted = "jump_land"
	elif animator.assigned_animation == "jeu/jump_land" and animator.is_playing():
		return
	if animator.assigned_animation != _clip(wanted):
		jouer(wanted)


func set_touch_direction(value: Vector2) -> void:
	touch_direction = value.limit_length(1.0)
	if value == Vector2.ZERO:
		course_tactile = false


func request_touch_jump() -> void:
	touch_jump_requested = true


# Caméra à la troisième personne, derrière Junior selon le lacet.
func placer_camera() -> void:
	var camera := get_node("Camera3D") as Camera3D
	var voulue := global_position + Vector3(0, 2.5, 4.2).rotated(Vector3.UP, lacet)
	if camera_libre:
		var tete := global_position + Vector3(0, 1.5, 0)
		var requete := PhysicsRayQueryParameters3D.create(tete, voulue, 1, [get_rid()])
		var impact := get_world_3d().direct_space_state.intersect_ray(requete)
		if impact:
			voulue = (impact["position"] as Vector3).move_toward(tete, 0.25)
	camera.global_position = voulue
	camera.rotation = Vector3(-0.314, lacet, 0)


# Marche scriptée (cinématiques) : sans physique, sur une ligne dégagée.
func marcher_vers(cible: Vector3, duree: float) -> Tween:
	var ecart := cible - global_position
	body.rotation.y = atan2(ecart.x, ecart.z)
	jouer("walk")
	var tween := create_tween()
	tween.tween_property(self, "global_position", cible, duree)
	tween.tween_callback(jouer.bind("idle"))
	return tween
