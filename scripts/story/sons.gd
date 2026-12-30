# Voix et bruitages. Pour remplacer un son provisoire, déposer un .ogg ou .mp3
# du même nom à côté du .wav (voir docs/SCRIPT_VOIX.md).
extends Node

const DOSSIER := "res://assets/audio/%s/%s.%s"
# Réplique affichée -> fichier de voix.
const VOIX := {
	"Sarah : Junior, regarde le ciel… Il est devenu tout noir !": "orage_01",
	"Junior : Pourtant, il faisait beau tout à l’heure.": "orage_02",
	"Sarah : Aïe ! Tu as entendu ça ?": "orage_03",
	"Junior : C’est l’orage ! Il arrive sur nous !": "orage_04",
	"Maman : Junior ! Sarah ! Rentrez vite, il va pleuvoir !": "orage_05",
	"Sarah : Ça y est, ça tombe !": "orage_06",
	"Junior : Cours, Sarah ! À la maison !": "orage_07",
	"Sarah : Attends-moi !": "orage_08",
	"Maman : Regardez-moi ça, vous êtes trempés ! Venez vous sécher.": "orage_09",
	"Junior : On a couru aussi vite qu’on a pu, maman.": "orage_10",
	"Voisin : Bonjour Junior ! Ça va chez vous ?": "pnj_voisin",
	"Voisine : Salue ta maman de ma part.": "pnj_voisine",
	"Brice : Junior ! On joue au foot tout à l’heure ?": "pnj_brice",
	"Tonton Paul : L’école d’abord, mon petit.": "pnj_paul",
	"Tata Mado : Comme tu as grandi !": "pnj_mado",
	"Grâce : Sarah est à la maison ?": "pnj_grace",
	"Maman : Junior ! Debout, ou je viens avec le seau d’eau !": "etape0_01_maman",
	"Junior : Je suis debout !": "etape0_02_junior",
	"Maman : Ta chemise est à l’envers, monsieur le savant.": "etape1_01_maman",
	"Junior : C’est la mode, Maman.": "etape1_02_junior",
	"Maman : La mode va aller me chercher de l’eau.": "etape1_03_maman",
	"Junior : Toujours moi…": "etape2_01_junior",
	"Junior : Plus vite, l’eau… l’école ne va pas m’attendre.": "etape3_01_junior",
	"Maman : Merci, mon fils.": "etape4_01_maman",
	"Maman : Va voir ta sœur dans la cour, elle t’attend. Et ton père est au portail.": "etape4_02_maman",
	"Sarah : Grand frère, regarde ! C’est nous quatre.": "etape5_01_sarah",
	"Junior : Pourquoi je suis si grand ?": "etape5_02_junior",
	"Sarah : Parce que tu es mon grand frère. Tu m’aides ce soir ?": "etape5_03_sarah",
	"Junior : Promis.": "etape5_04_junior",
	"Papa : Tiens, pour le transport.": "etape6_01_papa",
	"Junior : Merci, Papa.": "etape6_02_junior",
	"Papa : Cette année, ta place se mérite.": "etape6_03_papa",
	"Papa : Et choisis bien tes amis.": "etape6_04_papa",
	"Sarah : Grand frère ! Regarde-moi !": "appel_01_sarah",
	"Sarah : Tu joues avec moi ?": "appel_02_sarah",
	"Sarah : Maman te cherche !": "appel_03_sarah",
	"Sarah : J’ai fait un dessin… après !": "appel_04_sarah",
	"Brazzaville, 7 heures du matin. Le coq chante.": "intro_01_narrateur",
	"La maison s’éveille.": "intro_02_narrateur",
	"Junior : Je suis debout, je suis debout…": "intro_03_junior",
	"Junior : Choisir ses amis… comme si c’était si facile.": "fin_01_junior",
	"Junior : Pas sans ma chemise !": "porte_01_junior",
	"Junior : Mes vieux cahiers d’école.": "tiroir_01_junior",
	"La pluie se calme.": "orage_11_narrateur",
}

var _voix := AudioStreamPlayer.new()
var _pas := AudioStreamPlayer.new()
var _boucles := {}  # nom -> lecteur
var _allure := ""
var _porte_ouverte := false


func _ready() -> void:
	add_child(_voix)
	add_child(_pas)
	_pas.finished.connect(_pas.play)


static func charger(dossier: String, nom: String) -> AudioStream:
	for extension in ["ogg", "mp3", "wav"]:
		var chemin := DOSSIER % [dossier, nom, extension]
		if ResourceLoader.exists(chemin):
			return load(chemin)
	return null


# Dit une réplique et renvoie sa durée (0 si elle n'a pas de voix).
func dire(texte: String) -> float:
	if not VOIX.has(texte):
		return 0.0
	var flux := charger("voix", VOIX[texte])
	if flux == null:
		return 0.0
	if _voix.stream != flux or not _voix.playing:
		_voix.stream = flux
		_voix.play()
	return flux.get_length()


func taire() -> void:
	_voix.stop()


# Son ponctuel.
func jouer(nom: String, volume := 0.0) -> void:
	var lecteur := AudioStreamPlayer.new()
	lecteur.stream = charger("sons", nom)
	lecteur.volume_db = volume
	lecteur.finished.connect(lecteur.queue_free)
	add_child(lecteur)
	lecteur.play()


func _boucle(nom: String, active: bool, volume := 0.0) -> void:
	var lecteur: AudioStreamPlayer = _boucles.get(nom)
	if lecteur == null:
		lecteur = AudioStreamPlayer.new()
		lecteur.stream = charger("sons", nom)
		lecteur.finished.connect(lecteur.play)
		add_child(lecteur)
		_boucles[nom] = lecteur
	lecteur.volume_db = volume
	if active and not lecteur.playing:
		lecteur.play()
	elif not active and lecteur.playing:
		lecteur.stop()


# Ambiances, pas et porte, d'après l'état du jeu à chaque image.
func actualiser(dehors: bool, pluie: float, radio: bool, animation: String, porte: bool) -> void:
	_boucle("ambiance_cour_boucle", dehors and pluie < 0.2, -8.0)
	_boucle("pluie_boucle", pluie > 0.05, linear_to_db(maxf(pluie, 0.05)) - (0.0 if dehors else 14.0))
	_boucle("radio_boucle", radio and not dehors, -10.0)
	var allure := ""
	if animation == "jeu/walk":
		allure = "pas_marche_boucle"
	elif animation in ["jeu/run", "jeu/sprint"]:
		allure = "pas_course_boucle"
	if allure != _allure:
		_allure = allure
		_pas.stop()
		if allure != "":
			_pas.stream = charger("sons", allure)
			_pas.play()
	if porte != _porte_ouverte:
		_porte_ouverte = porte
		jouer("porte")
