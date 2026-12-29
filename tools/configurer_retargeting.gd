# Configure le retargeting natif de Godot, sans passer par l'inspecteur.
# Usage : godot --headless --path . -s tools/configurer_retargeting.gd
#         puis godot --headless --path . --import
extends SceneTree

const CHEVEUX := "res://assets/Characters/Hairstyles/Rigged to Head Bone/glTF (Godot -Unreal)/"
const CORPS := "res://assets/Characters/Base Characters/Godot - UE/"
const TAILLE_TEXTURE := 1024  # suffisant à l'écran d'un téléphone

# os du profil humanoïde -> os source ({c} = côté source)
const UAL_CENTRE := {"Root": "root", "Hips": "DEF-hips", "Spine": "DEF-spine.001", "Chest": "DEF-spine.002",
	"UpperChest": "DEF-spine.003", "Neck": "DEF-neck", "Head": "DEF-head"}
const UAL_COTE := {"Shoulder": "DEF-shoulder.{c}", "UpperArm": "DEF-upper_arm.{c}", "LowerArm": "DEF-forearm.{c}",
	"Hand": "DEF-hand.{c}", "UpperLeg": "DEF-thigh.{c}", "LowerLeg": "DEF-shin.{c}", "Foot": "DEF-foot.{c}",
	"Toes": "DEF-toe.{c}", "ThumbMetacarpal": "DEF-thumb.01.{c}", "ThumbProximal": "DEF-thumb.02.{c}",
	"ThumbDistal": "DEF-thumb.03.{c}"}
const UE_CENTRE := {"Root": "root", "Hips": "pelvis", "Spine": "spine_01", "Chest": "spine_02",
	"UpperChest": "spine_03", "Neck": "neck_01", "Head": "Head"}
const UE_COTE := {"Shoulder": "clavicle_{c}", "UpperArm": "upperarm_{c}", "LowerArm": "lowerarm_{c}",
	"Hand": "hand_{c}", "UpperLeg": "thigh_{c}", "LowerLeg": "calf_{c}", "Foot": "foot_{c}", "Toes": "ball_{c}",
	"ThumbMetacarpal": "thumb_01_{c}", "ThumbProximal": "thumb_02_{c}", "ThumbDistal": "thumb_03_{c}"}
const DOIGTS := {"Index": "index", "Middle": "middle", "Ring": "ring", "Little": "pinky"}
const PHALANGES := {"Proximal": "01", "Intermediate": "02", "Distal": "03"}

var _erreurs := 0


func _init() -> void:
	var ual := _carte("ual", UAL_CENTRE, UAL_COTE, "DEF-f_{d}.{n}.{c}", "L", "R")
	var ue := _carte("universal_base", UE_CENTRE, UE_COTE, "{d}_{n}_{c}", "l", "r")
	_configurer("res://assets/anim/ual.glb", ual)
	for f in ["Superhero_Male_FullBody", "Superhero_Female_FullBody"]:
		_configurer(CORPS + f + ".gltf", ue)
	for f in ["Hair_Buzzed", "Hair_BuzzedFemale", "Hair_Buns", "Hair_Beard"]:
		_configurer(CHEVEUX + f + ".gltf", ue)
	_limiter_textures("res://assets/Characters")
	print("Retargeting configuré, erreurs : ", _erreurs)
	quit(1 if _erreurs > 0 else 0)


func _carte(nom: String, centre: Dictionary, cotes: Dictionary, doigt: String, gauche: String, droite: String) -> BoneMap:
	var carte := BoneMap.new()
	carte.profile = SkeletonProfileHumanoid.new()
	for os: String in centre:
		carte.set_skeleton_bone_name(os, centre[os])
	for cote in [["Left", gauche], ["Right", droite]]:
		for os: String in cotes:
			carte.set_skeleton_bone_name(cote[0] + os, (cotes[os] as String).format({"c": cote[1]}))
		for d: String in DOIGTS:
			for p: String in PHALANGES:
				carte.set_skeleton_bone_name(cote[0] + d + p,
					doigt.format({"d": DOIGTS[d], "n": PHALANGES[p], "c": cote[1]}))
	var chemin := "res://resources/retargeting/%s.tres" % nom
	ResourceSaver.save(carte, chemin)
	return load(chemin)


func _configurer(source: String, carte: BoneMap) -> void:
	var scene := load(source) as PackedScene
	if scene == null:
		_echec(source + " : non importé (lancer --import d'abord)")
		return
	var racine := scene.instantiate()
	var squelettes := racine.find_children("*", "Skeleton3D", true, false)
	if squelettes.size() != 1:
		_echec(source + " : un squelette attendu")
		return
	var squelette: Skeleton3D = squelettes[0]
	var fichier := ConfigFile.new()
	fichier.load(source + ".import")
	var sous: Dictionary = fichier.get_value("params", "_subresources", {})
	# Déjà retargeté : le nœud a été renommé, on garde le chemin enregistré.
	if squelette.name != &"GeneralSkeleton":
		for i in carte.profile.bone_size:
			var voulu := carte.get_skeleton_bone_name(carte.profile.get_bone_name(i))
			if voulu != &"" and squelette.find_bone(voulu) < 0:
				_echec("%s : os introuvable %s" % [source, voulu])
		sous = {"nodes": {"PATH:" + str(racine.get_path_to(squelette)): {
			"retarget/bone_map": carte,
			"retarget/bone_renamer/rename_bones": true,
			"retarget/bone_renamer/unique_node/make_unique": true,
			"retarget/bone_renamer/unique_node/skeleton_name": "GeneralSkeleton",
			"retarget/rest_fixer/apply_node_transforms": true,
			"retarget/rest_fixer/normalize_position_tracks": true,
			"retarget/rest_fixer/overwrite_axis": true,
		}}}
		fichier.set_value("params", "_subresources", sous)
		fichier.save(source + ".import")
	racine.free()


func _limiter_textures(dossier: String) -> void:
	if FileAccess.file_exists(dossier + "/.gdignore"):
		return
	for d in DirAccess.get_directories_at(dossier):
		_limiter_textures(dossier + "/" + d)
	for f in DirAccess.get_files_at(dossier):
		if f.ends_with(".png.import"):
			var fichier := ConfigFile.new()
			fichier.load(dossier + "/" + f)
			fichier.set_value("params", "process/size_limit", TAILLE_TEXTURE)
			fichier.save(dossier + "/" + f)


func _echec(message: String) -> void:
	_erreurs += 1
	push_error(message)
