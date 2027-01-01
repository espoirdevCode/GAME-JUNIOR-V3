#!/usr/bin/env python3
"""Génère les voix et les bruitages du chapitre 1 avec ElevenLabs.

À placer dans le dossier tools/ du projet, puis à lancer depuis la racine :

  python tools/generer_audio.py --liste     ce qui sera généré (sans clé, sans appel)
  python tools/generer_audio.py --essai     une réplique par personnage, pour juger les voix
  python tools/generer_audio.py             tout ce qui manque
  python tools/generer_audio.py --voix      seulement les voix
  python tools/generer_audio.py --bruits    seulement les bruitages
  python tools/generer_audio.py etape5_04_junior coq --refaire    refaire des fichiers précis

La pluie et le tonnerre sont gardés tels quels ; --orage permet de les générer aussi.
Les .mp3 sont créés à côté des .wav provisoires : le jeu préfère automatiquement le .mp3.
"""
import getpass, json, os, re, sys, time, urllib.request, urllib.error
from pathlib import Path

RACINE = Path(__file__).resolve().parent.parent
SONS_GD = RACINE / "scripts/story/sons.gd"
VOIX_DIR = RACINE / "assets/audio/voix"
SONS_DIR = RACINE / "assets/audio/sons"
CONFIG = RACINE / "tools/voix_config.json"
API = "https://api.elevenlabs.io/v1"
MODELE_VOIX = "eleven_v4"
FORMAT = "mp3_44100_128"

# Répliques de l'orage : présentes dans chapitre1.gd mais sans voix dans sons.gd.
ORAGE = [
    "Sarah : Junior, regarde le ciel… Il est devenu tout noir !",
    "Junior : Pourtant, il faisait beau tout à l’heure.",
    "Sarah : Aïe ! Tu as entendu ça ?",
    "Junior : C’est l’orage ! Il arrive sur nous !",
    "Maman : Junior ! Sarah ! Rentrez vite, il va pleuvoir !",
    "Sarah : Ça y est, ça tombe !",
    "Junior : Cours, Sarah ! À la maison !",
    "Sarah : Attends-moi !",
    "Maman : Regardez-moi ça, vous êtes trempés ! Venez vous sécher.",
    "Junior : On a couru aussi vite qu’on a pu, maman.",
]

# Indications de jeu d'acteur envoyées uniquement à ElevenLabs (sans modifier sons.gd).
ACTING_ORAGE = {
    "orage_01": "[surprised, worried] Junior, regarde le ciel… Il est devenu tout noir !",
    "orage_02": "[puzzled] Pourtant, il faisait beau tout à l’heure.",
    "orage_03": "[startled, scared] Aïe ! Tu as entendu ça ?",
    "orage_04": "[urgent] C’est l’orage ! Il arrive sur nous !",
    "orage_05": "[shouts, worried] Junior ! Sarah ! Rentrez vite, il va pleuvoir !",
    "orage_06": "[excited, urgent] Ça y est, ça tombe !",
    "orage_07": "[shouts] Cours, Sarah ! À la maison !",
    "orage_08": "[out of breath, shouting] Attends-moi !",
    "orage_09": "[scolding warmly] Regardez-moi ça, vous êtes trempés ! Venez vous sécher.",
    "orage_10": "[out of breath] On a couru aussi vite qu’on a pu, maman.",
}

# Stabilité vocale par personnage (plus bas = plus expressif et vivant).
STABILITE_VOIX = {
    "Narrateur": 0.55,
    "Junior": 0.35,
    "Sarah": 0.35,
    "Maman": 0.40,
    "Papa": 0.45,
    "Brice": 0.35,
    "Grâce": 0.38,
    "Voisin": 0.45,
    "Voisine": 0.42,
    "Tonton Paul": 0.50,
    "Tata Mado": 0.45,
    "Mama Rose": 0.40,
    "Ya Pierre": 0.45,
    "Tata Nadège": 0.42,
    "Papa Michel": 0.45,
    "Mama Cécile": 0.42,
}

# Personnage -> (genre, âge recherché) pour le choix automatique des voix.
PROFILS = {
    "Narrateur": ("male", "middle"), "Junior": ("male", "young"),
    "Sarah": ("female", "young"), "Maman": ("female", "middle"),
    "Papa": ("male", "middle"), "Brice": ("male", "young"),
    "Grâce": ("female", "young"), "Voisin": ("male", "middle"),
    "Voisine": ("female", "middle"), "Tonton Paul": ("male", "old"),
    "Tata Mado": ("female", "old"),
    "Mama Rose": ("female", "old"), "Ya Pierre": ("male", "middle"),
    "Tata Nadège": ("female", "middle"), "Papa Michel": ("male", "old"),
    "Mama Cécile": ("female", "middle"),
}

# nom du fichier : (description en anglais, durée en secondes, boucle)
BRUITS = {
    "coq": ("A single rooster crowing at dawn in an African courtyard, natural outdoor recording, no music", 3.0, False),
    "ambiance_cour_boucle": ("Calm morning ambience in a residential courtyard in Central Africa, small birds, light breeze, very distant neighbourhood life, no rooster, no music, no intelligible speech", 20.0, True),
    "pas_marche_boucle": ("Steady walking footsteps of one person in light shoes on dry packed earth, even rhythm, close, nothing else", 4.0, True),
    "pas_course_boucle": ("Steady running footsteps of one person on dry packed earth, fast even rhythm, close, nothing else", 3.0, True),
    "porte": ("A wooden house door opening and closing once, latch click and slight creak", 1.5, False),
    "radio_boucle": ("Old 1980s transistor radio in a small room playing original instrumental Central African rumba guitar music, thin speaker, slight static, no singing", 22.0, True),
}
ORAGE_BRUITS = {
    "pluie_boucle": ("Heavy tropical rain on a corrugated metal roof and earth courtyard, steady, no thunder", 20.0, True),
    "tonnerre_proche": ("Very close violent thunder clap with sharp crack and rolling tail", 5.0, False),
    "tonnerre_loin": ("Distant low rolling thunder", 6.0, False),
}


# Jeu d'acteur des répliques à choix.
ACTING_CHOIX = {
    "l3_maman_01": "[angry, shocked] Pardon ?!!! Tu deviens impoli, Djouniore !",
    "l3_maman_02": "[shouts] Papa ! Sarah ! Venez voir ça !!!",
    "l3_papa_01": "[very angry, shouting] Djouniore !!! C’est comme ça qu’on parle à ta mère ?!",
    "l3_papa_03": "[furious] Tu oses me répondre ?!!!",
    "l3_sarah_02": "[crying, very sad, trembling voice] Tu deviens méchant… Avant, tu m’aidais toujours.",
}


def repliques():
    """Liste (personnage, texte dit, nom du fichier) lue dans sons.gd, plus l'orage."""
    source = SONS_GD.read_text(encoding="utf-8")
    table = dict(re.findall(r'^\t"(.*?)": "(\w+)",?$', source, re.M))
    if not table:
        sys.exit("sons.gd a changé : aucune réplique trouvée.")
    for i, texte in enumerate(ORAGE, 1):
        table.setdefault(texte, f"orage_{i:02d}")
    lignes = []
    for texte, fichier in sorted(table.items(), key=lambda x: x[1]):
        qui, sep, dit = texte.partition(" : ")
        personnage, texte_brut = (qui, dit) if sep else ("Narrateur", texte)
        # Un murmure garde la voix du personnage, en chuchotant.
        if personnage.endswith(" (tout bas)"):
            personnage = personnage.removesuffix(" (tout bas)")
            texte_brut = "[whispers] " + texte_brut
        # « Junior » est écrit comme il se prononce, sinon on entend « Junier ».
        texte_final = ACTING_CHOIX.get(fichier, ACTING_ORAGE.get(fichier, texte_brut)).replace("Junior", "Djouniore")
        lignes.append((personnage, texte_final, fichier))
    return lignes


def brancher_orage():
    """Ajoute les répliques d'orage à la table VOIX pour que le jeu les joue."""
    source = SONS_GD.read_text(encoding="utf-8")
    ajouts = "".join(f'\t"{t}": "orage_{i:02d}",\n' for i, t in enumerate(ORAGE, 1)
                     if f'"{t}"' not in source)
    if not ajouts:
        return
    repere = "const VOIX := {\n"
    if repere not in source:
        sys.exit("sons.gd a changé : table VOIX introuvable.")
    SONS_GD.write_text(source.replace(repere, repere + ajouts), encoding="utf-8", newline="\n")
    print(f"sons.gd : {ajouts.count(chr(10))} répliques d'orage branchées")


def appel(chemin, cle, corps=None):
    requete = urllib.request.Request(
        API + chemin, data=json.dumps(corps).encode() if corps else None,
        headers={"xi-api-key": cle, "Content-Type": "application/json"})
    for essai in range(4):
        try:
            with urllib.request.urlopen(requete, timeout=180) as reponse:
                return reponse.read()
        except urllib.error.HTTPError as e:
            if e.code == 429 and essai < 3:
                time.sleep(10 * (essai + 1))
                continue
            detail = e.read().decode(errors="replace")[:400]
            sys.exit(f"ElevenLabs a répondu {e.code} : {detail}\n"
                     "Les fichiers déjà créés sont gardés : relance la même commande après correction.")
        except urllib.error.URLError as e:
            sys.exit(f"Connexion impossible : {e.reason}")


def filtrer_voix_gratuites(cle, voix_liste):
    """Teste en 1 mot chaque voix candidate pour éliminer celles bloquées (402) en plan gratuit."""
    valides = []
    for v in voix_liste:
        req = urllib.request.Request(
            f"{API}/text-to-speech/{v['voice_id']}?output_format={FORMAT}",
            data=json.dumps({"text": ".", "model_id": MODELE_VOIX}).encode(),
            headers={"xi-api-key": cle, "Content-Type": "application/json"}
        )
        try:
            with urllib.request.urlopen(req, timeout=30):
                valides.append(v)
                print(f"  [OK API] {v['name']} ({v['voice_id']})")
        except urllib.error.HTTPError as e:
            if e.code == 402:
                print(f"  [Ignorée - payante] {v['name']} ({v['voice_id']})")
            else:
                valides.append(v)
    return valides


def choisir_voix(cle, personnages):
    config = json.loads(CONFIG.read_text(encoding="utf-8")) if CONFIG.exists() else {}
    toutes_voix = json.loads(appel("/voices", cle))["voices"]
    if not toutes_voix:
        sys.exit("Aucune voix disponible sur ce compte.")

    print("Vérification des voix compatibles avec ton compte gratuit...")
    voix = filtrer_voix_gratuites(cle, toutes_voix)
    if not voix:
        sys.exit("Aucune voix compatible API trouvée.")

    ids_valides = {v["voice_id"] for v in voix}
    # Nettoie automatiquement les IDs payants de voix_config.json
    config = {p: vid for p, vid in config.items() if vid in ids_valides}
    manquants = [p for p in personnages if not config.get(p)]
    if not manquants:
        CONFIG.write_text(json.dumps(config, ensure_ascii=False, indent=2), encoding="utf-8")
        return config

    def note(v, p):
        labels = v.get("labels") or {}
        genre, age = PROFILS.get(p, ("male", "middle"))
        francais = str(labels.get("language", "")).startswith("fr") or "french" in str(labels.get("accent", "")).lower()
        return (labels.get("gender") == genre, v["voice_id"] not in config.values(),
                str(labels.get("age", "")).startswith(age), francais)

    for p in sorted(manquants, key=lambda p: list(PROFILS).index(p) if p in PROFILS else 99):
        meilleure = max(voix, key=lambda v: note(v, p))
        config[p] = meilleure["voice_id"]
        print(f"{p} -> {meilleure['name']}")
    CONFIG.write_text(json.dumps(config, ensure_ascii=False, indent=2), encoding="utf-8")
    print(f"Configuration mise à jour automatiquement dans tools/{CONFIG.name}\n")
    return config


def ecrire(cible, donnees):
    cible.parent.mkdir(parents=True, exist_ok=True)
    temporaire = cible.with_suffix(".tmp")
    temporaire.write_bytes(donnees)
    temporaire.replace(cible)
    print("OK", cible.relative_to(RACINE))


def main():
    if not (RACINE / "project.godot").exists():
        sys.exit("Place ce script dans le dossier tools/ du projet.")
    options = {a for a in sys.argv[1:] if a.startswith("--")}
    noms = {a.removesuffix(".mp3").removesuffix(".wav") for a in sys.argv[1:] if not a.startswith("--")}
    inconnues = options - {"--liste", "--essai", "--voix", "--bruits", "--orage", "--refaire"}
    if inconnues:
        sys.exit(f"Option inconnue : {', '.join(sorted(inconnues))}")

    lignes = [] if "--bruits" in options else repliques()
    bruits = dict(BRUITS)
    if "--orage" in options or noms & set(ORAGE_BRUITS):
        bruits.update(ORAGE_BRUITS)
    if "--voix" in options:
        bruits = {}
    if noms:
        connus = {f for _, _, f in lignes} | set(bruits)
        if noms - connus:
            sys.exit(f"Fichier inconnu : {', '.join(sorted(noms - connus))}")
        lignes = [l for l in lignes if l[2] in noms]
        bruits = {n: b for n, b in bruits.items() if n in noms}
    if "--essai" in options:
        lignes = list({q: (q, d, f) for q, d, f in lignes}.values())
        bruits = {}

    refaire = "--refaire" in options
    lignes_a_faire = [l for l in lignes if refaire or not (VOIX_DIR / f"{l[2]}.mp3").exists()]
    bruits_a_faire = {n: b for n, b in bruits.items() if refaire or not (SONS_DIR / f"{n}.mp3").exists()}
    bilan = (f"{len(lignes_a_faire)} répliques ({sum(len(d) for _, d, _ in lignes_a_faire)} caractères), "
             f"{len(bruits_a_faire)} bruitages")

    if "--liste" in options:
        for qui, dit, fichier in lignes_a_faire:
            print(f"{fichier:22} {qui:11} {dit}")
        for nom, (description, duree, _) in bruits_a_faire.items():
            print(f"{nom:22} {duree:>4} s  {description}")
        print(bilan)
        return

    if "--bruits" not in options:
        brancher_orage()
    if not lignes_a_faire and not bruits_a_faire:
        print("Rien à générer (ajoute --refaire pour recommencer).")
        return
    print("À générer :", bilan)
    cle = os.environ.get("ELEVENLABS_API_KEY") or getpass.getpass("Clé ElevenLabs (invisible) : ").strip()
    if not cle:
        sys.exit("Aucune clé saisie.")

    if lignes_a_faire:
        voix = choisir_voix(cle, sorted({q for q, _, _ in lignes_a_faire}))
        for qui, dit, fichier in lignes_a_faire:
            stabilite = STABILITE_VOIX.get(qui, 0.40)
            ecrire(VOIX_DIR / f"{fichier}.mp3",
                   appel(f"/text-to-speech/{voix[qui]}?output_format={FORMAT}", cle,
                         {
                             "text": dit,
                             "model_id": MODELE_VOIX,
                             "voice_settings": {
                                 "stability": stabilite,
                                 "similarity_boost": 0.75
                             }
                         }))
    for nom, (description, duree, boucle) in bruits_a_faire.items():
        ecrire(SONS_DIR / f"{nom}.mp3",
               appel(f"/sound-generation?output_format={FORMAT}", cle,
                     {"text": description, "duration_seconds": duree, "loop": boucle,
                      "prompt_influence": 0.5, "model_id": "eleven_text_to_sound_v2"}))
    print("Terminé. Ouvre le projet dans Godot pour qu'il importe les nouveaux fichiers.")


if __name__ == "__main__":
    main()
