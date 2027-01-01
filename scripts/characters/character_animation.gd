# Bibliothèque d'animations unique, extraite d'Universal Animation Library et
# partagée par tous les personnages (squelettes retargetés à l'import).
extends RefCounted

const SOURCE := "res://assets/anim/ual.glb"
const NOM := "jeu"
# nom dans le jeu -> [nom dans ual.glb, en boucle]
const ALIAS := {
	"idle": ["Idle", true], "walk": ["Walk_Formal", true], "run": ["Jog_Fwd", true],
	"sprint": ["Sprint", true], "jump_start": ["Jump_Start", false], "jump": ["Jump", true],
	"jump_land": ["Jump_Land", false], "talk": ["Idle_Talking", true], "fight": ["Punch_Cross", false],
	"jab": ["Punch_Jab", false], "death": ["Death01", false], "sit": ["Sitting_Enter", false],
	"sit_idle": ["Sitting_Idle", true], "stand": ["Sitting_Exit", false],
	"sit_talk": ["Sitting_Talking", true], "fix": ["Fixing_Kneeling", false],
	"pickup": ["PickUp_Table", false], "interact": ["Interact", false], "dance": ["Dance", true],
	"crouch": ["Crouch_Idle", true], "crouch_walk": ["Crouch_Fwd", true], "roll": ["Roll", false],
	"hit": ["Hit_Chest", false], "hit_head": ["Hit_Head", false], "push": ["Push", true],
}

const MIXAMO := "res://assets/Characters/Mixamo/animations.res"

# Une seule posture d'attente pour tout le monde : celle de Junior.
const ATTENTE := "idle_h"

static var _librairie: AnimationLibrary
static var _mixamo := {}  # style -> librairie


# "ual" : librairie d'origine. "mixamo_f" / "mixamo_h" : la même, avec les clips
# Mixamo des femmes ou des hommes à la place de ceux qu'ils couvrent.
# "quartier" : la librairie d'origine avec l'attente de Junior (habitants).
static func librairie(style := "ual") -> AnimationLibrary:
	if style == "quartier":
		if not _mixamo.has(style):
			var voisins: AnimationLibrary = librairie().duplicate()
			voisins.remove_animation("idle")
			voisins.add_animation("idle", (load(MIXAMO) as AnimationLibrary).get_animation(ATTENTE))
			_mixamo[style] = voisins
		return _mixamo[style]
	if style != "ual":
		if not _mixamo.has(style):
			var resultat := AnimationLibrary.new()
			var base := librairie()
			for nom in base.get_animation_list():
				resultat.add_animation(nom, base.get_animation(nom))
			var clips: AnimationLibrary = load(MIXAMO)
			var suffixe := "_" + style.get_slice("_", 1)
			for clip in clips.get_animation_list():
				var nom := String(clip)
				if nom.ends_with("_f") or nom.ends_with("_h"):
					if not nom.ends_with(suffixe):
						continue
					nom = nom.trim_suffix(suffixe)
				if resultat.has_animation(nom):
					resultat.remove_animation(nom)
				resultat.add_animation(nom, clips.get_animation(clip))
			resultat.remove_animation("idle")
			resultat.add_animation("idle", clips.get_animation(ATTENTE))
			_mixamo[style] = resultat
		return _mixamo[style]
	if _librairie != null:
		return _librairie
	var modele: Node = (load(SOURCE) as PackedScene).instantiate()
	var lecteur: AnimationPlayer = modele.find_children("*", "AnimationPlayer", true, false)[0]
	_librairie = AnimationLibrary.new()
	for alias: String in ALIAS:
		var nom: String = ALIAS[alias][0]
		if not lecteur.has_animation(nom):
			push_warning("Animation absente : " + nom)
			continue
		var anim: Animation = lecteur.get_animation(nom).duplicate()
		anim.loop_mode = Animation.LOOP_LINEAR if ALIAS[alias][1] else Animation.LOOP_NONE
		# L'os « Root » ne bouge pas et n'existe pas sur les squelettes Mixamo.
		for t in range(anim.get_track_count() - 1, -1, -1):
			if String(anim.track_get_path(t)).ends_with(":Root"):
				anim.remove_track(t)
		_librairie.add_animation(alias, anim)
	_assise_au_sol(modele.find_children("*", "Skeleton3D", true, false)[0])
	modele.free()
	return _librairie


# Pose absente de la librairie : assis par terre, genoux pliés.
static func _assise_au_sol(sq: Skeleton3D) -> void:
	if not _librairie.has_animation("sit_idle"):
		return
	var anim: Animation = _librairie.get_animation("sit_idle").duplicate()
	var rotations := {}
	for t in anim.get_track_count():
		var i := sq.find_bone(String(anim.track_get_path(t).get_concatenated_subnames()))
		if i < 0:
			continue
		if anim.track_get_type(t) == Animation.TYPE_ROTATION_3D:
			rotations[i] = t
			sq.set_bone_pose_rotation(i, anim.rotation_track_interpolate(t, 0.0))
		elif anim.track_get_type(t) == Animation.TYPE_POSITION_3D and i == sq.find_bone("Hips"):
			var p: Vector3 = anim.position_track_interpolate(t, 0.0)
			for k in anim.track_get_key_count(t):
				anim.track_set_key_value(t, k, Vector3(p.x, p.y * 0.3, p.z))
	for cote in [["Left", 0.2], ["Right", -0.2]]:
		for partie in [["UpperLeg", "LowerLeg", Vector3(cote[1], 0.35, 0.92)], ["LowerLeg", "Foot", Vector3(0, -0.6, 0.8)]]:
			var i := sq.find_bone(cote[0] + partie[0])
			var enfant := sq.find_bone(cote[0] + partie[1])
			if i < 0 or enfant < 0 or not rotations.has(i):
				continue
			var parent := sq.get_bone_global_pose(sq.get_bone_parent(i)).basis.get_rotation_quaternion()
			var actuel := sq.get_bone_global_pose(i).basis.get_rotation_quaternion()
			var direction := actuel * sq.get_bone_rest(enfant).origin.normalized()
			var local := parent.inverse() * Quaternion(direction, (partie[2] as Vector3).normalized()) * actuel
			sq.set_bone_pose_rotation(i, local)
			for k in anim.track_get_key_count(rotations[i]):
				anim.track_set_key_value(rotations[i], k, local)
	_librairie.add_animation("ground", anim)
