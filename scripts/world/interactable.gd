# Un objet du décor avec lequel Junior peut agir (touche E ou bouton Action).
extends Node3D

const GROUPE := "interactif"

var invite: Callable  # () -> String : ce que fera la prochaine action
var action: Callable  # () -> void
var rayon := 1.3


static func creer(parent: Node3D, place: Vector3, texte: Callable, faire: Callable, portee := 1.3) -> Node3D:
	var objet: Node3D = load("res://scripts/world/interactable.gd").new()
	objet.position = place
	objet.invite = texte
	objet.action = faire
	objet.rayon = portee
	objet.add_to_group(GROUPE)
	parent.add_child(objet)
	return objet


# L'objet le plus proche à portée, ou null.
static func proche(arbre: SceneTree, depuis: Vector3) -> Node3D:
	var choisi: Node3D = null
	var meilleure := INF
	for objet: Node3D in arbre.get_nodes_in_group(GROUPE):
		var distance := Vector2(objet.global_position.x - depuis.x, objet.global_position.z - depuis.z).length()
		if distance < float(objet.get("rayon")) and distance < meilleure:
			meilleure = distance
			choisi = objet
	return choisi
