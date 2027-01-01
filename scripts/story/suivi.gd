# Junior peut demander à Sarah de le suivre. Elle accepte selon la jauge Famille.
# Elle marche sur ses traces : elle passe donc là où il est passé.
extends Node

const Interactif = preload("res://scripts/world/interactable.gd")
const Chemin = preload("res://scripts/world/chemin.gd")

const SEUIL_FAMILLE := 50
const DISTANCE := 1.3

var suit := false

var _chapitre: Node3D
var _sarah: Node3D
var _lecteur: AnimationPlayer
var _traces: Array[Vector3] = []


func _init(chapitre: Node3D) -> void:
	_chapitre = chapitre


# Disponible après la scène de l'orage.
func activer() -> void:
	_sarah = _chapitre._pnj["Sarah"].get_parent()
	_lecteur = _sarah.get_node("Animation")
	Interactif.creer(_sarah, Vector3.ZERO,
		func() -> String: return "E : dire à Sarah de rester" if suit else "E : demander à Sarah de te suivre",
		_demander, 1.1)


func _demander() -> void:
	if suit:
		arreter()
		_chapitre.annoncer("Sarah : D’accord, je reste ici.")
	elif _chapitre._jauges.famille < SEUIL_FAMILLE:
		_chapitre.annoncer("Sarah : Non… Tu n’es pas gentil avec moi.")
	else:
		_partir()
		_chapitre.annoncer("Sarah : D’accord, j’arrive !")


func _partir() -> void:
	suit = true
	_collision(false)
	_traces.clear()
	var junior: CharacterBody3D = _chapitre._junior
	var depart := _sarah.global_position
	# Assise sur le canapé : elle en sort par le même côté qu'elle y est entrée.
	if depart.distance_to(_chapitre.PLACE_TELE) < 0.3:
		var bout := Vector3(4.25, 0, 3.1)
		depart = Vector3(4.28, 0, 1.9)
		_sarah.global_position = depart
		_traces.append(bout)
		depart = bout
	var exclus: Array[RID] = [junior.get_rid(), (_sarah.get_node("CollisionBody") as CollisionObject3D).get_rid()]
	_traces.append_array(Chemin.trouver(_sarah.get_world_3d(), depart, junior.global_position, exclus))


func arreter() -> void:
	if not suit:
		return
	suit = false
	_traces.clear()
	_collision(true)
	_lecteur.play("jeu/idle")


# Junior change de zone (porte de la maison) : Sarah passe avec lui.
func transporter() -> void:
	if not suit:
		return
	_traces.clear()
	_sarah.global_position = _chapitre._junior.global_position + Vector3(0.6, 0, 0)


func _collision(active: bool) -> void:
	for forme: CollisionShape3D in _sarah.get_node("CollisionBody").find_children("*", "CollisionShape3D", true, false):
		forme.disabled = not active


func _physics_process(delta: float) -> void:
	if not suit or _chapitre._cinema or _chapitre._ligne >= 0:
		return
	var junior: CharacterBody3D = _chapitre._junior
	var ici := junior.global_position
	if junior.is_on_floor() and (_traces.is_empty() or _traces[-1].distance_to(ici) > 0.25):
		_traces.append(ici)
	var ecart := ici - _sarah.global_position
	ecart.y = 0.0
	if ecart.length() <= DISTANCE or _traces.is_empty():
		_tourner(ecart, delta)
		_animer("idle")
		return
	var court := ecart.length() > 3.0
	var vers := _traces[0] - _sarah.global_position
	_sarah.global_position = _sarah.global_position.move_toward(_traces[0], (4.2 if court else 1.9) * delta)
	if _sarah.global_position.distance_to(_traces[0]) < 0.1:
		_traces.remove_at(0)
	_tourner(vers, delta)
	_animer("run" if court else "walk")


func _tourner(vers: Vector3, delta: float) -> void:
	_sarah.global_rotation.y = lerp_angle(_sarah.global_rotation.y, atan2(vers.x, vers.z), minf(8.0 * delta, 1.0))


func _animer(nom: String) -> void:
	if _lecteur.assigned_animation != "jeu/" + nom:
		_lecteur.play("jeu/" + nom)
