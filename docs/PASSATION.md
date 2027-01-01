# Passation — « Le Prix d'une place » (jeu de Junior)

## Comment travailler
- Répondre en **français**, simplement.
- Livrer **par lots**, avec l'instruction pour l'étape suivante.
- Livrer un **zip** avec les mêmes dossiers que le projet. Pas de patch git.
- L'histoire de Junior reste le cœur du jeu.

## Projet
- Dépôt : https://github.com/espoirdevCode/GAME-JUNIOR-V3 — dossier `C:\Users\espoi\Documents\GAME-JUNIOR-V3\neuf`
- Godot 4.8, GL Compatibility. Cibles : Android et PC Intel HD 620.
- Tests : `godot --headless --path . -s tools/test_chapitre1.gd` → 195 OK, 0 échec après le lot 5.

## Fait
- Lot 1 : le matin, dialogues, seau, douche. Lot 2 : chambres, portes, toilettes.
- Lot 3 : jauges Famille et Réputation (`story/jauges.gd`), choix (`story/choix.gd`), dispute et
  « Rejouer la partie » (`story/dispute.gd`), Sarah qui suit si Famille ≥ 50 (`story/suivi.gd`).
- Lot 4 : quartier (`world/quartier.gd`) avec passants et vendeurs assis ; tout le monde a
  la posture d'attente de Junior (`ATTENTE` dans `characters/character_animation.gd`).

- Lot 5 : brume à l'horizon (`environment/weather_controller.gd`, valeur « vue » par météo) ;
  végétation CC0 de flo-bit (`world/vegetation.gd`, `assets/environment/vegetation/`).

- Lot 6 : eau du robinet (`world/eau.gd`) ; actions (`story/actions.gd`) : seau posé sous le
  robinet, se laver les mains, toilettes, danser près de la radio, « Aïe » en courant, dessin et
  billet tendus ; courir au joystick (tirer le doigt plus loin).

## Pas encore vérifié
- Android et HD 620 : la fluidité surtout (environ 400 000 triangles dans la cour).
  Si ça rame : baisser les distances dans `vegetation.gd` (FAMILLES) et `quartier.gd` (PORTEE).
- Aucune voix écoutée.

## À faire

### Ensuite
1. **Prochaine étape** : essais sur les deux appareils, retours sur les lots 3 à 5, réglages de fluidité.
2. Fin du chapitre 1 : voix enregistrées et écoutées (les répliques l1, l3, l4 et l6 n'ont
   pas encore de fichier).
   Manger et boire : il manque les animations (Mixamo « Eating » et « Drinking », Without Skin).
3. Chapitre 2 : la journée au lycée est codée (lot 8, voir `CHAPITRE_2.md`, test `tools/test_chapitre2.gd`).
   Reste le retour à la maison, les voix et le modèle de Patrick. Junior et Patrick ne sont pas amis pour l'instant.
   Les jauges devront passer d'un chapitre à l'autre (aujourd'hui elles repartent à zéro).
4. Plus tard : vêtements définitifs, animations de bagarre, environnements complets.

## Style voulu
- Dialogues naturels, avec « !!! » quand on crie. « Junior, réveille-toi !!! » / « Je suis déjà réveillé !!! »
- Junior murmure souvent ; les autres ne l'entendent pas.
- **E est une action**, jamais un bouton pour faire défiler la parole.
- Rien ne bloque le joueur ni ne traverse les objets.
- Pas de narrateur. Papa n'apparaît pas avant la demande de Maman, sauf si elle l'appelle.
- « Junior » se prononce « Djouniore » (l'outil de voix le fait).
