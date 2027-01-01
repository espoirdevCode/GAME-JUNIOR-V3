# Les deux jauges visibles : Famille et Réputation (popularité auprès des autres).
extends CanvasLayer

const DEPART := 50

static var report: Array = []  # [famille, réputation] à la fin du chapitre précédent

var famille := DEPART
var reputation := DEPART

var _barres := {}
var _effet := Label.new()
var _fondu: Tween


func _ready() -> void:
	layer = 2
	var boite := VBoxContainer.new()
	boite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boite.position = Vector2(16, 12)
	add_child(boite)
	for reglage in [["Famille", Color("5fbf6a")], ["Réputation", Color("e8a33d")]]:
		var ligne := HBoxContainer.new()
		boite.add_child(ligne)
		var nom := _texte(reglage[0])
		nom.custom_minimum_size = Vector2(120, 0)
		ligne.add_child(nom)
		var barre := ProgressBar.new()
		barre.custom_minimum_size = Vector2(150, 18)
		barre.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		barre.show_percentage = false
		barre.value = DEPART
		for paire in [["fill", reglage[1]], ["background", Color(0, 0, 0, 0.6)]]:
			var style := StyleBoxFlat.new()
			style.bg_color = paire[1]
			style.set_corner_radius_all(6)
			barre.add_theme_stylebox_override(paire[0], style)
		ligne.add_child(barre)
		_barres[reglage[0]] = barre
	_effet = _texte("")
	boite.add_child(_effet)


func _texte(contenu: String) -> Label:
	var label := Label.new()
	label.text = contenu
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 6)
	return label


# Reprend les jauges du chapitre précédent, s'il a été joué.
func reprendre() -> void:
	if report.size() == 2:
		changer(report[0] - famille, report[1] - reputation)
		_effet.text = ""


func changer(effet_famille: int, effet_reputation: int) -> void:
	famille = clampi(famille + effet_famille, 0, 100)
	reputation = clampi(reputation + effet_reputation, 0, 100)
	create_tween().tween_property(_barres["Famille"], "value", float(famille), 0.6)
	create_tween().tween_property(_barres["Réputation"], "value", float(reputation), 0.6)
	var effets := PackedStringArray()
	for paire in [["Famille", effet_famille], ["Réputation", effet_reputation]]:
		if paire[1] != 0:
			effets.append("%s %+d" % paire)
	_effet.text = "   ".join(effets)
	_effet.modulate.a = 1.0
	if _fondu:
		_fondu.kill()
	_fondu = create_tween()
	_fondu.tween_interval(2.5)
	_fondu.tween_property(_effet, "modulate:a", 0.0, 0.8)
