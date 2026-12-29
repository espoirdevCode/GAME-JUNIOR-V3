# Bouton qui répond aussi au deuxième doigt, pendant que le premier tient le
# joystick (un Button ordinaire ne reçoit que la souris émulée du premier).
extends Button


func _input(event: InputEvent) -> void:
	var toucher := event as InputEventScreenTouch
	if toucher != null and toucher.pressed and toucher.index > 0 and is_visible_in_tree() \
			and get_global_rect().has_point(toucher.position):
		pressed.emit()
		get_viewport().set_input_as_handled()
