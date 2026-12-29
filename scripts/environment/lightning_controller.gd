# Éclairs : lumière brève sans ombres. Le signal « tonnerre » suit avec un délai.
extends Node3D

signal tonnerre

var actif := false
var _attente := 3.0
var _lumiere := DirectionalLight3D.new()


func _ready() -> void:
	_lumiere.rotation_degrees = Vector3(-60, 40, 0)
	_lumiere.light_color = Color(0.8, 0.85, 1.0)
	_lumiere.visible = false
	add_child(_lumiere)


func _process(delta: float) -> void:
	if not actif:
		return
	_attente -= delta
	if _attente <= 0.0:
		_attente = randf_range(5.0, 14.0)
		frapper()


func frapper() -> void:
	_lumiere.light_energy = 2.5
	_lumiere.visible = true
	var tween := create_tween()
	tween.tween_property(_lumiere, "light_energy", 0.0, 0.35)
	tween.tween_callback(_lumiere.hide)
	get_tree().create_timer(randf_range(0.4, 2.5)).timeout.connect(tonnerre.emit)
