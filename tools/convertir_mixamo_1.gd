# Usage : copier les FBX et ces deux scripts dans un projet Godot vide, importer, lancer
# l’étape 1, réimporter, lancer l’étape 2, puis copier sortie/ dans assets/Characters/Mixamo/.
# Conversion Mixamo, étape 1 : cartes d'os humanoïdes et réglages d'import des FBX.
extends SceneTree
func _init() -> void:
	var profil := SkeletonProfileHumanoid.new()
	var correspond := {"Hips": "Hips", "Spine": "Spine", "Chest": "Spine1", "UpperChest": "Spine2", "Neck": "Neck", "Head": "Head"}
	for c in ["Left", "Right"]:
		for p in [["Shoulder", "Shoulder"], ["UpperArm", "Arm"], ["LowerArm", "ForeArm"], ["Hand", "Hand"],
				["UpperLeg", "UpLeg"], ["LowerLeg", "Leg"], ["Foot", "Foot"], ["Toes", "ToeBase"]]:
			correspond[c + p[0]] = c + p[1]
		var rang := 1
		for os in ["ThumbMetacarpal", "ThumbProximal", "ThumbDistal"]:
			correspond[c + os] = "%sHandThumb%d" % [c, rang]
			rang += 1
		for doigt in [["Index", "Index"], ["Middle", "Middle"], ["Ring", "Ring"], ["Little", "Pinky"]]:
			rang = 1
			for partie in ["Proximal", "Intermediate", "Distal"]:
				correspond[c + doigt[0] + partie] = "%sHand%s%d" % [c, doigt[1], rang]
				rang += 1
	for f in DirAccess.get_files_at("res://"):
		if not f.ends_with(".fbx"):
			continue
		var scene: Node = load("res://" + f).instantiate()
		var sq: Skeleton3D = scene.find_children("*", "Skeleton3D", true, false)[0]
		var prefixe := sq.get_bone_name(0).trim_suffix("Hips")
		var carte := BoneMap.new()
		carte.profile = profil
		for os: String in correspond:
			if sq.find_bone(prefixe + correspond[os]) >= 0:
				carte.set_skeleton_bone_name(os, prefixe + correspond[os])
			else:
				print(f, " os absent : ", correspond[os])
		ResourceSaver.save(carte, "res://%sos.tres" % prefixe)
		var texte := FileAccess.get_file_as_string("res://%s.import" % f)
		var reglages := {"nodes": {"PATH:" + String(scene.get_path_to(sq)): {
			"retarget/bone_map": load("res://%sos.tres" % prefixe),
			"retarget/bone_renamer/rename_bones": true,
			"retarget/bone_renamer/unique_node/make_unique": true,
			"retarget/bone_renamer/unique_node/skeleton_name": "GeneralSkeleton",
			"retarget/rest_fixer/apply_node_transforms": true,
			"retarget/rest_fixer/normalize_position_tracks": true,
			"retarget/rest_fixer/overwrite_axis": true}}}
		var cfg := ConfigFile.new()
		cfg.load("res://%s.import" % f)
		cfg.set_value("params", "_subresources", reglages)
		cfg.save("res://%s.import" % f)
		scene.free()
	quit()
