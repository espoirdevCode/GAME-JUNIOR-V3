# Objets utilisables de la maison : porte, lit, commode, radio, gobelet.
# Chaque objet a sa propre logique ; le reste du décor reste inerte.
extends RefCounted

const Interactif = preload("res://scripts/world/interactable.gd")

const PORTE := Vector3(-3.8, 0, -4)
const LIT := Vector3(7.2, 0.62, -2.4)
const PORTE_CHAMBRE := Vector3(5.5, 0, -2.2)
const PORTE_PARENTS := Vector3(5.5, 0, 0.0)
const COMMODE := Vector3(-5.15, 0, -0.8)
const RADIO := Vector3(0.5, 0.87, -0.6)
const GOBELET := Vector3(-0.2, 0.81, -0.6)

var porte: Node3D
var tiroir: Node3D
var gobelet: Node3D
var porte_ouverte := false
var chambre_ouverte := false
var tiroir_ouvert := false
var radio_allumee := false
var porte_le_gobelet := false

var _chapitre: Node3D
var _note: Label3D
var _cible_gobelet: Node3D


func _init(chapitre: Node3D) -> void:
	_chapitre = chapitre


func construire() -> void:
	_porte()
	_portes_chambres()
	_toilettes()
	_commode()
	_radio()
	_gobelet()
	Interactif.creer(_chapitre, Vector3(LIT.x, 0, LIT.z),
		func() -> String: return "E : s’allonger sur le lit", _dormir, 1.6)


func _porte() -> void:
	porte = Node3D.new()  # charnière
	porte.position = PORTE + Vector3(-0.55, 0, 0)
	_chapitre.add_child(porte)
	var battant := AnimatableBody3D.new()
	# Le battant suit sa charnière (le parent) : avec la synchronisation activée,
	# sa collision risque de rester à l'emplacement de la porte fermée.
	battant.sync_to_physics = false
	battant.position = Vector3(0.55, 1.05, 0)
	porte.add_child(battant)
	var taille := Vector3(1.1, 2.1, 0.08)
	_chapitre._forme(battant, taille)
	_chapitre._visuel(battant, Vector3.ZERO, taille, Color("4a2d18"))
	# Au-delà du battant : la lumière de la cour et un palier. Franchir la porte
	# ouverte mène à la parcelle (voir chapitre1.gd).
	_chapitre._visuel(_chapitre, PORTE + Vector3(0, 1.05, -0.75), Vector3(1.8, 2.3, 0.05), Color("f7e3b5"))
	var palier := StaticBody3D.new()
	palier.position = PORTE + Vector3(0, -0.1, -0.45)
	_chapitre.add_child(palier)
	_chapitre._forme(palier, Vector3(1.4, 0.2, 0.7))
	_chapitre._visuel(palier, Vector3.ZERO, Vector3(1.4, 0.2, 0.7), Color("9a8a70"))
	Interactif.creer(_chapitre, PORTE + Vector3(0, 0, 0.3),
		func() -> String: return "E : fermer la porte" if porte_ouverte else "E : ouvrir la porte",
		func() -> void:
			porte_ouverte = not porte_ouverte
			_chapitre.create_tween().tween_property(porte, "rotation:y", 1.7 if porte_ouverte else 0.0, 0.5))


func _portes_chambres() -> void:
	var enfants := _porte_interieure(PORTE_CHAMBRE)
	Interactif.creer(_chapitre, PORTE_CHAMBRE,
		func() -> String: return "E : fermer la porte" if chambre_ouverte else "E : ouvrir la porte",
		func() -> void:
			chambre_ouverte = not chambre_ouverte
			_chapitre.create_tween().tween_property(enfants, "rotation:y", 1.6 if chambre_ouverte else 0.0, 0.5)
			_chapitre._sons.jouer("porte"), 0.9)
	_porte_interieure(PORTE_PARENTS)
	Interactif.creer(_chapitre, PORTE_PARENTS,
		func() -> String: return "E : la chambre des parents",
		func() -> void: _chapitre.annoncer("Junior (tout bas) : Fermée… Pas touche à la chambre des parents !"), 0.9)


# Renvoie la charnière ; le battant et sa collision la suivent.
func _porte_interieure(place: Vector3) -> Node3D:
	var charniere := Node3D.new()
	charniere.position = place + Vector3(0, 0, -0.5)
	_chapitre.add_child(charniere)
	var battant := AnimatableBody3D.new()
	battant.sync_to_physics = false
	battant.position = Vector3(0, 1.05, 0.5)
	charniere.add_child(battant)
	var taille := Vector3(0.08, 2.1, 1.0)
	_chapitre._forme(battant, taille)
	_chapitre._visuel(battant, Vector3.ZERO, taille, Color("5c7486"))
	_chapitre._visuel(battant, Vector3(-0.07, 0, 0.35), Vector3(0.05, 0.05, 0.12), Color("d9c27a"))
	return charniere


func _toilettes() -> void:
	Interactif.creer(_chapitre, _chapitre.DEHORS + _chapitre.Exterieur.DOUCHE + Vector3(-1.7, 0, 0),
		func() -> String: return "E : aller aux toilettes",
		func() -> void: _chapitre._actions.toilettes())


func _commode() -> void:
	_chapitre._interieur.meuble("dresser", COMMODE, PI / 2, Vector3(0.96, 0.88, 0.96), true)
	tiroir = Node3D.new()
	tiroir.position = COMMODE + Vector3(0.02, 0.6, 0)
	_chapitre.add_child(tiroir)
	_chapitre._visuel(tiroir, Vector3.ZERO, Vector3(0.5, 0.22, 0.9), Color("8a5a3c"))
	_chapitre._visuel(tiroir, Vector3(0.27, 0, 0), Vector3(0.04, 0.05, 0.2), Color("d9c27a"))
	Interactif.creer(_chapitre, COMMODE + Vector3(0.45, 0, 0),
		func() -> String: return "E : fermer le tiroir" if tiroir_ouvert else "E : ouvrir le tiroir",
		func() -> void:
			tiroir_ouvert = not tiroir_ouvert
			var x := COMMODE.x + (0.32 if tiroir_ouvert else 0.02)
			_chapitre.create_tween().tween_property(tiroir, "position:x", x, 0.3)
			if tiroir_ouvert:
				_chapitre.annoncer("Junior : Mes vieux cahiers d’école."))


func _radio() -> void:
	_note = Label3D.new()
	_note.text = "♪"
	_note.font_size = 72
	_note.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_note.position = RADIO + Vector3(0, 0.35, 0)
	_note.hide()
	_chapitre.add_child(_note)
	Interactif.creer(_chapitre, RADIO,
		func() -> String:
			if not radio_allumee:
				return "E : allumer la radio"
			return "E : éteindre la radio" if _chapitre._junior.action == "dance" else "E : danser",
		func() -> void:
			if radio_allumee and _chapitre._junior.action != "dance":
				_chapitre._actions.danser()
				return
			radio_allumee = not radio_allumee
			_note.visible = radio_allumee
			if not radio_allumee and _chapitre._junior.action == "dance":
				_chapitre._junior.action = "")


func _gobelet() -> void:
	gobelet = Node3D.new()
	gobelet.position = GOBELET
	_chapitre.add_child(gobelet)
	var forme := CylinderMesh.new()
	forme.top_radius = 0.05
	forme.bottom_radius = 0.04
	forme.height = 0.12
	_chapitre._visuel(gobelet, Vector3.ZERO, Vector3.ZERO, Color("c0392b"), forme)
	_cible_gobelet = Interactif.creer(_chapitre, GOBELET,
		func() -> String: return "E : prendre le gobelet", _prendre_gobelet)


func _prendre_gobelet() -> void:
	porte_le_gobelet = true
	_cible_gobelet.remove_from_group(Interactif.GROUPE)
	_chapitre._prendre(gobelet)


# Pose le gobelet devant Junior : sur la table s'il est devant, sinon au sol.
func deposer_gobelet(junior: CharacterBody3D, corps: Node3D) -> void:
	porte_le_gobelet = false
	var devant := junior.global_position + corps.global_basis.z.normalized() * 0.55
	var requete := PhysicsRayQueryParameters3D.create(
		devant + Vector3(0, 1.3, 0), devant + Vector3(0, -0.3, 0), 1, [junior.get_rid()])
	var impact := junior.get_world_3d().direct_space_state.intersect_ray(requete)
	var sol: float = impact["position"].y if impact else 0.0
	gobelet.reparent(_chapitre)
	gobelet.global_transform = Transform3D(Basis.IDENTITY, Vector3(devant.x, sol + 0.06, devant.z))
	_cible_gobelet.global_position = gobelet.global_position
	_cible_gobelet.add_to_group(Interactif.GROUPE)


func _dormir() -> void:
	_chapitre._junior.se_coucher(LIT)
