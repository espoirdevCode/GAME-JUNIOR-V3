# Le Prix d’une place
Ouvrir avec Godot 4.8 puis appuyer sur F5.
ZQSD/flèches ou joystick : bouger. Espace : sauter. E : agir (histoire, porte, lit, tiroir, radio, gobelet). C : s’asseoir.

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

État du projet et limites : `docs/AUDIT_ET_VALIDATION.md`.
