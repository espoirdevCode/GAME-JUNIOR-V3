# Les commandes à l'écran : objectif, paroles, joystick et bouton d'action.
extends CanvasLayer

signal action  # E ou le bouton
signal suite  # toucher ou Entrée : réplique suivante (jamais E)

const BoutonTactile = preload("res://scripts/ui/touch_button.gd")

var objectif: Label
var dialogue: Label
var commandes: Array[Control] = []

var _junior: CharacterBody3D
var _doigt := -1  # -1 : libre, -2 : souris
var _message_fin := 0


func _init(junior: CharacterBody3D) -> void:
	_junior = junior
	layer = 1


func _ready() -> void:
	objectif = _texte(Control.PRESET_TOP_WIDE)
	dialogue = _texte(Control.PRESET_BOTTOM_WIDE)
	var bouton := BoutonTactile.new()
	bouton.text = "Action (E)"
	bouton.focus_mode = Control.FOCUS_NONE
	bouton.custom_minimum_size = Vector2(140, 64)
	bouton.pressed.connect(func() -> void: action.emit())
	add_child(bouton)
	bouton.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 24)
	bouton.position.y -= 70
	commandes.append(bouton)
	var zone := Panel.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(1, 1, 1, 0.2)
	style.set_corner_radius_all(90)
	zone.add_theme_stylebox_override("panel", style)
	add_child(zone)
	zone.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	zone.offset_left = 30
	zone.offset_right = 210
	zone.offset_top = -270
	zone.offset_bottom = -90
	zone.gui_input.connect(_manette.bind(zone))
	commandes.append(zone)


func montrer_commandes(oui: bool) -> void:
	for c in commandes:
		c.visible = oui
	if not oui:
		_doigt = -1
		_junior.set_touch_direction(Vector2.ZERO)


# Une phrase qui s'efface toute seule, sans arrêter le jeu.
func annoncer(texte: String, secondes := 2.5) -> void:
	montrer(texte)
	_message_fin = Time.get_ticks_msec() + int(secondes * 1000.0)


func montrer(texte: String) -> void:
	_message_fin = 0
	dialogue.text = texte
	dialogue.add_theme_color_override("font_color",
		Color("ffe9a8") if texte.begins_with("Junior (tout bas)") else Color.WHITE)


func _process(_delta: float) -> void:
	if _message_fin > 0 and Time.get_ticks_msec() > _message_fin:
		_message_fin = 0
		dialogue.text = ""


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		suite.emit()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed or event.echo:
		return
	if event.physical_keycode == KEY_E:
		action.emit()
	elif event.physical_keycode == KEY_ENTER:
		suite.emit()
		action.emit()


# Dehors, glisser le doigt (ou la souris, bouton droit) tourne la caméra.
func _unhandled_input(event: InputEvent) -> void:
	var large := get_viewport().get_visible_rect().size.x
	if event is InputEventScreenDrag and event.index != _doigt and event.position.x > large * 0.35:
		_junior.lacet -= event.relative.x * 0.006
	elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION \
			and event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
		_junior.lacet -= event.relative.x * 0.006


func _manette(event: InputEvent, zone: Control) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _doigt == -1:
			_doigt = event.index
			_pousser(event.position, zone)
		elif not event.pressed and event.index == _doigt:
			_lacher()
	elif event is InputEventScreenDrag and event.index == _doigt:
		_pousser(event.position, zone)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and _doigt == -1:
			_doigt = -2
			_pousser(event.position, zone)
		elif not event.pressed and _doigt == -2:
			_lacher()
	elif event is InputEventMouseMotion and _doigt == -2 and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_pousser(event.position, zone)


func _pousser(place: Vector2, zone: Control) -> void:
	var poussee := (place - zone.size * 0.5) / (minf(zone.size.x, zone.size.y) * 0.39)
	_junior.set_touch_direction(poussee)
	_junior.course_tactile = poussee.length() > 1.35


func _lacher() -> void:
	_doigt = -1
	_junior.set_touch_direction(Vector2.ZERO)


func _texte(place: Control.LayoutPreset) -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 26)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 8)
	add_child(label)
	label.set_anchors_and_offsets_preset(place, Control.PRESET_MODE_MINSIZE, 24)
	if place == Control.PRESET_BOTTOM_WIDE:
		label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	return label
