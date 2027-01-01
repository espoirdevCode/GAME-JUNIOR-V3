# Le Prix d’une place
Ouvrir avec Godot 4.8 puis appuyer sur F5.
ZQSD/flèches ou joystick : bouger. Espace : sauter. E : agir (histoire, porte, lit, tiroir, radio et danse, gobelet, robinet, toilettes). C : s’asseoir.
Maj (PC) ou joystick tiré loin (téléphone) : courir.

## Personnages
- Corps et coiffures : Universal Base Characters (Quaternius, CC0).
- Animations : Universal Animation Library (Quaternius, CC0).
- `scripts/characters/character_config.gd` : tailles, coiffures et couleurs de chacun.
- Le retargeting se fait à l’importation. Après ajout d’un modèle :
  `godot --headless --path . --import`
  `godot --headless --path . -s tools/configurer_retargeting.gd`
  `godot --headless --path . --import`

## Tests
`godot --headless --path . -s tools/test_chapitre1.gd`
`godot --headless --path . -s tools/test_chapitre2.gd`

État du projet et limites : `docs/AUDIT_ET_VALIDATION.md`.

## Son et orage

Après le dessin de Sarah, un orage éclate et les enfants courent se mettre à l’abri.
Les voix et bruitages de `assets/audio/` sont provisoires : voir `docs/SCRIPT_VOIX.md`.
Un `.ogg` ou `.mp3` du même nom remplace le `.wav` (le code est dans `scripts/story/sons.gd`).
Si une réplique change, modifier le même texte dans `chapitre1.gd` et `sons.gd`.

## Personnages

Les quatre membres de la famille sont des modèles Mixamo ; les voisins de la rue gardent les corps de base.
- `F2` : bascule entre les animations Mixamo et les animations d’origine.
- `character_config.gd` : `MODELES := "base"` rétablit les anciens personnages ; `hauteur` et `tete` règlent chacun.

Habitants de la rue (anciens corps) : liste `HABITANTS` dans `chapitre1.gd`.
Couleurs de Junior : `couleurs` dans `character_config.gd`.

Animations par sexe (`sexe` dans `character_config.gd`) : hommes = Standing_Idle, Walking (2), Standard_Run ;
femmes = Breathing_Idle, Walking (1), Jogging, Talking. Les hommes gardent la parole d’origine.

## Ville

`scripts/world/ville.gd` entoure la parcelle : ruelles, étals, boulevard et bâtiments. Les maisons voisines
sont dans `exterieur.gd` (`_voisins`). La maison et la cour de Junior sont inchangées.
