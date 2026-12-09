# Angell Study

App Flutter de prise de notes (style Notion) pour Android / Chromebook.

## Obtenir l'APK (GitHub Actions)

1. Cree un depot GitHub vide et envoie-y tout le contenu de ce dossier (y compris `.github/`).
2. Va dans l'onglet **Actions** -> **Build APK** (lance-le avec *Run workflow* si besoin).
3. Quand c'est vert, ouvre l'execution et telecharge l'artefact **angell-study-apk** (zip contenant `app-release.apk`).
4. Dezippe, puis installe l'APK sur le Chromebook (double-clic dans Fichiers, ou `adb install app-release.apk`).

## Fonctions V1

- Matieres -> Chapitres -> Pages
- Editeur a blocs : texte, titres, liste, taches, citation (tape `/` pour changer le type)
- Tags, recherche, mode sombre, sauvegarde automatique locale
