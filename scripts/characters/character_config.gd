# Ce qui distingue un personnage d'un autre. Ajouter un PNJ = ajouter une entrée.
extends RefCounted

const CORPS_HOMME := "res://assets/Characters/Base Characters/Godot - UE/Superhero_Male_FullBody.gltf"
const CORPS_FEMME := "res://assets/Characters/Base Characters/Godot - UE/Superhero_Female_FullBody.gltf"

# carrure : largeur par rapport à la taille. relief : musculature visible.
# ampleur : épaisseur des vêtements. Sarah est une enfant : elle part du corps à
# poitrine plate, avec des vêtements amples, jamais du corps féminin adulte.
# "mixamo" : les personnages Mixamo ; "base" : les anciens corps (Base Characters).
const MODELES := "mixamo"
const DOSSIER_MIXAMO := "res://assets/Characters/Mixamo/%s.scn"
# modele : fichier Mixamo ; hauteur en mètres ; haut : maillage de la chemise.
const MIXAMO := {
	"Junior": {"sexe": "h", "modele": "Ch28", "hauteur": 1.62, "tete": 1.04, "haut": "Hoody",
		"torse": Color("7e5334"),  # peau du torse nu, avant de mettre le haut
		"couleurs": {"Hoody": Color("87ceeb"), "Pants": Color("f2f0ea")}},
	"Maman": {"sexe": "f", "modele": "Ch26", "hauteur": 1.66, "tete": 1.0},
	"Papa": {"sexe": "h", "modele": "Ch01", "hauteur": 1.76, "tete": 1.0},
	"Sarah": {"sexe": "f", "modele": "Ch02", "hauteur": 1.12, "tete": 1.25},
	# Chapitre 2 : Kevin, en tenue du lycée.
	"Kevin": {"sexe": "h", "modele": "Remy", "hauteur": 1.74, "tete": 1.0,
		"couleurs": {"Tops": Color("f4f4f0"), "Bottoms": Color("25314f")}},
}

const PERSONNAGES := {
	"Junior": {"corps": CORPS_HOMME, "taille": 0.93, "carrure": 0.9, "tete": 1.08, "relief": 0.08, "minceur": 1.0, "volume": 0.015,
		"ampleur": 0.01, "cheveux": ["Hair_Buzzed"],
		"haut": Color("9fd3e6"), "bas": Color("2f3d5c"), "chaussures": Color("3a2a20")},
	"Maman": {"corps": CORPS_FEMME, "taille": 0.9, "carrure": 1.0, "tete": 1.0, "relief": 0.08, "minceur": 0.7,
		"ampleur": 0.012, "cheveux": ["Hair_BuzzedFemale"],
		"haut": Color("e8c21f"), "bas": Color("b5651d"), "chaussures": Color("4a2d18")},
	"Papa": {"corps": CORPS_HOMME, "taille": 0.96, "carrure": 0.97, "tete": 1.0, "relief": 0.2, "minceur": 0.45,
		"ampleur": 0.012, "cheveux": ["Hair_Buzzed", "Hair_Beard"],
		"haut": Color("4f5d3a"), "bas": Color("3b3b3b"), "chaussures": Color("1f1a17")},
	"Sarah": {"corps": CORPS_HOMME, "taille": 0.63, "carrure": 0.85, "tete": 1.28, "relief": 0.0, "minceur": 1.0, "volume": 0.012,
		"ampleur": 0.022, "cheveux": ["Hair_Buns"],
		"haut": Color("d6548a"), "bas": Color("7a4a8c"), "chaussures": Color("f0e6d2")},
	# Le lycée.
	"Eleve": {"corps": CORPS_HOMME, "taille": 0.9, "carrure": 0.9, "tete": 1.05, "relief": 0.05, "minceur": 0.9,
		"ampleur": 0.014, "cheveux": ["Hair_Buzzed"],
		"haut": Color("f4f4f0"), "bas": Color("25314f"), "chaussures": Color("1f1a17")},
	"Patrick": {"corps": CORPS_HOMME, "taille": 0.76, "carrure": 0.9, "tete": 1.18, "relief": 0.05, "minceur": 0.9,
		"ampleur": 0.014, "cheveux": ["Hair_Buzzed"],
		"haut": Color("f4f4f0"), "bas": Color("25314f"), "chaussures": Color("1f1a17")},
	"Professeur": {"corps": CORPS_HOMME, "taille": 0.99, "carrure": 0.9, "tete": 1.0, "relief": 0.05, "minceur": 0.9,
		"ampleur": 0.014, "cheveux": ["Hair_Buzzed"],
		"haut": Color("c9d8ea"), "bas": Color("25314f"), "chaussures": Color("1f1a17")},
	# Passants de la rue, toujours avec les corps de base.
	"Voisin": {"corps": CORPS_HOMME, "taille": 0.95, "carrure": 0.95, "tete": 1.0, "relief": 0.15, "minceur": 0.6,
		"ampleur": 0.012, "cheveux": ["Hair_Buzzed"],
		"haut": Color("b0402c"), "bas": Color("2b2b33"), "chaussures": Color("1f1a17")},
	"Voisine": {"corps": CORPS_FEMME, "taille": 0.9, "carrure": 0.95, "tete": 1.0, "relief": 0.05, "minceur": 0.8,
		"ampleur": 0.012, "cheveux": ["Hair_Buns"],
		"haut": Color("2e8b6f"), "bas": Color("6d3b7a"), "chaussures": Color("4a2d18")},
}
