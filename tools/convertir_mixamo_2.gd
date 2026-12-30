# Conversion Mixamo, étape 2 : personnages allégés (textures 1024/512) et animations.
extends SceneTree
const SORTIE := "res://sortie/"
# Animation du jeu : [fichier, en boucle, avancée conservée (assise)].
# Suffixe _f : femmes, _h : hommes, sans suffixe : tout le monde.
# Pas de clip « talk_h » : les hommes gardent l'animation de parole d'origine.
const CLIPS := {
	"idle_f": ["Breathing_Idle", true, false], "idle_h": ["Standing_Idle", true, false],
	"walk_f": ["Walking__1_", true, false], "walk_h": ["Walking__2_", true, false],
	"run_f": ["Jogging", true, false], "run_h": ["Standard_Run", true, false],
	"sprint_f": ["Jogging", true, false], "sprint_h": ["Standard_Run", true, false],
	"talk_f": ["Talking", true, false], "sit": ["Stand_To_Sit", false, true],
	"stand": ["Sit_To_Stand", false, true], "pickup": ["Picking_Up_Object", false, false],
	"turn_left": ["Left_Turn_90", false, false], "turn_right": ["Right_Turn", false, false],
}
const ASSISE_Z := -0.36  # recul des hanches assises dans la librairie d'origine
var _textures := {}

func _init() -> void:
	DirAccess.make_dir_recursive_absolute(SORTIE)
	for nom in ["Ch01", "Ch02", "Ch26", "Ch28"]:
		_personnage(nom)
	_animations()
	quit()

func _texture(source: Texture2D, cote: int, normale: bool, peau: bool) -> Texture2D:
	var cle := [source, cote, peau]
	if not _textures.has(cle):
		var image := source.get_image()
		if image.is_compressed():
			image.decompress()
		image.clear_mipmaps()
		image.resize(cote, cote, Image.INTERPOLATE_LANCZOS)
		if peau:  # fonce uniquement les pixels couleur chair, pas les yeux
			image.convert(Image.FORMAT_RGBA8)
			for y in cote:
				for x in cote:
					var c := image.get_pixel(x, y)
					if c.r > c.g * 1.04 and c.g >= c.b * 0.92 and c.s > 0.12 and c.v > 0.18:
						var k := clampf((c.s - 0.12) / 0.12, 0.0, 1.0)
						image.set_pixel(x, y, c.lerp(Color(c.r * 0.52, c.g * 0.40, c.b * 0.34, c.a), k))
		var t := PortableCompressedTexture2D.new()
		t.keep_compressed_buffer = true  # sinon l’image n’est pas enregistrée
		image.generate_mipmaps()
		t.create_from_image(image, PortableCompressedTexture2D.COMPRESSION_MODE_BASIS_UNIVERSAL, normale)
		_textures[cle] = t
	return _textures[cle]

func _personnage(nom: String) -> void:
	var scene: Node3D = load("res://%s_nonPBR.fbx" % nom).instantiate()
	for p: AnimationPlayer in scene.find_children("*", "AnimationPlayer", true, false):
		p.free()
	var foncer := nom in ["Ch01", "Ch02"]
	for m: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		var maillage := m.mesh.duplicate() as ArrayMesh
		var poil := "Hair" in m.name or "Eyelashes" in m.name
		for i in maillage.get_surface_count():
			var origine := maillage.surface_get_material(i) as BaseMaterial3D
			var matiere := StandardMaterial3D.new()
			var cote := 512 if poil else 1024
			matiere.albedo_texture = _texture(origine.albedo_texture, cote, false, foncer and "Body" in m.name)
			if origine.normal_enabled and origine.normal_texture and not poil:
				matiere.normal_enabled = true
				matiere.normal_texture = _texture(origine.normal_texture, 512, true, false)
			matiere.roughness = 0.85
			if poil:
				matiere.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				matiere.alpha_scissor_threshold = 0.35
				matiere.cull_mode = BaseMaterial3D.CULL_DISABLED
				if foncer:
					matiere.albedo_color = Color(0.14, 0.11, 0.1)
			maillage.surface_set_material(i, matiere)
		m.mesh = maillage
		m.skin = m.skin.duplicate()
		m.name = String(m.name).trim_prefix(nom + "_").trim_prefix("_")
	scene.name = nom
	for n: Node in scene.find_children("*", "", true, false):
		n.owner = scene
		n.scene_file_path = ""
	scene.scene_file_path = ""
	var paquet := PackedScene.new()
	paquet.pack(scene)
	print(nom, " ", ResourceSaver.save(paquet, SORTIE + nom + ".scn", ResourceSaver.FLAG_COMPRESS | ResourceSaver.FLAG_BUNDLE_RESOURCES))
	scene.free()

func _animations() -> void:
	var librairie := AnimationLibrary.new()
	for alias: String in CLIPS:
		var clip: Array = CLIPS[alias]
		var scene: Node = load("res://%s.fbx" % clip[0]).instantiate()
		var lecteur: AnimationPlayer = scene.find_children("*", "AnimationPlayer", true, false)[0]
		var anim := lecteur.get_animation("mixamo_com").duplicate(true) as Animation
		anim.loop_mode = Animation.LOOP_LINEAR if clip[1] else Animation.LOOP_NONE
		for t in range(anim.get_track_count() - 1, -1, -1):
			var hanches := String(anim.track_get_path(t)).ends_with(":Hips")
			var type := anim.track_get_type(t)
			if type == Animation.TYPE_SCALE_3D or (type == Animation.TYPE_POSITION_3D and not hanches):
				anim.remove_track(t)
			elif type == Animation.TYPE_POSITION_3D:
				# Le jeu déplace lui-même le personnage : pas d'avancée dans le clip.
				var n := anim.track_get_key_count(t)
				var bas := 0.0
				var haut := 0.0
				for k in n:
					var z: float = (anim.track_get_key_value(t, k) as Vector3).z
					bas = minf(bas, z)
					haut = maxf(haut, z)
				for k in n:
					var p: Vector3 = anim.track_get_key_value(t, k)
					var z := p.z * ASSISE_Z / bas if clip[2] and bas < -0.01 else 0.0
					anim.track_set_key_value(t, k, Vector3(0.0, p.y, z))
		librairie.add_animation(alias, anim)
		scene.free()
	var assis := librairie.get_animation("sit").duplicate() as Animation
	for t in assis.get_track_count():
		var fin: Variant = assis.track_get_key_value(t, assis.track_get_key_count(t) - 1)
		while assis.track_get_key_count(t) > 0:
			assis.track_remove_key(t, 0)
		assis.track_insert_key(t, 0.0, fin)
	assis.length = 1.0
	assis.loop_mode = Animation.LOOP_LINEAR
	librairie.add_animation("sit_idle", assis)
	print("anims ", ResourceSaver.save(librairie, SORTIE + "animations.res", ResourceSaver.FLAG_COMPRESS))
