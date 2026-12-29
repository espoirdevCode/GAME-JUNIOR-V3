# Mise en scène : caméra, bandes noires, fondus, titres et bouton « Passer ».
extends CanvasLayer

var passer := false
var camera := Camera3D.new()

var _haut := ColorRect.new()
var _bas := ColorRect.new()
var _voile := ColorRect.new()
var _titre := Label.new()
var _sous_titre := Label.new()
var _bouton: Button
var _mouvement: Tween


func _ready() -> void:
	layer = 0  # sous les textes et les boutons du jeu
	camera.far = 150.0
	add_child(camera)
	for bande: ColorRect in [_haut, _bas]:
		bande.color = Color.BLACK
		bande.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bande)
	_haut.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_bas.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_voile.color = Color.BLACK
	_voile.modulate.a = 0.0
	_voile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_voile)
	_voile.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var centre := VBoxContainer.new()
	centre.alignment = BoxContainer.ALIGNMENT_CENTER
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centre)
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for reglage in [[_titre, 64], [_sous_titre, 30]]:
		var label: Label = reglage[0]
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", reglage[1])
		label.add_theme_color_override("font_outline_color", Color.BLACK)
		label.add_theme_constant_override("outline_size", 10)
		centre.add_child(label)


func bouton_passer(bouton: Button) -> void:
	_bouton = bouton
	bouton.text = "Passer ▶▶"
	bouton.custom_minimum_size = Vector2(150, 56)
	bouton.focus_mode = Control.FOCUS_NONE
	bouton.pressed.connect(func() -> void: passer = true)
	add_child(bouton)
	bouton.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 16)
	bouton.hide()


func bandes(visibles: bool) -> void:
	var tween := create_tween().set_parallel()
	var h := 72.0 if visibles else 0.0
	tween.tween_property(_haut, "offset_bottom", h, 0.4)
	tween.tween_property(_bas, "offset_top", -h, 0.4)


func debut() -> void:
	passer = false
	camera.make_current()
	bandes(true)
	if _bouton:
		_bouton.show()


func fin() -> void:
	_arreter()
	titre("", "")
	_voile.modulate.a = 0.0
	bandes(false)
	if _bouton:
		_bouton.hide()


func titre(grand: String, petit := "") -> void:
	_titre.text = grand
	_sous_titre.text = petit


func voile(opacite: float) -> void:
	_voile.modulate.a = opacite


# Attend une durée, interrompue par « Passer ».
func attendre(secondes: float) -> void:
	# Temps du jeu, comme les travellings : un appareil lent ne coupe pas les plans.
	var ecoule := 0.0
	while ecoule < secondes and not passer:
		await get_tree().process_frame
		ecoule += get_process_delta_time()


func fondu(opacite: float, duree: float) -> void:
	if passer:
		_voile.modulate.a = opacite
		return
	create_tween().tween_property(_voile, "modulate:a", opacite, duree)
	await attendre(duree)


# Plan fixe ou travelling de « de » à « vers », en regardant « regard ».
func plan(de: Vector3, vers: Vector3, regard: Vector3, duree: float) -> void:
	cadrer(de, regard)
	if passer:
		return
	_mouvement = create_tween()
	_mouvement.tween_method(func(t: float) -> void: cadrer(de.lerp(vers, t), regard), 0.0, 1.0, duree) \
		.set_trans(Tween.TRANS_SINE)
	await attendre(duree)
	_arreter()


func cadrer(position_camera: Vector3, regard: Vector3) -> void:
	camera.global_position = position_camera
	camera.look_at(regard)


func _arreter() -> void:
	if _mouvement:
		_mouvement.kill()
