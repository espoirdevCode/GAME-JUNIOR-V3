# La ville autour de la parcelle de Junior : ruelles, étals, boulevard, boutiques,
# supermarché, hôtel et immeubles. Positions locales à la parcelle (voir exterieur.gd).
extends Node3D

const PhysicsFactory = preload("res://scripts/physics/physics_factory.gd")
const H := 3.2 # hauteur d'un étage
const MEUBLE := "res://assets/environment/meubles/%s.glb"

var parcelle: Node3D  # sert à planter les mêmes arbres que dans la cour
var _mats := {}
var _produits := {} # "modèle|couleur" -> positions
var _lots := {} # "matière|portée|quartier" -> transformations des boîtes


func _ready() -> void:
	_rues()
	_ruelles()
	_batiment(Vector3(-9, 0, 56), 18, 14, 1, "brique_blanche", "SUPERMARCHÉ DU PLATEAU", "super")
	_batiment(Vector3(14, 0, 56), 14, 12, 4, "crepi:e8c9a0", "HÔTEL LE FLEUVE", "hotel")
	_batiment(Vector3(33, 0, 56), 11, 11, 3, "brique", "RÉSIDENCE MPILA", "appart")
	_batiment(Vector3(-62, 0, 56), 11, 11, 3, "crepi:8fb0b8", "RÉSIDENCE DJOUÉ", "appart")
	var noms := ["Alimentation Maman Grâce", "Pharmacie", "Boulangerie", "Cyber Café", "Salon de coiffure"]
	var teintes := ["d99a4e", "cfe3d4", "e6d3a3", "9fb7d6", "d68f8f"]
	for i in noms.size():
		_batiment(Vector3(-49 + i * 7.6, 0, 56), 7.0, 7, 1, "crepi:" + teintes[i], noms[i], "boutique")
	_lointain()
	_etals()
	_poser_boites()
	_poser_produits()
	for x in [-40.0, -24.0, 12.0, 30.0, 48.0]:
		parcelle._manguier(Vector3(x, 0, 42.5))
	for x in [-58.0, -46.0, 56.0, 68.0]:
		parcelle._palmier(Vector3(x, 0, 33))
		parcelle._manguier(Vector3(x + 5, 0, 12))


# Deux chemins de terre relient la rue de la maison au boulevard.
func _ruelles() -> void:
	for x in [-19.5, 9.5]:
		_pave(Vector3(x, -0.02, 37.75), Vector3(4.2, 0.05, 15.5), "sable:b4724a", false)
		_pave(Vector3(x, 0.02, 44.9), Vector3(4.6, 0.08, 0.8), "beton")


# Petits étals du quartier, au bord de la rue.
func _etals() -> void:
	var toiles := ["c0392b", "2e7d4f", "e0a526", "2c5f9e"]
	var places := [Vector3(-34, 0, 31.5), Vector3(-23.6, 0, 40), Vector3(13.6, 0, 41), Vector3(23, 0, 31.5),
		Vector3(-7.5, 0, 43.5), Vector3(38, 0, 31.5)]
	for i in places.size():
		var p: Vector3 = places[i]
		_pave(p + Vector3(0, 0.75, 0), Vector3(1.8, 0.08, 0.9), "parquet")
		for dx in [-0.8, 0.8]:
			_pave(p + Vector3(dx, 0.37, 0), Vector3(0.08, 0.74, 0.8), "5a4636", false)
		_pave(p + Vector3(0, 1.3, 0.4), Vector3(0.08, 2.6, 0.08), "5a4636", false)
		_pave(p + Vector3(0, 2.6, 0), Vector3(2.4, 0.08, 1.7), toiles[i % 4], false)
		for n in 12:
			var fruit := p + Vector3(-0.65 + (n % 6) * 0.26, 0.88, -0.2 + (n / 6) * 0.35)
			_pave(fruit, Vector3(0.18, 0.17, 0.18), ["e8a21f", "d84a2a", "5a9a32"][(i + n / 3) % 3], false, 35.0)


# "brique" = assets/ville/brique.jpg ; "crepi:e8c9a0" = ta texture de maison teintée
func _mat(nom: String) -> StandardMaterial3D:
	if not _mats.has(nom):
		var m := StandardMaterial3D.new()
		var t := nom.get_slice(":", 0)
		var chemin := "res://assets/ville/%s.jpg" % t
		if not ResourceLoader.exists(chemin):
			chemin = "res://assets/environment/maison/textures/%s.jpg" % t
		if ResourceLoader.exists(chemin):
			m.albedo_texture = load(chemin)
			m.uv1_triplanar = true
			m.uv1_world_triplanar = true
			m.uv1_scale = Vector3.ONE * 0.45
			if ":" in nom:
				m.albedo_color = Color(nom.get_slice(":", 1))
		else:
			m.albedo_color = Color(nom)
		m.roughness = 0.9
		if nom == "7fa8c0":  # vitres
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.albedo_color.a = 0.35
		_mats[nom] = m
	return _mats[nom]

# Boîte définie par son centre ; solide = avec collision
func _pave(c: Vector3, t: Vector3, mat: String, solide := true, portee := 0.0) -> void:
	var cle := "%s|%d|%d" % [mat, int(portee), floori(c.x / 40.0)]
	if not _lots.has(cle):
		_lots[cle] = []
	_lots[cle].append(Transform3D(Basis.from_scale(t), c))
	if solide:
		var corps := StaticBody3D.new()
		corps.position = c
		add_child(corps)
		PhysicsFactory.ajouter_boite(corps, t)


func _poser_boites() -> void:
	var cube := BoxMesh.new()
	for cle: String in _lots:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = cube
		mm.instance_count = _lots[cle].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, _lots[cle][i])
		var lot := MultiMeshInstance3D.new()
		lot.multimesh = mm
		lot.material_override = _mat(cle.get_slice("|", 0))
		var portee := float(cle.get_slice("|", 1))
		if portee > 0.0:
			lot.visibility_range_end = portee + 20.0
		add_child(lot)

func _meuble(nom: String, pos: Vector3, angle := 0.0) -> void:
	var n: Node3D = (load(MEUBLE % nom) as PackedScene).instantiate()
	n.position = pos
	n.rotation.y = angle
	add_child(n)
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		mi.visibility_range_end = 45.0
	if nom in ["bed", "sofa", "fridge", "wardrobe", "dining_table", "kitchen_counter", "bookshelf", "tv_stand"]:
		var corps := StaticBody3D.new()
		corps.position = pos
		corps.rotation.y = angle
		add_child(corps)
		var t: Vector3 = {"bed": Vector3(1.6, 0.6, 2.2), "sofa": Vector3(1.9, 0.8, 0.9), "dining_table": Vector3(1.6, 0.8, 0.9)}.get(nom, Vector3(1.0, 1.2, 0.6))
		var f := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = t
		f.shape = b
		f.position.y = t.y / 2
		corps.add_child(f)

func _enseigne(texte: String, pos: Vector3, largeur: float) -> void:
	_pave(pos, Vector3(largeur - 0.6, 0.7, 0.12), "7a1f1f", false)
	var l := Label3D.new()
	l.text = texte
	l.font_size = 64
	l.pixel_size = minf(0.007, (largeur - 1.0) / (texte.length() * 36.0))
	l.position = pos + Vector3(0, 0, -0.09)
	l.rotation.y = PI
	add_child(l)

func _batiment(o: Vector3, w: float, d: float, etages: int, mur: String, nom: String, usage: String) -> void:
	var cx := o.x + w / 2
	var porte := 4.0 if usage == "super" else 2.4
	var zb := o.z + d - 1.6 # bas des escaliers
	var zf := zb - 5.5 # haut des escaliers
	_pave(Vector3(cx, 0.01, o.z + d / 2), Vector3(w, 0.02, d), "crepi:d9d2c4", false)
	for e in etages:
		var y := e * H
		_pave(Vector3(cx, y + H / 2, o.z + d), Vector3(w, H, 0.2), mur)
		for x in [o.x, o.x + w]:
			_pave(Vector3(x, y + H / 2, o.z + d / 2), Vector3(0.2, H, d), mur)
		if e == 0: # façade : porte au milieu, vitrines de chaque côté
			var cote := (w - porte) / 2
			for x in [o.x + cote / 2, o.x + w - cote / 2]:
				_pave(Vector3(x, 0.4, o.z), Vector3(cote, 0.8, 0.2), mur)
				_vitre(Vector3(x, 1.7, o.z), Vector3(cote, 1.8, 0.05))
				for bord in [-1.0, 1.0]:
					_pave(Vector3(x + bord * cote / 2, 1.7, o.z), Vector3(0.25, 1.8, 0.24), mur)
			_pave(Vector3(cx, 2.9, o.z), Vector3(w, 0.6, 0.2), mur)
		else:
			_pave(Vector3(cx, y + 0.5, o.z), Vector3(w, 1.0, 0.2), mur)
			_vitre(Vector3(cx, y + 1.7, o.z), Vector3(w, 1.4, 0.05))
			for i in int(w / 2.5) + 1:
				_pave(Vector3(o.x + i * w / int(w / 2.5), y + 1.7, o.z), Vector3(0.5, 1.4, 0.22), mur, false)
			_pave(Vector3(cx, y + 2.8, o.z), Vector3(w, 0.8, 0.2), mur)
		if e > 0:
			_dalle(o, w, d, y, (e - 1) % 2, zf, zb)
		if e < etages - 1:
			_escalier(o.x + 1.1 + (e % 2) * 1.7, y, zf, zb)
		_amenager(usage, o, w, d, y, e)
		if e == etages - 1: # plafond clair sous le toit
			_pave(Vector3(cx, etages * H - 0.03, o.z + d / 2), Vector3(w - 0.2, 0.04, d - 0.2), "f0ece2", false)
			var plafond := _mat("f0ece2")
			plafond.emission_enabled = true
			plafond.emission = Color(0.3, 0.29, 0.27)
	_pave(Vector3(cx, etages * H + 0.1, o.z + d / 2), Vector3(w + 0.4, 0.2, d + 0.4), "toiture")
	_pave(Vector3(cx, 2.75, o.z - 0.7), Vector3(w, 0.12, 1.4), "toiture", false) # auvent
	_enseigne(nom, Vector3(cx, H + 0.15, o.z - 0.2), w)

func _vitre(c: Vector3, t: Vector3) -> void:
	_pave(c, t, "7fa8c0")

# Plancher avec la trémie de l'escalier qui arrive
func _dalle(o: Vector3, w: float, d: float, y: float, voie: int, zf: float, zb: float) -> void:
	var x0 := o.x + 0.3 + voie * 1.7
	var x1 := x0 + 1.6
	for r in [Rect2(o.x, o.z, w, zf - o.z), Rect2(o.x, zb, w, o.z + d - zb),
			Rect2(o.x, zf, x0 - o.x, zb - zf), Rect2(x1, zf, o.x + w - x1, zb - zf)]:
		_pave(Vector3(r.get_center().x, y - 0.08, r.get_center().y), Vector3(r.size.x, 0.16, r.size.y), "parquet")

func _escalier(x: float, y: float, zf: float, zb: float) -> void:
	var angle := atan(H / (zb - zf))
	var rampe := StaticBody3D.new()
	rampe.position = Vector3(x, y + H / 2 - 0.05 / cos(angle), (zf + zb) / 2)
	rampe.rotation.x = angle
	add_child(rampe)
	PhysicsFactory.ajouter_boite(rampe, Vector3(1.6, 0.1, Vector2(H, zb - zf).length()))
	for i in 16:
		var h := (i + 1) * H / 16.0
		_pave(Vector3(x, y + h - 0.1, zb - (i + 0.5) * (zb - zf) / 16.0), Vector3(1.6, 0.2, (zb - zf) / 16.0), "beton", false, 45.0)

func _amenager(usage: String, o: Vector3, w: float, d: float, y: float, e: int) -> void:
	var p := Vector3(o.x, y, o.z)
	match usage:
		"super":
			for rx in [3.0, 6.0, 12.0, 15.0]:
				_rayon(p + Vector3(rx, 0, 7.5), 7.0)
			_meuble("kitchen_counter", p + Vector3(4.5, 0, 2.0)) # caisses
			_meuble("kitchen_counter", p + Vector3(13.5, 0, 2.0))
			for i in 4:
				_meuble("fridge", p + Vector3(5.0 + i * 0.8, 0, d - 0.6), PI)
		"boutique":
			_meuble("kitchen_counter", p + Vector3(1.6, 0, 3.2), PI / 2)
			_rayon(p + Vector3(w - 1.0, 0, 3.8), 4.0)
			_meuble("bookshelf", p + Vector3(2.0, 0, d - 0.4), PI)
		"hotel":
			if e == 0:
				_meuble("kitchen_counter", p + Vector3(w - 2.5, 0, 5.0), -PI / 2)
				_meuble("sofa", p + Vector3(w - 3.5, 0, d - 0.8), PI)
				_meuble("coffee_table", p + Vector3(w - 3.5, 0, d - 2.2))
				_meuble("potted_plant", p + Vector3(w - 0.7, 0, 0.7))
			else: # deux chambres par étage
				_pave(p + Vector3(9.0, H / 2, 8.5), Vector3(0.12, H, 7.0), "crepi:f0e6d2")
				for x in [6.5, 11.8]:
					_meuble("bed", p + Vector3(x, 0, d - 1.3), PI)
					_meuble("nightstand", p + Vector3(x + 1.2, 0, d - 0.5), PI)
					_meuble("wardrobe", p + Vector3(x, 0, 5.6))
		"appart":
			_meuble("rug", p + Vector3(7.5, 0.02, 3.0))
			_meuble("sofa", p + Vector3(7.5, 0, 4.2), PI)
			_meuble("tv_stand", p + Vector3(7.5, 0, 0.6))
			_meuble("dining_table", p + Vector3(5.8, 0, 6.8))
			_meuble("bed", p + Vector3(8.8, 0, d - 1.3), PI)
			_meuble("fridge", p + Vector3(w - 0.6, 0, 6.5), -PI / 2)
			_meuble("stove", p + Vector3(w - 0.6, 0, 7.4), -PI / 2)

# Rayonnage de magasin rempli avec les produits du pack « The 80s »
func _rayon(c: Vector3, long: float) -> void:
	_pave(c + Vector3(0, 0.9, 0), Vector3(0.08, 1.8, long), "beton", true, 45.0)
	var modeles := ["Prop_Can_01a", "bottle_a", "Prop_Cardbox_01a", "Prop_Bread_01a"]
	var couleurs := ["c0392b", "2e7d4f", "e0a526", "2c5f9e"]
	for n in 3:
		var h := 0.25 + n * 0.55
		_pave(c + Vector3(0, h, 0), Vector3(0.7, 0.05, long), "d8d8d8", false, 45.0)
		for i in int(long / 0.35):
			for s in [-0.2, 0.2]:
				var cle := "%s|%s" % [modeles[(n + i / 5) % 4], couleurs[(n + i / 3) % 4]]
				if not _produits.has(cle):
					_produits[cle] = []
				_produits[cle].append(c + Vector3(s, h + 0.03, -long / 2 + 0.2 + i * 0.35))

# Un seul MultiMesh par produit et couleur : des centaines d'articles presque gratuits
func _poser_produits() -> void:
	for cle in _produits:
		var scene: Node = (load("res://assets/ville/%s.glb" % cle.get_slice("|", 0)) as PackedScene).instantiate()
		var source: MeshInstance3D = scene.find_children("*", "MeshInstance3D", true, false)[0]
		var taille := source.mesh.get_aabb()
		var k := 0.28 / maxf(0.001, taille.size[taille.size.max_axis_index()])
		var base := source.transform.basis.orthonormalized().scaled(Vector3.ONE * k)
		var bas := (Transform3D(base, Vector3.ZERO) * taille).position.y
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = source.mesh
		mm.instance_count = _produits[cle].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, Transform3D(base, _produits[cle][i] - Vector3(0, bas, 0)))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = _mat(cle.get_slice("|", 1))
		mmi.visibility_range_end = 40.0
		add_child(mmi)
		scene.free()

func _rues() -> void:
	# [centre, taille] : sol derrière le boulevard, puis de part et d'autre de la parcelle.
	for bloc in [[Vector3(0, -0.5, 95), Vector3(200, 1, 104)], [Vector3(-70, -0.5, 4), Vector3(60, 1, 78)],
			[Vector3(70, -0.5, 4), Vector3(60, 1, 78)]]:
		var sol := StaticBody3D.new()
		sol.position = bloc[0]
		add_child(sol)
		PhysicsFactory.ajouter_boite(sol, bloc[1])
	for bord in [[Vector3(-99, 2, 54), Vector3(1, 6, 180)], [Vector3(99, 2, 54), Vector3(1, 6, 180)],
			[Vector3(0, 2, 138), Vector3(200, 6, 1)], [Vector3(0, 2, -34), Vector3(200, 6, 1)]]:
		var mur := StaticBody3D.new()
		mur.position = bord[0]
		add_child(mur)
		PhysicsFactory.ajouter_boite(mur, bord[1])
	_pave(Vector3(0, 0.014, 27), Vector3(200, 0.01, 6), "sable:b4724a", false)  # la rue continue
	_pave(Vector3(0, -0.6, 60), Vector3(600, 1.0, 600), "sable:c98f66", false)
	_pave(Vector3(0, 0.02, 49), Vector3(200, 0.02, 7), "3a3a3d", false) # boulevard goudronné
	_pave(Vector3(0, 0.03, 54.2), Vector3(200, 0.03, 3), "beton", false) # trottoir
	for i in 50:
		_pave(Vector3(-98 + i * 4, 0.04, 49), Vector3(1.8, 0.01, 0.15), "e8e4d8", false, 90.0)
	for x in range(-72, 73, 18):
		_pave(Vector3(x, 3.0, 45.2), Vector3(0.15, 6, 0.15), "4a4a4a")
		_pave(Vector3(x, 6.0, 45.8), Vector3(0.3, 0.15, 1.4), "ffe9b0", false)
	# taxis vert et blanc garés
	for x in [-30.0, -7.0, 22.0, 41.0]:
		_pave(Vector3(x, 0.65, 46.8), Vector3(4.0, 0.6, 1.7), "1f7a4a")
		_pave(Vector3(x - 0.3, 1.2, 46.8), Vector3(2.1, 0.55, 1.6), "1c2a33")
		_pave(Vector3(x - 0.3, 1.52, 46.8), Vector3(2.2, 0.1, 1.65), "f0f0e8", false)
		for roue in [-1.3, 1.3]:
			_pave(Vector3(x + roue, 0.32, 46.8), Vector3(0.65, 0.65, 1.8), "141414", false)

# Immeubles de fond (non visitables)
func _lointain() -> void:
	for i in 44:
		var h := 3.2 * (1 + (i * 7) % 4)
		var p := Vector3(-100 + (i % 15) * 14.0 + (i % 3), h / 2, 82 + (i / 15) * 18.0)
		var mur: String = ["crepi:e6d3a3", "brique", "crepi:d68f8f", "brique_blanche"][i % 4]
		_pave(p, Vector3(9, h, 9), mur, false)
		_pave(p + Vector3(0, h / 2 + 0.15, 0), Vector3(9.6, 0.3, 9.6), "toiture", false)
		for e in int(h / 3.0):
			_pave(Vector3(p.x, 1.8 + e * 3.2, p.z - 4.55), Vector3(7.5, 1.1, 0.05), "2b3a47", false)
