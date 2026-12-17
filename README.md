# izy Android

Projet Flutter Android de l’application izy, basé sur le prototype web : même logo, couleurs bleu/violet, écran mobile, ajout de textes/photos/vidéos/audios, sauvegarde locale et bulles flottantes Android.

La bulle est implémentée en Kotlin natif avec `SYSTEM_ALERT_WINDOW`, un `AlarmManager` et un service `OverlayService`. Cela évite de dépendre d’un plugin non maintenu tout en gardant le comportement équivalent à `floating_bubble_overlay`. Android demandera l’autorisation « Afficher par-dessus les autres applis » au premier lancement.

## Récupérer l’APK sans compiler localement

1. Crée un dépôt GitHub vide, puis importe tout le contenu de ce dossier (`pubspec.yaml`, `lib`, `android`, `assets` et `.github`).
2. Sur GitHub, ouvre l’onglet **Actions** et autorise les workflows si GitHub le demande.
3. Lance **Construire APK izy** avec **Run workflow**, ou pousse un commit sur `main`.
4. Quand le workflow est terminé, ouvre son exécution et télécharge l’artefact **izy-release-apk**.
5. Décompresse-le et installe `app-release.apk` sur ton téléphone Android ; autorise ensuite « Afficher par-dessus les autres applis » dans izy.

Le workflow est déjà dans `.github/workflows/build.yml`. Aucune base de données, aucun compte et aucun serveur izy ne sont nécessaires.
