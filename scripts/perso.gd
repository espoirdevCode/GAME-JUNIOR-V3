# Un personnage : mannequin + animations de la librairie. Changer MODELE plus tard.
extends RefCounted

const MODELE := preload("res://assets/anim/ual.glb")
const ALIAS := {
	"idle": "Idle_Loop", "walk": "Walk_Formal_Loop", "run": "Jog_Fwd_Loop", "sprint": "Sprint_Loop",
	"jump": "Jump_Loop", "talk": "Idle_Talking_Loop", "fight": "Punch_Cross", "jab": "Punch_Jab",
	"death": "Death01", "sit": "Sitting_Enter", "sit_idle": "Sitting_Idle_Loop", "stand": "Sitting_Exit",
	"sit_talk": "Sitting_Talking_Loop", "fix": "Fixing_Kneeling", "pickup": "PickUp_Table",
	"interact": "Interact", "dance": "Dance_Loop", "crouch": "Crouch_Idle_Loop",
	"crouch_walk": "Crouch_Fwd_Loop", "roll": "Roll", "hit": "Hit_Chest", "push": "Push_Loop",
}


static func creer(couleur: Color, taille: float) -> Node3D:
	var modele: Node3D = MODELE.instantiate()
	modele.scale = Vector3.ONE * taille
	var matiere := StandardMaterial3D.new()
	matiere.albedo_color = couleur
	for mesh: MeshInstance3D in modele.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = matiere
	var lecteur: AnimationPlayer = modele.find_children("*", "AnimationPlayer", true, false)[0]
	var librairie := AnimationLibrary.new()
	for alias: String in ALIAS:
		var nom: String = ALIAS[alias]
		if not lecteur.has_animation(nom):
			nom = nom.trim_suffix("_Loop")
		if not lecteur.has_animation(nom):
			push_warning("Animation absente : " + ALIAS[alias])
			continue
		var anim: Animation = lecteur.get_animation(nom).duplicate()
		anim.loop_mode = Animation.LOOP_LINEAR if ALIAS[alias].ends_with("_Loop") else Animation.LOOP_NONE
		librairie.add_animation(alias, anim)
	lecteur.add_animation_library("jeu", librairie)
	_assise_au_sol(modele, lecteur, librairie)
	return modele


static func os(squelette: Skeleton3D, fin: String) -> int:
	for i in squelette.get_bone_count():
		if squelette.get_bone_name(i).replace("_", ".").ends_with(fin):
			return i
	return -1


# Pose absente de la librairie : assis par terre, genoux pliés.
static func _assise_au_sol(modele: Node3D, lecteur: AnimationPlayer, librairie: AnimationLibrary) -> void:
	var sq: Skeleton3D = modele.find_children("*", "Skeleton3D", true, false)[0]
	var anim: Animation = librairie.get_animation("sit_idle").duplicate()
	var rotations := {}
	for t in anim.get_track_count():
		var i := sq.find_bone(String(anim.track_get_path(t).get_concatenated_subnames()))
		if i < 0:
			continue
		if anim.track_get_type(t) == Animation.TYPE_ROTATION_3D:
			rotations[i] = t
			sq.set_bone_pose_rotation(i, anim.rotation_track_interpolate(t, 0.0))
		elif anim.track_get_type(t) == Animation.TYPE_POSITION_3D:
			if i == os(sq, "hips"):
				var p: Vector3 = anim.position_track_interpolate(t, 0.0)
				for k in anim.track_get_key_count(t):
					anim.track_set_key_value(t, k, Vector3(p.x, p.y * 0.3, p.z))
	for cote in [[".L", 0.2], [".R", -0.2]]:
		for partie in [["thigh", "shin", Vector3(cote[1], 0.35, 0.92)], ["shin", "foot", Vector3(0, -0.6, 0.8)]]:
			var i := os(sq, partie[0] + cote[0])
			var enfant := os(sq, partie[1] + cote[0])
			if i < 0 or enfant < 0 or not rotations.has(i):
				continue
			var parent := sq.get_bone_global_pose(sq.get_bone_parent(i)).basis.get_rotation_quaternion()
			var actuel := sq.get_bone_global_pose(i).basis.get_rotation_quaternion()
			var direction := actuel * sq.get_bone_rest(enfant).origin.normalized()
			var local := parent.inverse() * Quaternion(direction, partie[2].normalized()) * actuel
			sq.set_bone_pose_rotation(i, local)
			for k in anim.track_get_key_count(rotations[i]):
				anim.track_set_key_value(rotations[i], k, local)
	sq.reset_bone_poses()
	librairie.add_animation("ground", anim)
