# Ce qui distingue un personnage d'un autre. Ajouter un PNJ = ajouter une entrée.
extends RefCounted

const CORPS_HOMME := "res://assets/Characters/Base Characters/Godot - UE/Superhero_Male_FullBody.gltf"
const CORPS_FEMME := "res://assets/Characters/Base Characters/Godot - UE/Superhero_Female_FullBody.gltf"

# carrure : largeur par rapport à la taille. relief : musculature visible.
# ampleur : épaisseur des vêtements. Sarah est une enfant : elle part du corps à
# poitrine plate, avec des vêtements amples, jamais du corps féminin adulte.
const PERSONNAGES := {
	"Junior": {"corps": CORPS_HOMME, "taille": 0.93, "carrure": 0.9, "tete": 1.05, "relief": 0.35,
		"ampleur": 0.01, "cheveux": ["Hair_Buzzed"],
		"haut": Color("9fd3e6"), "bas": Color("2f3d5c"), "chaussures": Color("3a2a20")},
	"Maman": {"corps": CORPS_FEMME, "taille": 0.9, "carrure": 1.0, "tete": 1.0, "relief": 0.2,
		"ampleur": 0.012, "cheveux": ["Hair_BuzzedFemale"],
		"haut": Color("e8c21f"), "bas": Color("b5651d"), "chaussures": Color("4a2d18")},
	"Papa": {"corps": CORPS_HOMME, "taille": 0.96, "carrure": 0.97, "tete": 1.0, "relief": 0.4,
		"ampleur": 0.012, "cheveux": ["Hair_Buzzed", "Hair_Beard"],
		"haut": Color("4f5d3a"), "bas": Color("3b3b3b"), "chaussures": Color("1f1a17")},
	"Sarah": {"corps": CORPS_HOMME, "taille": 0.63, "carrure": 0.85, "tete": 1.28, "relief": 0.0,
		"ampleur": 0.022, "cheveux": ["Hair_Buns"],
		"haut": Color("d6548a"), "bas": Color("7a4a8c"), "chaussures": Color("f0e6d2")},
}
