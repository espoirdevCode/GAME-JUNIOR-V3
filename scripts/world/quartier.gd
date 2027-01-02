# Les habitants du quartier : chacun a quelque chose à faire. Des vendeurs assis
# à leurs étals, des passants qui vont jusqu'au boulevard, des voisins qui causent.
# Positions locales à la parcelle (voir exterieur.gd).
extends RefCounted

const Fabrique = preload("res://scripts/characters/character_factory.gd")
const PhysicsFactory = preload("res://scripts/physics/physics_factory.gd")
const Pnj = preload("res://scripts/characters/pnj.gd")

const PORTEE := 45.0  # au-delà, un habitant n'est plus dessiné (la brume aide)

# [nom, corps, position, trajet (vide : reste sur place), réplique (vide : aucune),
#  activité sur place, orientation]. Une activité « sit… » donne un tabouret.
const HABITANTS := [
	# Ceux qui passent.
	["Voisin", "Voisin", Vector3(-14, 0, 26), [Vector3(42, 0, 26), Vector3(-42, 0, 26)],
		"Voisin : Eh, Junior ! Bien dormi ?!", "idle", 0.0],
	["Voisine", "Voisine", Vector3(14, 0, 28.5), [Vector3(-40, 0, 28.5), Vector3(36, 0, 28.5)],
		"Voisine : Dis bonjour à ta maman !", "idle", 0.0],
	["Brice", "Eleve_g", Vector3(-4, 0, 27.4), [Vector3(-32, 0, 27.4), Vector3(-2, 0, 27.4)],
		"Brice : Junior ! Foot après les cours, hein !", "idle", 0.0],
	["Passant", "Papa", Vector3(10.9, 0, 30), [Vector3(10.9, 0, 54.5), Vector3(10.9, 0, 29.5)], "", "idle", 0.0],
	["Passante", "Maman", Vector3(-20.9, 0, 52), [Vector3(-20.9, 0, 29.5), Vector3(-20.9, 0, 54.5)], "", "idle", 0.0],
	["Écolier", "Eleve_g", Vector3(-40, 0, 54.5), [Vector3(40, 0, 54.5), Vector3(-40, 0, 54.5)], "", "idle", 0.0],
	["Cliente", "Voisine", Vector3(30, 0, 53.5), [Vector3(-34, 0, 53.5), Vector3(30, 0, 53.5)], "", "idle", 0.0],
	["Écolière", "Eleve_f", Vector3(-30, 0, 26.8), [Vector3(30, 0, 26.8), Vector3(-30, 0, 26.8)], "", "idle", 0.0],
	["Élève du général", "Eleve_g_general", Vector3(34, 0, 26.8), [Vector3(-36, 0, 26.8), Vector3(34, 0, 26.8)], "", "idle", 0.0],
	["Élève du lycée général", "Eleve_f_general", Vector3(-36, 0, 53.5), [Vector3(34, 0, 53.5), Vector3(-36, 0, 53.5)], "", "idle", 0.0],
	["Merveille", "Eleve_f", Vector3(-2.5, 0, 24.6), [], "Merveille : Junior, tu as fini l’exercice de maths ?", "idle", 0.0],
	# Ceux qui sont occupés.
	["Tonton Paul", "Papa", Vector3(7, 0, 23.95), [], "Tonton Paul : File à l’école, champion !", "sit_talk", 0.0],
	["Tata Mado", "Maman", Vector3(-10, 0, 24.5), [], "Tata Mado : Hé ! Comme tu as grandi, toi !", "talk", PI / 2],
	["Tantine Jo", "Voisine", Vector3(-8.8, 0, 24.5), [], "", "talk", -PI / 2],
	["Grâce", "Sarah", Vector3(10, 0, 24.6), [], "Grâce : Elle est où, Sarah ?", "dance", 0.0],
	# Les vendeurs, derrière leurs étals (voir ville.gd).
	["Mama Rose", "Maman", Vector3(-33.55, 0, 32.25), [], "Mama Rose : Les mangues ! Elles sont sucrées, les mangues !!!", "sit_idle", PI],
	["Ya Pierre", "Voisin", Vector3(-23.15, 0, 40.75), [], "Ya Pierre : Junior ! Pas d’argent, pas d’orange, hein !", "sit_idle", PI],
	["Tata Nadège", "Voisine", Vector3(14.05, 0, 41.75), [], "Tata Nadège : Dis à ta mère que mes tomates sont arrivées !", "sit_talk", PI],
	["Papa Michel", "Papa", Vector3(23.45, 0, 32.25), [], "Papa Michel : Bananes ! Les bonnes bananes !!!", "sit_idle", PI],
	["Mama Cécile", "Maman", Vector3(-7.05, 0, 44.25), [], "Mama Cécile : Tu pars à l’école sans manger ?!", "sit_idle", PI],
]


# « saluer » reçoit la réplique quand Junior approche.
static func peupler(parcelle: Node3D, junior: Node3D, saluer: Callable) -> void:
	for h: Array in HABITANTS:
		var modele: Node3D = Fabrique.creer(h[1], not String(h[1]).begins_with("Eleve"))
		modele.name = h[0]
		parcelle.add_child(modele)
		modele.position = h[2]
		modele.rotation.y = h[6]
		for maillage: GeometryInstance3D in modele.find_children("*", "MeshInstance3D", true, false):
			maillage.visibility_range_end = PORTEE
			maillage.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # trop cher pour le téléphone
		var corps := AnimatableBody3D.new()
		corps.name = "CollisionBody"
		corps.sync_to_physics = false
		PhysicsFactory.ajouter_capsule(corps, 0.24, 1.65, Vector3(0, 0.825, 0))
		modele.add_child(corps)
		var assis: bool = String(h[5]).begins_with("sit")
		if h[4] != "":
			var nom := Label3D.new()
			nom.text = h[0]
			nom.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			nom.pixel_size = 0.004
			nom.position.y = 1.65 if assis else 2.1
			nom.visibility_range_end = 25.0
			modele.add_child(nom)
		if assis:
			_tabouret(parcelle, h[2], h[6])
		var comportement := Pnj.new()
		comportement.junior = junior
		comportement.activite = h[5]
		comportement.assis = assis
		comportement.econome = true
		for point: Vector3 in h[3]:
			comportement.trajet.append(parcelle.position + point)
		if h[4] != "":
			comportement.approche.connect(saluer.bind(h[4]))
		modele.add_child(comportement)


# La pose assise recule le bassin de 0,3 m : le siège est derrière le personnage.
static func _tabouret(parcelle: Node3D, place: Vector3, angle: float) -> void:
	var siege := place - Vector3(sin(angle), 0, cos(angle)) * 0.3
	var bois := StandardMaterial3D.new()
	bois.albedo_color = Color("6b4a32")
	for piece in [[Vector3(0, 0.43, 0), Vector3(0.42, 0.07, 0.42)], [Vector3(0, 0.2, 0), Vector3(0.3, 0.4, 0.3)]]:
		var visuel := MeshInstance3D.new()
		var boite := BoxMesh.new()
		boite.size = piece[1]
		visuel.mesh = boite
		visuel.material_override = bois
		visuel.position = siege + piece[0]
		visuel.visibility_range_end = PORTEE
		parcelle.add_child(visuel)
