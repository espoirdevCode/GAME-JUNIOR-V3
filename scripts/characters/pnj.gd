# Comportement d'un PNJ, ajouté comme enfant de son modèle : il suit un trajet,
# s'arrête quand Junior approche, se tourne vers lui et le signale.
extends Node

signal approche

const DISTANCE_ARRET := 2.0
const DISTANCE_REPRISE := 3.0
const DISTANCE_ANIMEE := 45.0  # au-delà, la pose se fige (appareils modestes)

var junior: Node3D
var trajet: Array[Vector3] = []  # vide : le personnage reste sur place
var vitesse := 0.85
var en_dialogue := false
var geste := ""  # un geste ponctuel (tendre un objet), prioritaire
var activite := "idle"  # ce qu'il fait quand il reste sur place
var assis := false  # reste assis, sans se tourner
var econome := false  # figer l'animation quand on ne le voit pas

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
	_animer(activite)
	_lecteur.advance(0.0)  # posé dès le départ, même figé ensuite


func _physics_process(delta: float) -> void:
	var ecart := junior.global_position - _modele.global_position
	ecart.y = 0.0
	var distance := ecart.length()
	if econome:
		_lecteur.active = _modele.is_visible_in_tree() and distance < DISTANCE_ANIMEE
	if not _proche and distance < DISTANCE_ARRET:
		_proche = true
		approche.emit()
	elif _proche and distance > DISTANCE_REPRISE:
		_proche = false
	if (_proche or en_dialogue) and not assis:
		_tourner(atan2(ecart.x, ecart.z), delta)
		_animer(geste if geste != "" else ("talk" if en_dialogue else "idle"))
		return
	if trajet.is_empty():
		if not assis:
			_tourner(_angle_repos, delta)
		_animer(activite)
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
