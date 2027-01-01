# Un choix de Junior : un murmure, puis deux ou trois réponses à toucher
# (ou les touches 1, 2, 3 au clavier).
extends CanvasLayer

signal choisi(numero: int)

const BoutonTactile = preload("res://scripts/ui/touch_button.gd")

var ouvert := false

var _boite := VBoxContainer.new()


func _ready() -> void:
	layer = 3
	_boite.add_theme_constant_override("separation", 10)
	add_child(_boite)
	_boite.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_boite.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_boite.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_boite.offset_bottom = -90


func demander(question: String, reponses: Array) -> int:
	var titre := Label.new()
	titre.text = question
	titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titre.add_theme_font_size_override("font_size", 26)
	titre.add_theme_color_override("font_color", Color("ffe9a8"))
	titre.add_theme_color_override("font_outline_color", Color.BLACK)
	titre.add_theme_constant_override("outline_size", 8)
	_boite.add_child(titre)
	for i in reponses.size():
		var bouton := BoutonTactile.new()
		bouton.text = "%d.  %s" % [i + 1, reponses[i]]
		bouton.focus_mode = Control.FOCUS_NONE
		bouton.custom_minimum_size = Vector2(460, 62)
		bouton.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		bouton.add_theme_font_size_override("font_size", 24)
		bouton.pressed.connect(repondre.bind(i))
		_boite.add_child(bouton)
	ouvert = true
	return await choisi


func repondre(numero: int) -> void:
	if not ouvert or numero < 0 or numero >= _boite.get_child_count() - 1:
		return
	ouvert = false
	for enfant in _boite.get_children():
		_boite.remove_child(enfant)
		enfant.queue_free()
	choisi.emit(numero)


func _unhandled_key_input(event: InputEvent) -> void:
	if ouvert and event.pressed and not event.echo:
		for i in 3:
			if event.physical_keycode in [KEY_1 + i, KEY_KP_1 + i]:
				repondre(i)
