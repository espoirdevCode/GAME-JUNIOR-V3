# Le Lycée Technique Thomas Sankara : la route, le portail, la cour de terre
# rouge, la salle à tables-bancs et le terrain.
extends RefCounted

const Vegetation = preload("res://scripts/world/vegetation.gd")

const PORTAIL := Vector3(0, 0, 11)
const MUR_CLASSE := 2.6
const CLASSE := Rect2(-16, -14, 13, 10)  # x, z
const PORTE_CLASSE := Vector3(-6, 0, -4)
const TABLEAU := Vector3(-15.85, 1.6, -9)
const PLACE_JUNIOR := Vector3(-9.6, 0, -6.8)  # le banc, au bout de la rangée
const TERRAIN := Vector3(9, 0, -8)

const JAUNE := Color("e6cf8a")
const BRUN := Color("8c4a32")
const BOIS := Color("b0703f")

var bancs: Array[Vector3] = []  # le milieu de chaque banc
var ballon: RigidBody3D


func construire(c: Node3D) -> void:
	# Sol, route et trottoir.
	c._bloc(Vector3(0, -0.2, 0), Vector3(90, 0.2, 60), Color("9c6a4c"))
	c._visuel(c, Vector3(0, 0.01, 17), Vector3(90, 0.02, 6), Color("3c3c40"))
	c._visuel(c, Vector3(0, 0.02, 12.7), Vector3(90, 0.04, 2.4), Color("b9b0a2"))
	for x in range(-42, 45, 6):
		c._visuel(c, Vector3(x, 0.03, 17), Vector3(2.5, 0.01, 0.15), Color("d8d4c6"))
	# Clôture, avec le portail ouvert au milieu.
	for morceau in [[-10.25, 11.0, 15.5], [10.25, 11.0, 15.5], [0.0, -15.0, 36.0]]:
		_mur(c, Vector3(morceau[0], 0, morceau[1]), Vector3(morceau[2], 1.7, 0.3))
	for x in [-18.0, 18.0]:
		_mur(c, Vector3(x, 0, -2), Vector3(0.3, 1.7, 26))
	for x in [-2.7, 2.7]:
		c._bloc(Vector3(x, 0, 11), Vector3(0.6, 2.9, 0.6), BRUN)
	c._visuel(c, Vector3(0, 3.25, 11), Vector3(6.2, 0.7, 0.2), Color("f2efe4"))
	for face in [1.0, -1.0]:
		var nom := Label3D.new()
		nom.text = "LYCÉE TECHNIQUE THOMAS SANKARA"
		nom.font_size = 72
		nom.pixel_size = 0.004
		nom.modulate = Color("1c4f8a")
		nom.position = Vector3(0, 3.25, 11 + 0.12 * face)
		nom.rotation.y = 0.0 if face > 0 else PI
		c.add_child(nom)
	_classe(c)
	_batiment(c, Vector3(6, 0, -17.5), 22.0)
	_terrain(c)
	# Le mât et son drapeau.
	c._bloc(Vector3(1.5, 0, 1), Vector3(0.12, 5.0, 0.12), Color("d0d0d0"))
	var bandes := [Color("2f9e44"), Color("f2c12e"), Color("d62f2f")]
	for i in 3:
		c._visuel(c, Vector3(1.9 + i * 0.3, 4.6, 1), Vector3(0.3, 0.6, 0.04), bandes[i])
	var vegetation := Vegetation.new()
	for p in [Vector3(-14, 0, 5), Vector3(13, 0, 6), Vector3(-1, 0, -12.5), Vector3(-22, 0, 6),
			Vector3(22, 0, -6), Vector3(-9, 0, 23), Vector3(12, 0, 23.5)]:
		vegetation.planter("arbre", p)
		c._bloc(p, Vector3(0.4, 1.6, 0.4), Color("5a3d28"))
	vegetation.planter("palmier", Vector3(15, 0, 9))
	vegetation.planter("palmier", Vector3(-16, 0, 9))
	c.add_child(vegetation)
	vegetation.construire()


# Mur jaune au soubassement brun, comme les écoles du pays.
func _mur(c: Node3D, base: Vector3, taille: Vector3) -> void:
	c._bloc(base, taille, JAUNE)
	c._visuel(c, base + Vector3(0, 0.35, 0), Vector3(taille.x + 0.02, 0.7, taille.z + 0.02), BRUN)


func _classe(c: Node3D) -> void:
	c._visuel(c, Vector3(-9.5, 0.015, -9), Vector3(13, 0.03, 10), Color("9a958c"))
	_mur(c, Vector3(-9.5, 0, -14), Vector3(13, MUR_CLASSE, 0.25))
	_mur(c, Vector3(-16, 0, -9), Vector3(0.25, MUR_CLASSE, 10))
	_mur(c, Vector3(-3, 0, -9), Vector3(0.25, MUR_CLASSE, 10))
	_mur(c, Vector3(-11.4, 0, -4), Vector3(9.2, MUR_CLASSE, 0.25))  # façade
	_mur(c, Vector3(-4.1, 0, -4), Vector3(2.2, MUR_CLASSE, 0.25))
	c._visuel(c, TABLEAU + Vector3(0.05, 0, 0), Vector3(0.05, 1.2, 4.0), Color("1f3a2c"))
	var craie := Label3D.new()
	craie.text = "ÉLECTRICITÉ\nU = R × I"
	craie.font_size = 64
	craie.pixel_size = 0.005
	craie.position = TABLEAU + Vector3(0.1, 0, 0)
	craie.rotation.y = PI / 2
	c.add_child(craie)
	# Le bureau du professeur.
	c._bloc(Vector3(-14.2, 0, -11.6), Vector3(0.7, 0.8, 1.4), BOIS)
	for rang in 3:
		for colonne in 3:
			_table_banc(c, Vector3(-12.6 + rang * 1.5, 0, -11.2 + colonne * 2.2))


# Une table-banc d'un seul tenant, face au tableau (vers -x), pour deux élèves.
func _table_banc(c: Node3D, place: Vector3) -> void:
	var largeur := 1.4
	c._visuel(c, place + Vector3(-0.42, 0.74, 0), Vector3(0.45, 0.06, largeur), BOIS)
	c._visuel(c, place + Vector3(-0.55, 0.55, 0), Vector3(0.04, 0.3, largeur - 0.1), BOIS.darkened(0.15))
	c._visuel(c, place + Vector3(0.22, 0.43, 0), Vector3(0.3, 0.06, largeur), BOIS)
	for z in [-0.62, 0.62]:
		c._visuel(c, place + Vector3(-0.45, 0.37, z), Vector3(0.1, 0.74, 0.06), BOIS.darkened(0.25))
		c._visuel(c, place + Vector3(0.22, 0.2, z), Vector3(0.1, 0.4, 0.06), BOIS.darkened(0.25))
		c._visuel(c, place + Vector3(-0.1, 0.08, z), Vector3(0.85, 0.07, 0.07), BOIS.darkened(0.25))
	var corps := StaticBody3D.new()
	corps.position = place + Vector3(-0.15, 0.4, 0)
	c.add_child(corps)
	c._forme(corps, Vector3(0.95, 0.8, largeur))
	bancs.append(place + Vector3(0.22, 0, 0))


func _batiment(c: Node3D, base: Vector3, longueur: float) -> void:
	_mur(c, base, Vector3(longueur, 3.2, 3.0))
	c._visuel(c, base + Vector3(0, 3.35, 0), Vector3(longueur + 0.8, 0.25, 3.8), Color("9ba3a8"))
	for i in int(longueur / 3.0):
		var x := -longueur / 2.0 + 1.5 + i * 3.0
		c._visuel(c, base + Vector3(x - 0.5, 1.0, 1.52), Vector3(0.8, 2.0, 0.05), Color("3f6b8a"))
		c._visuel(c, base + Vector3(x + 0.7, 1.7, 1.52), Vector3(0.9, 0.9, 0.05), Color("33424d"))


func _terrain(c: Node3D) -> void:
	for x in [-5.0, 5.0]:
		for z in [-1.5, 1.5]:
			c._bloc(TERRAIN + Vector3(x, 0, z), Vector3(0.1, 1.6, 0.1), Color.WHITE)
		c._visuel(c, TERRAIN + Vector3(x, 1.6, 0), Vector3(0.1, 0.1, 3.1), Color.WHITE)
	ballon = RigidBody3D.new()
	# Il ne bloque jamais Junior : Junior le pousse du pied (chapitre2.gd).
	ballon.collision_layer = 4
	ballon.collision_mask = 1 | 2
	ballon.position = TERRAIN + Vector3(0, 0.3, 0)
	ballon.mass = 0.45
	ballon.linear_damp = 0.6
	var forme := CollisionShape3D.new()
	var boule := SphereShape3D.new()
	boule.radius = 0.16
	forme.shape = boule
	ballon.add_child(forme)
	var rond := SphereMesh.new()
	rond.radius = 0.16
	rond.height = 0.32
	c._visuel(ballon, Vector3.ZERO, Vector3.ZERO, Color("e9e4d8"), rond)
	c.add_child(ballon)
