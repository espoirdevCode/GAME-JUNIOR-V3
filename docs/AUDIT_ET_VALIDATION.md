# Audit et validation — personnages et chapitre 1

## État des phases
| Phase | État |
|---|---|
| 1-2 Audit du projet et des assets | Fait (voir ci-dessous) |
| 3-5 Système de personnages, Junior et PNJ | Fait |
| 6 Analog Memory | **Non fait** : le pack n'est pas dans le dépôt |
| 7 Interactions et collisions | Fait sur la maison actuelle |
| 8 Optimisation | Partielle : aucune mesure sur Intel HD 620 ni Android |
| 9 Validation | Test automatique et captures ; pas d'essai sur appareil |

## Constats d'audit
- `chapitre1.gd` construit la maison par code ; `decor.gd` fournit ciel, lumière et blocs.
- `ual.glb` : 53 os (noms `DEF-*`), 46 animations.
- Universal Base Characters (gratuit) : 2 corps adultes, 65 os, sans vêtements ni enfant.
- Deux textures référencées par les glTF manquaient (copies ajoutées à côté).
- La chaise fait face à la table : l'ancienne assise plaçait Junior dans la table.

## Choix
- Retargeting natif à l'import (`tools/configurer_retargeting.gd`).
- Vêtements peints par shader selon les poids d'os.
- Sarah part du corps à poitrine plate, jamais du corps féminin adulte.
- Dossiers de doublons exclus de l'import par `.gdignore`.

## Tests (`tools/test_chapitre1.gd`, Godot 4.8 stable)
Six étapes du chapitre, pistes d'animation, assise, lit, porte, tiroir, radio,
gobelet, chaise poussée, saut et atterrissage, collisions, joystick et second
doigt (événements tactiles simulés).

## Mesure indicative (rendu logiciel, 1280×720, vue de jeu)
| | Avant réglage des ombres | Après |
|---|---|---|
| Appels de dessin | 220 | 113 |
| Primitives | 275 000 | 112 000 |
| Mémoire vidéo | 89 Mo | 94 Mo (objets ajoutés inclus) |

Ces chiffres ne disent rien des images par seconde sur la cible.

## Reste à faire
- Intégrer Analog Memory, après vérification en GL Compatibility.
- Vrais modèles de vêtements et d'enfant.
- Mesurer les 30 FPS sur HD 620 et un téléphone ; créer l'export Android.
- Radio sans son ; aucun décor derrière la porte.

## Lot porte, son et orage (29/12/2026)

- `tools/test_chapitre1.gd` : 92 OK, 0 échec (Godot 4.8 Linux, headless).
- Captures de l’orage en rendu logiciel (llvmpipe). Rien mesuré sur HD 620 ni Android.
- Le son n’a pas été écouté (pilote audio muet).
