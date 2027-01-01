# Météo : pilote un Sky3D (nuages, brouillard, lumière) et la pluie.
# Mode scénarisé : changer_meteo(). Mode automatique : automatique = true.
extends Node3D

signal meteo_changee(nom: String)

const Eclairs = preload("res://scripts/environment/lightning_controller.gd")

# nuages (cumulus, cirrus), vue (distance en m où tout est noyé), soleil, ciel, pluie (0..1), vent (m/s)
const PROFILS := {
	"beau": {"cumulus": 0.25, "cirrus": 0.35, "vue": 125.0, "soleil": 1.0, "ciel": 1.0, "pluie": 0.0, "vent": 1.0},
	"nuageux": {"cumulus": 0.7, "cirrus": 0.8, "vue": 110.0, "soleil": 0.55, "ciel": 0.75, "pluie": 0.0, "vent": 3.0},
	"pluie": {"cumulus": 0.85, "cirrus": 1.2, "vue": 75.0, "soleil": 0.3, "ciel": 0.55, "pluie": 0.55, "vent": 4.0},
	"orage": {"cumulus": 1.0, "cirrus": 1.8, "vue": 60.0, "soleil": 0.25, "ciel": 0.5, "pluie": 1.0, "vent": 9.0},
	"brouillard": {"cumulus": 0.5, "cirrus": 0.6, "vue": 35.0, "soleil": 0.45, "ciel": 0.8, "pluie": 0.0, "vent": 0.5},
}
# Poids du tirage automatique depuis chaque état (enchaînements plausibles).
const SUITES := {
	"beau": {"beau": 6, "nuageux": 3, "brouillard": 1},
	"nuageux": {"beau": 4, "pluie": 4, "nuageux": 2},
	"pluie": {"nuageux": 5, "orage": 2, "pluie": 3},
	"orage": {"pluie": 1},
	"brouillard": {"beau": 3, "nuageux": 1},
}

@export var automatique := false
@export var duree_etat := 90.0  # secondes entre deux tirages automatiques

var ciel  # nœud Sky3D, à fournir avant add_child
var meteo := "beau"
var abri := false  # vrai à l’intérieur : la pluie n’est pas dessinée
var valeurs: Dictionary = PROFILS["beau"].duplicate()

var _depart: Dictionary
var _temps := 1.0
var _duree := 1.0
var _attente := 0.0
var _pluie: CPUParticles3D
var _matiere_pluie: StandardMaterial3D
var _eclairs: Node3D
var _brume: MeshInstance3D  # ceinture à l'horizon : ni vide ni coupure au loin
var _matiere_brume: StandardMaterial3D


func _ready() -> void:
	_creer_pluie()
	_creer_brume()
	_eclairs = Eclairs.new()
	add_child(_eclairs)
	_depart = valeurs.duplicate()
	ciel.fog_enabled = false
	ciel.environment.fog_enabled = true
	ciel.environment.fog_mode = Environment.FOG_MODE_DEPTH
	ciel.environment.fog_density = 1.0
	ciel.environment.fog_aerial_perspective = 0.0
	_appliquer()


func changer_meteo(nom: String, duree := 8.0) -> void:
	if not PROFILS.has(nom):
		push_warning("Météo inconnue : " + nom)
		return
	meteo = nom
	_depart = valeurs.duplicate()
	_temps = 0.0
	_duree = maxf(duree, 0.01)
	meteo_changee.emit(nom)


func _process(delta: float) -> void:
	if automatique:
		_attente += delta
		if _attente >= duree_etat:
			_attente = 0.0
			var suites: Dictionary = SUITES[meteo]
			var rng := RandomNumberGenerator.new()
			rng.randomize()
			changer_meteo(suites.keys()[rng.rand_weighted(PackedFloat32Array(suites.values()))])
	if _temps < _duree:
		_temps = minf(_temps + delta, _duree)
		var t := smoothstep(0.0, 1.0, _temps / _duree)
		for cle: String in valeurs:
			valeurs[cle] = lerpf(_depart[cle], PROFILS[meteo][cle], t)
		_appliquer()
	_eclairs.actif = meteo == "orage" and valeurs["pluie"] > 0.8
	# Brouillard natif : celui de Sky3D est invisible à l'échelle d'une cour.
	var teinte := Color(0.74, 0.68, 0.64) if ciel.is_day() else Color(0.05, 0.06, 0.09)
	ciel.environment.fog_light_color = teinte
	_matiere_brume.albedo_color = teinte
	var camera := get_viewport().get_camera_3d()
	if camera:
		_brume.global_position = camera.global_position
	_pluie.visible = _pluie.emitting and not abri
	if camera:  # la pluie suit la caméra : peu de particules suffisent
		_pluie.global_position = camera.global_position + Vector3(0, 6, 0) - camera.global_basis.z * 5.0


func _appliquer() -> void:
	ciel.sky.cumulus_coverage = valeurs["cumulus"]
	ciel.sky.cirrus_coverage = valeurs["cirrus"]
	var vue: float = valeurs["vue"]
	ciel.environment.fog_depth_begin = vue * 0.3
	ciel.environment.fog_depth_end = vue
	# Par beau temps le ciel reste bleu ; il se voile quand la vue baisse.
	ciel.environment.fog_sky_affect = clampf((110.0 - vue) / 90.0, 0.0, 0.85)
	ciel.sun_energy = valeurs["soleil"]
	ciel.skydome_energy = valeurs["ciel"]
	ciel.wind_speed = valeurs["vent"]
	var pluie: float = valeurs["pluie"]
	_pluie.emitting = pluie > 0.01
	_pluie.visible = _pluie.emitting
	_matiere_pluie.albedo_color.a = 0.6 * pluie


func _creer_pluie() -> void:
	_matiere_pluie = StandardMaterial3D.new()
	_matiere_pluie.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_matiere_pluie.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_matiere_pluie.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	_matiere_pluie.albedo_color = Color(0.75, 0.82, 0.9, 0.0)
	var goutte := QuadMesh.new()
	goutte.size = Vector2(0.012, 0.45)
	goutte.material = _matiere_pluie
	_pluie = CPUParticles3D.new()
	_pluie.mesh = goutte
	_pluie.amount = 900
	_pluie.lifetime = 0.8
	_pluie.preprocess = 0.8
	_pluie.local_coords = false
	_pluie.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_pluie.emission_box_extents = Vector3(9, 0.5, 9)
	_pluie.direction = Vector3.DOWN
	_pluie.spread = 2.0
	_pluie.gravity = Vector3.ZERO
	_pluie.initial_velocity_min = 11.0
	_pluie.initial_velocity_max = 13.0
	_pluie.emitting = false
	add_child(_pluie)


# Un anneau de brume autour de la caméra, opaque sous l'horizon et qui s'efface
# vers le haut. Il est plus loin que la distance de vue, donc rien ne le traverse.
func _creer_brume() -> void:
	const RAYON := 135.0
	const COTES := 32
	# [hauteur par rapport à l'œil, opacité]
	const ANNEAUX := [[-80.0, 1.0], [0.0, 1.0], [5.0, 0.85], [14.0, 0.35], [30.0, 0.0]]
	var sommets := PackedVector3Array()
	var couleurs := PackedColorArray()
	var indices := PackedInt32Array()
	for anneau: Array in ANNEAUX:
		for i in COTES + 1:
			var a := TAU * i / COTES
			sommets.append(Vector3(cos(a) * RAYON, anneau[0], sin(a) * RAYON))
			couleurs.append(Color(1, 1, 1, anneau[1]))
	for j in ANNEAUX.size() - 1:
		for i in COTES:
			var bas := j * (COTES + 1) + i
			var haut := bas + COTES + 1
			indices.append_array([bas, bas + 1, haut, bas + 1, haut + 1, haut])
	var tableaux := []
	tableaux.resize(Mesh.ARRAY_MAX)
	tableaux[Mesh.ARRAY_VERTEX] = sommets
	tableaux[Mesh.ARRAY_COLOR] = couleurs
	tableaux[Mesh.ARRAY_INDEX] = indices
	var maillage := ArrayMesh.new()
	maillage.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tableaux)
	_matiere_brume = StandardMaterial3D.new()
	_matiere_brume.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_matiere_brume.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_matiere_brume.vertex_color_use_as_albedo = true
	_matiere_brume.cull_mode = BaseMaterial3D.CULL_DISABLED
	_matiere_brume.disable_fog = true
	_matiere_brume.render_priority = -1  # avant la pluie
	_brume = MeshInstance3D.new()
	_brume.mesh = maillage
	_brume.material_override = _matiere_brume
	_brume.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_brume)
