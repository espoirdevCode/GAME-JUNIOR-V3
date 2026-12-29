# Fabrique centralisée des formes physiques simples du jeu.
# Les dimensions sont exprimées en mètres Godot et restent locales au corps.
extends RefCounted


static func ajouter_boite(
	parent: CollisionObject3D,
	taille: Vector3,
	position_locale: Vector3 = Vector3.ZERO
) -> CollisionShape3D:
	var forme := CollisionShape3D.new()
	var boite := BoxShape3D.new()
	boite.size = taille
	forme.shape = boite
	forme.position = position_locale
	parent.add_child(forme)
	return forme


static func ajouter_capsule(
	parent: CollisionObject3D,
	rayon: float,
	hauteur: float,
	position_locale: Vector3 = Vector3.ZERO
) -> CollisionShape3D:
	var forme := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = maxf(rayon, 0.01)
	capsule.height = maxf(hauteur, capsule.radius * 2.0)
	forme.shape = capsule
	forme.position = position_locale
	parent.add_child(forme)
	return forme
