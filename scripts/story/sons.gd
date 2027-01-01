# Voix et bruitages. Pour remplacer un son provisoire, déposer un .ogg ou .mp3
# du même nom à côté du .wav (voir docs/SCRIPT_VOIX.md).
extends Node

const DOSSIER := "res://assets/audio/%s/%s.%s"
# Réplique affichée -> fichier de voix.
const VOIX := {
	"Élève : Bébé à sa maman !!!": "l8_eleve_01",
	"Élève : Tiens, l’intello est tout seul !": "l8_eleve_02",
	"Junior : Aïe !!!": "l8_junior_01",
	"Junior (tout bas) : L’argent du taxi… je le garde. On ne sait jamais !": "l8_junior_02",
	"Patrick : Rendez-le-moi !!! C’est mon cartable !": "l8_patrick_01",
	"Kevin : Saute, petit ! Saute !!!": "l8_kevin_01",
	"Junior (tout bas) : Si je bouge, ils vont tous me regarder…": "l8_junior_03",
	"Junior (tout bas) : Qu’est-ce que je fais ?": "l8_junior_04",
	"Junior : Rendez-lui son cartable !!!": "l8_junior_05",
	"Kevin : Oh !!! Voilà le défenseur ! Tiens, prends-le, ton truc.": "l8_kevin_02",
	"Patrick : Merci… Tu es dans quelle classe ?": "l8_patrick_02",
	"Junior : Pas la tienne. Et fais attention à toi !": "l8_junior_06",
	"Junior (tout bas) : Je ne le connais même pas…": "l8_junior_07",
	"Kevin : Toi, au moins, tu sais te taire. C’est bien !": "l8_kevin_03",
	"Patrick : C’est pas drôle !!! Rendez-le !": "l8_patrick_03",
	"Élève : La cloche !!! En classe !": "l8_eleve_03",
	"M. Ngoma : Asseyez-vous !!! Aujourd’hui, interrogation orale.": "l8_ngoma_01",
	"M. Ngoma : Junior ! Tu commences.": "l8_ngoma_02",
	"M. Ngoma : La tension électrique, on la mesure en quoi ?": "l8_ngoma_03",
	"M. Ngoma : Douze fois douze ?": "l8_ngoma_04",
	"M. Ngoma : Quel fleuve sépare Brazzaville de Kinshasa ?": "l8_ngoma_05",
	"M. Ngoma : Très bien !": "l8_ngoma_06",
	"M. Ngoma : Non !!! Révise tes leçons !": "l8_ngoma_07",
	"M. Ngoma : La meilleure note, encore une fois !": "l8_ngoma_08",
	"M. Ngoma : Tu peux faire mieux, Junior.": "l8_ngoma_09",
	"Kevin : Oh !!! Le chouchou du professeur !": "l8_kevin_04",
	"Junior (tout bas) : Tais-toi, tais-toi, tais-toi…": "l8_junior_08",
	"Kevin : Eh, l’intello ! Tu sais faire autre chose que lire ?": "l8_kevin_05",
	"Junior : Je sais faire plein de choses !": "l8_junior_09",
	"Kevin : Alors viens au terrain après les cours. Sauf si Maman t’attend !!!": "l8_kevin_06",
	"Junior (tout bas) : J’ai des leçons ce soir…": "l8_junior_10",
	"Junior : Non merci. J’ai des leçons à réviser.": "l8_junior_11",
	"Kevin : Des leçons !!! Vous entendez ça ?": "l8_kevin_07",
	"Junior : Tes bêtises ne m’intéressent pas !": "l8_junior_12",
	"Kevin : Tu te crois mieux que nous ?! Tu vas le regretter !": "l8_kevin_08",
	"Junior (tout bas) : Qu’ils rigolent… Je m’en fiche.": "l8_junior_13",
	"Kevin : Passe !!! Passe le ballon !": "l8_kevin_09",
	"Élève : Buuut !!! Kevin, tu es le meilleur !": "l8_eleve_04",
	"Junior (tout bas) : Ils rigolent bien, quand même…": "l8_junior_14",
	"Junior (tout bas) : Juste regarder, ce n’est rien…": "l8_junior_15",
	"Junior (tout bas) : Non. Je rentre.": "l8_junior_16",
	"Junior (tout bas) : Une minute… Puis une autre…": "l8_junior_17",
	"Junior (tout bas) : Il fait déjà noir ?! Maman va me tuer !!!": "l8_junior_18",
	"Junior (tout bas) : Et si j’avais dit oui ?…": "l8_junior_19",
	"Junior : Aïe !!! Ma tête !": "l6_junior_01",
	"Junior : Oh ! Pardon, pardon !!!": "l6_junior_02",
	"Junior (tout bas) : Aaah… ça rafraîchit !": "l6_junior_03",
	"Junior (tout bas) : D’abord, poser ce seau…": "l6_junior_04",
	"Junior (tout bas) : Pff… vite, on étouffe là-dedans !": "l6_junior_05",
	"Maman : Junior !!! L’école d’abord, la danse après !": "l6_maman_01",
	"Maman : Eh !!! Doucement, tu vas me renverser !": "l6_maman_02",
	"Papa : Hé !!! On ne court pas comme ça !": "l6_papa_01",
	"Sarah : Aïe !!! Grand frère, mon pied !": "l6_sarah_01",
	"Mama Rose : Les mangues ! Elles sont sucrées, les mangues !!!": "l4_mama_rose_01",
	"Ya Pierre : Junior ! Pas d’argent, pas d’orange, hein !": "l4_ya_pierre_01",
	"Tata Nadège : Dis à ta mère que mes tomates sont arrivées !": "l4_tata_nadege_01",
	"Papa Michel : Bananes ! Les bonnes bananes !!!": "l4_papa_michel_01",
	"Mama Cécile : Tu pars à l’école sans manger ?!": "l4_mama_cecile_01",
	"Junior (tout bas) : Encore la corvée d’eau…": "l3_junior_01",
	"Junior : Non, pas cette fois, Maman !!!": "l3_junior_02",
	"Maman : Pardon ?!!! Tu deviens impoli, Junior !": "l3_maman_01",
	"Maman : Papa ! Sarah ! Venez voir ça !!!": "l3_maman_02",
	"Maman : Sarah, ne suis surtout pas l’exemple de ton frère !": "l3_maman_03",
	"Sarah : Oui, Maman…": "l3_sarah_01",
	"Papa : Junior !!! C’est comme ça qu’on parle à ta mère ?!": "l3_papa_01",
	"Junior (tout bas) : Aïe… Papa est vraiment fâché.": "l3_junior_03",
	"Junior : Pardon, Maman… J’y vais tout de suite.": "l3_junior_04",
	"Papa : Et que ça ne se reproduise plus !": "l3_papa_02",
	"Maman : Allez, file ! Le seau est devant la porte !": "l3_maman_04",
	"Junior : Mais c’est toujours moi ! Toujours moi !!!": "l3_junior_05",
	"Papa : Tu oses me répondre ?!!!": "l3_papa_03",
	"Junior (tout bas) : Ce soir, les autres jouent au foot…": "l3_junior_06",
	"Junior : Non, pas ce soir. Débrouille-toi !": "l3_junior_07",
	"Sarah : Tu deviens méchant… Avant, tu m’aidais toujours.": "l3_sarah_02",
	"Sarah : D’accord, j’arrive !": "l3_sarah_03",
	"Sarah : Non… Tu n’es pas gentil avec moi.": "l3_sarah_04",
	"Sarah : D’accord, je reste ici.": "l3_sarah_05",
	"Junior (tout bas) : Fermée… Pas touche à la chambre des parents !": "l3_junior_08",
	"Maman : Te voilà enfin ! Va chercher de l’eau dehors pour te laver !": "l1_maman_01",
	"Junior : Maintenant, Maman ?!": "l1_junior_01",
	"Maman : Non, l’année prochaine ! Le seau est devant la porte, vite !": "l1_maman_02",
	"Junior (tout bas) : Vide, évidemment…": "l1_junior_02",
	"Junior (tout bas) : Allez, coule ! Je vais être en retard !": "l1_junior_03",
	"Junior (tout bas) : Aïe aïe aïe ! Elle est glacée !": "l1_junior_04",
	"Junior (tout bas) : Voilà. Propre… et beau, en plus !": "l1_junior_05",
	"Maman : Ah ! Là, tu ressembles à un élève !": "l1_maman_03",
	"Junior : J’ai toujours été beau, Maman !": "l1_junior_06",
	"Maman : C’est ça ! Ta sœur t’attend dans la cour !": "l1_maman_04",
	"Maman : Et après, va au portail : ton père veut te voir !": "l1_maman_05",
	"Sarah : Grand frère ! Regarde mon dessin, c’est nous quatre !": "l1_sarah_01",
	"Junior : Wouah ! Mais pourquoi je suis aussi grand ?": "l1_junior_07",
	"Sarah : Parce que tu es mon grand frère ! Tu m’aides ce soir ?": "l1_sarah_02",
	"Junior : Oui, promis !": "l1_junior_08",
	"Papa : Junior ! Approche. Tiens, pour le transport.": "l1_papa_01",
	"Junior : Merci, Papa !": "l1_junior_09",
	"Papa : Cette année, ta place, il faudra la mériter !": "l1_papa_02",
	"Papa : Et choisis bien tes amis.": "etape6_04_papa",
	"Maman : Junior, réveille-toi ! Tu dois aller à l’école !!!": "l1_maman_06",
	"Junior : Je suis déjà réveillé !!!": "l1_junior_10",
	"Voisin : Eh, Junior ! Bien dormi ?!": "l1_voisin_01",
	"Voisine : Dis bonjour à ta maman !": "l1_voisine_01",
	"Brice : Junior ! Foot après les cours, hein !": "l1_brice_01",
	"Tonton Paul : File à l’école, champion !": "l1_tonton_paul_01",
	"Tata Mado : Hé ! Comme tu as grandi, toi !": "l1_tata_mado_01",
	"Grâce : Elle est où, Sarah ?": "l1_grace_01",
	"Sarah : Grand frère ! Regarde le ciel, il est tout noir !": "l1_sarah_03",
	"Junior : Quoi ?! Il faisait beau il y a deux minutes !": "l1_junior_11",
	"Sarah : Aaah ! Tu as entendu ça ?!": "l1_sarah_04",
	"Junior : C’est l’orage ! Il arrive sur nous !": "orage_04",
	"Maman : Les enfants ! Rentrez vite, il va pleuvoir !!!": "l1_maman_07",
	"Sarah : Ça y est, ça tombe !": "orage_06",
	"Junior : Cours, Sarah ! À la maison !": "orage_07",
	"Sarah : Attends-moi !": "orage_08",
	"Maman : Regardez-moi ça ! Trempés comme des poissons !": "l1_maman_08",
	"Junior : Mais on a couru, Maman !": "l1_junior_12",
	"Junior (tout bas) : Choisir mes amis… Je ne suis plus un bébé !": "l1_junior_13",
	"Sarah : Grand frère ! Regarde-moi !": "appel_01_sarah",
	"Sarah : Tu joues avec moi ?": "appel_02_sarah",
	"Sarah : Maman te cherche !": "appel_03_sarah",
	"Sarah : J’ai fait un dessin… après !": "appel_04_sarah",
	"Junior : Mes vieux cahiers d’école.": "tiroir_01_junior",
}

var _voix := AudioStreamPlayer.new()
var _pas := AudioStreamPlayer.new()
var _boucles := {}  # nom -> lecteur
var _allure := ""
var _porte_ouverte := false
var robinet := false  # l'eau coule dans la cour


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
		_voix.stop()  # pas encore enregistrée : sous-titre seul
		return 0.0
	_voix.volume_db = -9.0 if texte.begins_with("Junior (tout bas)") else 0.0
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
	_boucle("pluie_boucle", pluie > 0.05 or robinet, -8.0 if robinet else linear_to_db(maxf(pluie, 0.05)) - (0.0 if dehors else 14.0))
	_boucle("radio_boucle", radio and not dehors, -10.0)
	var allure := ""
	if animation in ["jeu/walk", "seau/porter"]:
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
