# Comportement d'un PNJ, ajouté comme enfant de son modèle : il suit un trajet,
# s'arrête quand Junior approche, se tourne vers lui et le signale.
extends Node

signal approche

const DISTANCE_ARRET := 2.0
const DISTANCE_REPRISE := 3.0

var junior: Node3D
var trajet: Array[Vector3] = []  # vide : le personnage reste sur place
var vitesse := 0.85
var en_dialogue := false

var _point := 0
var _pause := 0.0
var _proche := false
var _modele: Node3D
var _lecteur: AnimationPlayer
var _angle_repos := 0.0


func _ready() -> void:
	_modele = get_parent()
	_lecteur = _modele.get_node("Animation")
	_angle_repos = _modele.rotation.y
	_lecteur.playback_default_blend_time = 0.25
	_animer("idle")


func _physics_process(delta: float) -> void:
	var ecart := junior.global_position - _modele.global_position
	ecart.y = 0.0
	var distance := ecart.length()
	if not _proche and distance < DISTANCE_ARRET:
		_proche = true
		approche.emit()
	elif _proche and distance > DISTANCE_REPRISE:
		_proche = false
	if _proche or en_dialogue:
		_tourner(atan2(ecart.x, ecart.z), delta)
		_animer("talk" if en_dialogue else "idle")
		return
	if trajet.is_empty():
		_tourner(_angle_repos, delta)
		_animer("idle")
		return
	if _pause > 0.0:
		_pause -= delta
		_animer("idle")
		return
	var vers := trajet[_point] - _modele.global_position
	vers.y = 0.0
	if vers.length() < 0.15:
		_point = (_point + 1) % trajet.size()
		_pause = 1.5
		return
	_modele.global_position += vers.normalized() * minf(vitesse * delta, vers.length())
	_tourner(atan2(vers.x, vers.z), delta)
	_animer("walk")


func _tourner(angle: float, delta: float) -> void:
	_modele.rotation.y = lerp_angle(_modele.rotation.y, angle, minf(8.0 * delta, 1.0))


func _animer(nom: String) -> void:
	if _lecteur.assigned_animation != "jeu/" + nom:
		_lecteur.play("jeu/" + nom)
