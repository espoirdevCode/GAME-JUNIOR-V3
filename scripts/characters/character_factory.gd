# Assemble un personnage : corps retargeté, tenue, cheveux et animations.
extends RefCounted

const Config = preload("res://scripts/characters/character_config.gd")
const Animations = preload("res://scripts/characters/character_animation.gd")
const Tenue = preload("res://scripts/characters/outfit.gd")

const CHEVEUX := "res://assets/Characters/Hairstyles/Rigged to Head Bone/glTF (Godot -Unreal)/%s.gltf"
const TEINTE_CHEVEUX := Color(0.12, 0.09, 0.08)


static func creer(nom: String) -> Node3D:
	var config: Dictionary = Config.PERSONNAGES[nom]
	var modele: Node3D = (load(config["corps"]) as PackedScene).instantiate()
	modele.name = nom
	var taille: float = config["taille"]
	var largeur: float = taille * float(config["carrure"])
	modele.scale = Vector3(largeur, taille, largeur)
	var sq: Skeleton3D = modele.get_node("%GeneralSkeleton")
	for maillage: MeshInstance3D in sq.find_children("*", "MeshInstance3D", false, false):
		if String(maillage.name).to_lower().contains("hero"):
			modele.set_meta("tenue", Tenue.habiller(maillage, config))
		elif maillage.name == &"Eyebrows":
			_assombrir(maillage)
	for coiffure: String in config["cheveux"]:
		_coiffer(sq, coiffure)
	var tete := sq.find_bone("Head")
	if tete >= 0:
		sq.set_bone_pose_scale(tete, Vector3.ONE * float(config["tete"]))
	var lecteur := AnimationPlayer.new()
	lecteur.name = "Animation"
	lecteur.add_animation_library(Animations.NOM, Animations.librairie())
	modele.add_child(lecteur)
	return modele


static func porter_haut(modele: Node3D, porte: bool) -> void:
	(modele.get_meta("tenue") as ShaderMaterial).set_shader_parameter("haut_porte", porte)


static func main_droite(modele: Node3D) -> BoneAttachment3D:
	var sq: Skeleton3D = modele.get_node("%GeneralSkeleton")
	var attache := BoneAttachment3D.new()
	sq.add_child(attache)
	attache.bone_name = "RightHand"
	return attache


static func _coiffer(sq: Skeleton3D, coiffure: String) -> void:
	var source: Node = (load(CHEVEUX % coiffure) as PackedScene).instantiate()
	for maillage: MeshInstance3D in source.find_children("*", "MeshInstance3D", true, false):
		var copie := maillage.duplicate() as MeshInstance3D
		copie.owner = null
		copie.skeleton = NodePath("..")
		_assombrir(copie)
		sq.add_child(copie)
	source.free()


static func _assombrir(maillage: MeshInstance3D) -> void:
	var matiere := (maillage.mesh.surface_get_material(0) as BaseMaterial3D).duplicate() as BaseMaterial3D
	matiere.albedo_color = TEINTE_CHEVEUX
	maillage.material_override = matiere
