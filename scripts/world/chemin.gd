# Chemin qui contourne les obstacles, pour les marches scriptées (cinématiques).
# Grille A* remplie en interrogeant la physique : elle suit le décor tout seul,
# même quand on déplace un meuble ou un mur.
extends RefCounted

const CASE := 0.2
const MARGE := 4.0


# Points à suivre de « de » à « vers » (sans le point de départ).
static func trouver(monde: World3D, de: Vector3, vers: Vector3, exclus: Array[RID] = []) -> Array[Vector3]:
	var coin := Vector2(minf(de.x, vers.x), minf(de.z, vers.z)) - Vector2.ONE * MARGE
	var bout := Vector2(maxf(de.x, vers.x), maxf(de.z, vers.z)) + Vector2.ONE * MARGE
	var grille := AStarGrid2D.new()
	grille.region = Rect2i(Vector2i.ZERO, Vector2i(((bout - coin) / CASE).ceil()))
	grille.cell_size = Vector2.ONE * CASE
	grille.offset = coin
	grille.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grille.update()
	var forme := CylinderShape3D.new()
	forme.radius = 0.2
	forme.height = 1.0
	var requete := PhysicsShapeQueryParameters3D.new()
	requete.shape = forme
	requete.collision_mask = 1 | 2
	requete.exclude = exclus
	var libres: Array[Vector2i] = []
	for x in grille.region.size.x:
		for y in grille.region.size.y:
			var case := Vector2i(x, y)
			var p := grille.get_point_position(case)
			requete.transform.origin = Vector3(p.x, vers.y + 0.78, p.y)
			if monde.direct_space_state.intersect_shape(requete, 1).is_empty():
				libres.append(case)
			else:
				grille.set_point_solid(case)
	var points: Array[Vector3] = []
	if libres.is_empty():
		points.append(vers)
		return points
	var chemin := grille.get_point_path(
		_plus_proche(grille, libres, de), _plus_proche(grille, libres, vers), true)
	for i in range(1, chemin.size()):
		points.append(Vector3(chemin[i].x, vers.y, chemin[i].y))
	if points.is_empty():
		points.append(vers)
	return points


static func _plus_proche(grille: AStarGrid2D, libres: Array[Vector2i], place: Vector3) -> Vector2i:
	var cible := Vector2(place.x, place.z)
	var choisie := libres[0]
	for case in libres:
		if grille.get_point_position(case).distance_squared_to(cible) < grille.get_point_position(choisie).distance_squared_to(cible):
			choisie = case
	return choisie
